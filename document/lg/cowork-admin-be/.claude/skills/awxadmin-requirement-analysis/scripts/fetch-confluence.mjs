#!/usr/bin/env node
// Fetches a Confluence requirement page (by URL or pageId) via REST API: writes page.html
// (rendered body), page.txt (plain text for quick reading) and downloads image/PDF attachments
// (incl. drawio PNG previews, which already contain the vector annotations).
// Token is read from confluence.local.json and NEVER printed.
//
// Usage: node fetch-confluence.mjs --page <confluence-url-or-pageId> --out <output-dir> [--config <confluence.local.json>]
import fs from 'node:fs';
import path from 'node:path';

function arg(name, fallback) {
  const idx = process.argv.indexOf(name);
  return idx === -1 ? fallback : process.argv[idx + 1];
}
function fail(msg) {
  console.error('Error: ' + msg);
  process.exit(1);
}

const pageArg = arg('--page');
const outDir = arg('--out');
const configPath = arg('--config', path.join('.testcase-automation', 'confluence.local.json')); // relative to cwd = cowork-admin-be
if (!pageArg || !outDir) fail('Usage: node fetch-confluence.mjs --page <url-or-pageId> --out <dir> [--config <file>]');
if (!fs.existsSync(configPath)) fail(`Missing ${configPath}. Create it as { "baseUrl": "https://wire.lgcns.com/confluence", "personalAccessToken": "<PAT>" }`);

const cfg = JSON.parse(fs.readFileSync(configPath, 'utf8'));
const baseUrl = cfg.baseUrl;
const token = cfg.personalAccessToken || cfg.token;
if (!baseUrl || !token) fail('confluence.local.json must contain baseUrl and personalAccessToken');

// pageId: bare number, /pages/<id>/..., or ?pageId=<id>
const idMatch = pageArg.match(/^\d+$/) || pageArg.match(/\/pages\/(\d+)/) || pageArg.match(/[?&]pageId=(\d+)/);
if (!idMatch) fail('Cannot find a pageId in: ' + pageArg);
const pageId = idMatch[1] ?? idMatch[0];

const headers = { Authorization: `Bearer ${token}`, Accept: 'application/json' };

async function getJson(url) {
  const res = await fetch(url, { headers });
  if (!res.ok) fail(`GET ${url.replace(baseUrl, '')} -> HTTP ${res.status}`);
  return res.json();
}

fs.mkdirSync(outDir, { recursive: true });

const page = await getJson(`${baseUrl}/rest/api/content/${pageId}?expand=body.export_view,version`);
const html = page.body?.export_view?.value || '';
fs.writeFileSync(path.join(outDir, 'page.html'), `<meta charset="utf-8"><h1>${page.title}</h1>\n${html}`);

const text = html
  .replace(/<(script|style)[\s\S]*?<\/\1>/gi, '')
  .replace(/<\/(p|div|tr|h[1-6]|li)>/gi, '\n')
  .replace(/<br\s*\/?>/gi, '\n')
  .replace(/<[^>]+>/g, '')
  .replace(/&nbsp;/g, ' ').replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>')
  .replace(/\n{3,}/g, '\n\n');
fs.writeFileSync(path.join(outDir, 'page.txt'), `# ${page.title} (v${page.version?.number})\n\n${text}\n`);
console.log('page ->', path.join(outDir, 'page.txt'));

// Attachments: images + PDF only
const att = await getJson(`${baseUrl}/rest/api/content/${pageId}/child/attachment?limit=200`);
let n = 0;
for (const a of att.results || []) {
  const mime = a.metadata?.mediaType || '';
  if (!/^image\//.test(mime) && mime !== 'application/pdf') continue;
  const res = await fetch(baseUrl + a._links.download, { headers: { Authorization: `Bearer ${token}` } });
  if (!res.ok) { console.error(`skip ${a.title}: HTTP ${res.status}`); continue; }
  const p = path.join(outDir, `attach_${a.title.replace(/[\\/:*?"<>|]/g, '_')}`);
  fs.writeFileSync(p, Buffer.from(await res.arrayBuffer()));
  n++;
  console.log('attachment ->', p);
}
console.log(`Done. Read page.txt and all ${n} attachment(s) in ${outDir} before writing the analysis doc.`);
