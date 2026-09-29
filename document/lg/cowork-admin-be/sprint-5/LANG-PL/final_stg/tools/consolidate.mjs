import fs from 'node:fs';
import path from 'node:path';

const FIX_DIR = 'C:/Users/R40369/Desktop/work/cowork-admin-be/sprint-5/LANG-PL/fix';
const OUT_DIR = 'C:/Users/R40369/Desktop/work/cowork-admin-be/sprint-5/LANG-PL/final_stg';
const ORDER = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16];

// ---------- helpers ----------
function splitStatements(sqlRaw) {
  // strip comment lines (# / --) first, then split on ';' outside single-quoted strings
  const sql = sqlRaw.split('\n').filter(l => !/^\s*(#|--)/.test(l)).join('\n');
  const out = [];
  let cur = '', inStr = false;
  for (let i = 0; i < sql.length; i++) {
    const ch = sql[i];
    if (inStr) { cur += ch; if (ch === "'") inStr = false; continue; }
    if (ch === "'") { inStr = true; cur += ch; continue; }
    if (ch === ';') { out.push(cur); cur = ''; continue; }
    cur += ch;
  }
  if (cur.trim()) out.push(cur);
  // a trailing "-- comment" after ';' lands at the start of the next chunk → drop such leading comment lines
  return out.map(s => s.split('\n').filter(l => !/^\s*(#|--)/.test(l)).join('\n').trim()).filter(Boolean);
}

function tokenizeList(s) {
  // split a "a, 'b', NOW()" list on commas outside quotes → raw tokens
  const toks = []; let cur = '', inStr = false;
  for (const ch of s) {
    if (inStr) { cur += ch; if (ch === "'") inStr = false; continue; }
    if (ch === "'") { inStr = true; cur += ch; continue; }
    if (ch === ',') { toks.push(cur.trim()); cur = ''; continue; }
    cur += ch;
  }
  if (cur.trim()) toks.push(cur.trim());
  return toks;
}

function parseAssignments(s) {
  // "COL = 'v', COL2 = NOW()" → {COL: "'v'", COL2: "NOW()"} (raw rhs kept)
  const obj = {};
  for (const t of tokenizeList(s)) {
    const m = t.match(/^(\w+)\s*=\s*([\s\S]+)$/);
    if (!m) throw new Error('bad assignment: ' + t);
    obj[m[1].toUpperCase()] = m[2].trim();
  }
  return obj;
}

function parseWhere(s) {
  const obj = {};
  for (const part of s.split(/\s+AND\s+/i)) {
    const m = part.trim().match(/^(\w+)\s*=\s*('[^']*')$/);
    if (!m) throw new Error('unsupported where: ' + part);
    obj[m[1].toUpperCase()] = m[2];
  }
  return obj;
}

const PK = {
  tbl_cmn_code_lang: ['CODE_TYPE', 'CODE_ID', 'LANG'],
  tbl_dctnr_mgmt: ['DCTNR_CODE', 'LANG'],
  tbl_v3_menu_mgmt_lang: ['MENU_ID', 'LANG'],
};
const VALUE_COLS = {
  tbl_cmn_code_lang: ['CODE_VALUE', 'CODE_DESC'],
  tbl_dctnr_mgmt: ['LABLE_NM'],
  tbl_v3_menu_mgmt_lang: ['MENU_NM', 'MENU_DESC'],
};
const keyOf = (t, w) => PK[t].map(c => w[c]).join('\u0001');

// state[table][key] = { kind: 'insert'|'update', cols: {...raw quoted values}, insertCols: [...], batches: Set }
const state = { tbl_cmn_code_lang: {}, tbl_dctnr_mgmt: {}, tbl_v3_menu_mgmt_lang: {} };
const stats = { perBatch: {}, special: [] };

function applyUpdate(table, set, where, batch) {
  const k = keyOf(table, where);
  let row = state[table][k];
  if (!row) row = state[table][k] = { kind: 'update', cols: { ...where }, batches: new Set() };
  for (const c of VALUE_COLS[table]) if (set[c] !== undefined) row.cols[c] = set[c];
  row.batches.add(batch);
}
function applyInsert(table, cols, vals, batch) {
  const rowCols = {};
  cols.forEach((c, i) => rowCols[c] = vals[i]);
  const k = keyOf(table, rowCols);
  const prev = state[table][k];
  if (prev && prev.kind === 'insert') throw new Error('double insert ' + k);
  const row = { kind: 'insert', cols: rowCols, insertCols: cols, batches: new Set([batch]) };
  if (prev) { // an UPDATE before INSERT would be meaningless; keep insert but note
    for (const b of prev.batches) row.batches.add(b);
    stats.special.push(`UPDATE before INSERT on ${table} ${k.replace(/\u0001/g, '/')} (batches ${[...prev.batches]})`);
  }
  state[table][k] = row;
}

// ---------- read batches ----------
const files = fs.readdirSync(FIX_DIR).filter(f => /^batch\d+_/.test(f));
const byNum = Object.fromEntries(files.map(f => [parseInt(f.match(/^batch(\d+)_/)[1]), f]));

// "batch 0": statements that ran on dev BEFORE batch1 (from the Confluence page), kept next to this tool
const EXTRA = path.join(OUT_DIR, 'tools', 'extra_pre_batches.sql');
for (const n of [0, ...ORDER]) {
  const blocks = n === 0
    ? (fs.existsSync(EXTRA) ? [fs.readFileSync(EXTRA, 'utf8')] : [])
    : [...fs.readFileSync(path.join(FIX_DIR, byNum[n]), 'utf8').matchAll(/```sql\s*([\s\S]*?)```/g)].map(m => m[1]);
  let cnt = { update: 0, insert: 0, skip: 0 };
  for (const b of blocks) {
    for (const stmt of splitStatements(b)) {
      const s = stmt.replace(/\s+/g, ' ').trim();
      if (/^SET NAMES/i.test(s) || /^SELECT/i.test(s)) { cnt.skip++; continue; }

      // batch14 bulk &nbsp; cleanup (non-PK WHERE) → simulate on state + keep statement
      if (/LIKE '%&nbsp;%'/.test(s)) {
        let touched = 0;
        for (const row of Object.values(state.tbl_dctnr_mgmt)) {
          const v = row.cols.LABLE_NM;
          if (v && v.includes('&nbsp;')) {
            row.cols.LABLE_NM = v.replace(/&nbsp;/g, ' ').replace(/ \./g, '.');
            row.batches.add(n); touched++;
          }
        }
        stats.special.push(`batch14 bulk REPLACE applied to ${touched} in-memory dctnr rows (statement kept as-is for pre-existing DB rows)`);
        cnt.update++; continue;
      }

      let m;
      if ((m = s.match(/^UPDATE (\w+) SET (.+?) WHERE (.+)$/i))) {
        const table = m[1].toLowerCase();
        if (!PK[table]) throw new Error('unknown table ' + table);
        applyUpdate(table, parseAssignments(m[2]), parseWhere(m[3]), n);
        cnt.update++;
      } else if ((m = s.match(/^INSERT INTO (\w+) \(([^)]+)\) VALUES \((.+)\)$/i))) {
        const table = m[1].toLowerCase();
        if (!PK[table]) throw new Error('unknown table ' + table);
        const cols = m[2].split(',').map(x => x.trim().toUpperCase());
        const vals = tokenizeList(m[3]);
        if (cols.length !== vals.length) throw new Error(`col/val mismatch in batch${n}: ${s.slice(0, 120)}`);
        applyInsert(table, cols, vals, n);
        cnt.insert++;
      } else {
        throw new Error(`unparsed in batch${n}: ${s.slice(0, 160)}`);
      }
    }
  }
  stats.perBatch[n] = cnt;
}

// ---------- emit ----------
fs.mkdirSync(OUT_DIR, { recursive: true });
const unq = v => v; // values are kept raw (already SQL-quoted)
const sortRows = t => Object.entries(state[t]).sort(([a], [b]) => a.localeCompare(b));

function emitCmn() {
  const t = 'tbl_cmn_code_lang';
  const rows = sortRows(t);
  const ins = rows.filter(([, r]) => r.kind === 'insert');
  const upd = rows.filter(([, r]) => r.kind === 'update');
  let out = `-- ==== ${t}: ${ins.length} INSERT (INFO_MODI_YN = 'Y') ====
`;
  for (const [, r] of ins) {
    const cols = r.insertCols;
    const vals = cols.map(c => c === 'INFO_MODI_YN' ? `'Y'` : unq(r.cols[c]));
    out += `INSERT INTO ${t} (${cols.join(', ')}) VALUES (${vals.join(', ')}) ON DUPLICATE KEY UPDATE CODE_VALUE = VALUES(CODE_VALUE), CODE_DESC = VALUES(CODE_DESC), USE_YN = VALUES(USE_YN), INFO_MODI_YN = VALUES(INFO_MODI_YN), LAST_UPD_USER = VALUES(LAST_UPD_USER), LAST_UPD_TIME = NOW();\n`;
  }
  out += `
-- ==== ${t}: ${upd.length} UPDATE ====
`;
  for (const [, r] of upd) {
    const set = [`CODE_VALUE = ${r.cols.CODE_VALUE}`];
    if (r.cols.CODE_DESC !== undefined) set.push(`CODE_DESC = ${r.cols.CODE_DESC}`);
    set.push(`LAST_UPD_USER = '1000001'`, `LAST_UPD_TIME = NOW()`);
    out += `UPDATE ${t} SET ${set.join(', ')} WHERE CODE_TYPE = ${r.cols.CODE_TYPE} AND CODE_ID = ${r.cols.CODE_ID} AND LANG = ${r.cols.LANG};\n`;
  }
  fs.writeFileSync(path.join(OUT_DIR, '01_tbl_cmn_code_lang.sql'), out, 'utf8');
  return { ins: ins.length, upd: upd.length };
}

function emitDctnr() {
  const t = 'tbl_dctnr_mgmt';
  const rows = sortRows(t);
  const ins = rows.filter(([, r]) => r.kind === 'insert');
  const upd = rows.filter(([, r]) => r.kind === 'update');
  let out = `-- ==== ${t}: ${ins.length} INSERT ====
`;
  for (const [, r] of ins) {
    const cols = r.insertCols;
    out += `INSERT INTO ${t} (${cols.join(', ')}) VALUES (${cols.map(c => unq(r.cols[c])).join(', ')}) ON DUPLICATE KEY UPDATE LABLE_NM = VALUES(LABLE_NM), LAST_UPD_USER = VALUES(LAST_UPD_USER), LAST_UPD_TIME = NOW();\n`;
  }
  out += `
-- ==== ${t}: ${upd.length} UPDATE ====
`;
  for (const [, r] of upd) {
    out += `UPDATE ${t} SET LABLE_NM = ${r.cols.LABLE_NM}, LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = ${r.cols.DCTNR_CODE} AND LANG = ${r.cols.LANG};\n`;
  }
  out += `
-- ==== ${t}: strip leftover '&nbsp;' from rows already in DB (batch 14, idempotent) ====
`;
  out += `UPDATE ${t}\n   SET LABLE_NM = REPLACE(REPLACE(LABLE_NM, '&nbsp;', ' '), ' .', '.'),\n       LAST_UPD_USER = '1000001',\n       LAST_UPD_TIME = NOW()\n WHERE LABLE_NM LIKE '%&nbsp;%';\n`;
  fs.writeFileSync(path.join(OUT_DIR, '02_tbl_dctnr_mgmt.sql'), out, 'utf8');
  return { ins: ins.length, upd: upd.length };
}

function emitMenu() {
  const t = 'tbl_v3_menu_mgmt_lang';
  const rows = sortRows(t);
  let out = `-- ==== ${t}: ${rows.length} UPDATE ====
`;
  for (const [, r] of rows) {
    if (r.kind !== 'update') throw new Error('unexpected insert in menu');
    out += `UPDATE ${t} SET MENU_NM = ${r.cols.MENU_NM}, MENU_DESC = ${r.cols.MENU_DESC}, LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = ${r.cols.MENU_ID} AND LANG = ${r.cols.LANG};\n`;
  }
  fs.writeFileSync(path.join(OUT_DIR, '03_tbl_v3_menu_mgmt_lang.sql'), out, 'utf8');
  return { ins: 0, upd: rows.length };
}

const res = { cmn: emitCmn(), dctnr: emitDctnr(), menu: emitMenu() };

// collapse stats
const multi = {};
for (const t of Object.keys(state)) {
  multi[t] = Object.values(state[t]).filter(r => r.batches.size > 1).length;
}
const langs = {};
for (const t of Object.keys(state)) {
  langs[t] = {};
  for (const r of Object.values(state[t])) { const l = r.cols.LANG; langs[t][l] = (langs[t][l] || 0) + 1; }
}

// dump state for verification
if (process.env.DUMP_STATE) fs.writeFileSync(path.join(OUT_DIR, '.state.json'), JSON.stringify(
  Object.fromEntries(Object.entries(state).map(([t, rows]) => [t, Object.values(rows).map(r => ({ kind: r.kind, cols: r.cols, batches: [...r.batches] }))]))
), 'utf8');

console.log(JSON.stringify({ perBatch: stats.perBatch, result: res, keysTouchedByMultipleBatches: multi, langs, special: stats.special }, null, 2));
