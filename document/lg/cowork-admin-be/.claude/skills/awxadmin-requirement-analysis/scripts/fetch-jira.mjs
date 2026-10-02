#!/usr/bin/env node
// Fetches a Jira ticket (by URL or key) as requirement input: writes ticket.md
// (summary, description, comments, linked issues, remote links) and downloads
// image/PDF attachments so Claude can Read them before writing the analysis doc.
// Token is read from jira.local.json and NEVER printed.
//
// Usage: node fetch-jira.mjs --ticket <jira-url-or-key> --out <output-dir> [--config <jira.local.json>]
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

const ticketArg = arg('--ticket');
const outDir = arg('--out');
const configPath = arg('--config', path.join('.testcase-automation', 'jira.local.json')); // relative to cwd = cowork-admin-be
if (!ticketArg || !outDir) fail('Usage: node fetch-jira.mjs --ticket <url-or-key> --out <dir> [--config <file>]');
if (!fs.existsSync(configPath)) fail(`Missing ${configPath}. Create it as { "baseUrl": "https://wire.lgcns.com/jira", "token": "<Bearer PAT>" }`);

const { baseUrl, token } = JSON.parse(fs.readFileSync(configPath, 'utf8'));
if (!baseUrl || !token) fail('jira.local.json must contain baseUrl and token');

const keyMatch = ticketArg.match(/[A-Z][A-Z0-9]+-\d+/);
if (!keyMatch) fail('Cannot find a Jira key (e.g. SVBPP049-2954) in: ' + ticketArg);
const key = keyMatch[0];

const headers = { Authorization: `Bearer ${token}`, Accept: 'application/json' };

async function getJson(url) {
  const res = await fetch(url, { headers });
  if (!res.ok) fail(`GET ${url.replace(baseUrl, '')} -> HTTP ${res.status}`);
  return res.json();
}

fs.mkdirSync(outDir, { recursive: true });

const issue = await getJson(
  `${baseUrl}/rest/api/2/issue/${key}?fields=summary,description,issuetype,status,attachment,issuelinks,comment&expand=renderedFields`
);
const f = issue.fields;

let remoteLinks = [];
try {
  remoteLinks = await getJson(`${baseUrl}/rest/api/2/issue/${key}/remotelink`);
} catch { /* optional */ }

const md = [];
md.push(`# ${key} — ${f.summary}`);
md.push(`Type: ${f.issuetype?.name} | Status: ${f.status?.name}`);
md.push('\n## Description\n' + (f.description || '(empty)'));

const links = (f.issuelinks || []).map((l) => {
  const other = l.outwardIssue || l.inwardIssue;
  return `- ${l.type?.name} ${l.outwardIssue ? '→' : '←'} ${other?.key}: ${other?.fields?.summary}`;
});
if (links.length) md.push('\n## Linked issues\n' + links.join('\n'));

if (remoteLinks.length) {
  md.push('\n## Remote links (Confluence/requirement pages)\n' +
    remoteLinks.map((r) => `- ${r.object?.title}: ${r.object?.url}`).join('\n'));
}

const comments = f.comment?.comments || [];
if (comments.length) {
  md.push('\n## Comments\n' + comments.map((c) => `- **${c.author?.displayName}** (${c.created?.slice(0, 10)}): ${c.body}`).join('\n'));
}

// Attachments: images + PDF only (Claude can Read these)
const readable = (f.attachment || []).filter((a) => /^image\//.test(a.mimeType) || a.mimeType === 'application/pdf');
const saved = [];
for (const a of readable) {
  const res = await fetch(a.content, { headers: { Authorization: `Bearer ${token}` } });
  if (!res.ok) { console.error(`skip ${a.filename}: HTTP ${res.status}`); continue; }
  const safe = a.filename.replace(/[\\/:*?"<>|]/g, '_');
  const p = path.join(outDir, `attach_${safe}`);
  fs.writeFileSync(p, Buffer.from(await res.arrayBuffer()));
  saved.push(p);
  console.log('attachment ->', p);
}
const skipped = (f.attachment || []).filter((a) => !readable.includes(a)).map((a) => a.filename);
if (skipped.length) md.push('\n## Attachments not downloaded (non-image/PDF)\n' + skipped.map((s) => `- ${s}`).join('\n'));

const mdPath = path.join(outDir, 'ticket.md');
fs.writeFileSync(mdPath, md.join('\n') + '\n');
console.log('ticket ->', mdPath);
console.log(`Done. Read ticket.md and all ${saved.length} attachment(s) in ${outDir} before writing the analysis doc.`);
