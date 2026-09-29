#!/usr/bin/env node
// Extracts every embedded image from a Confluence "export as HTML" requirement file,
// so Claude can actually view them (screenshots, drawio/mockup diagrams) before writing
// the analysis doc. Two embedding styles exist in these exports and BOTH must be handled:
//   1. <img src="data:image/...;base64,...">                — plain embedded images
//   2. <div class="drawio-macro">...<svg>...<image xlink:href="data:...">...</svg></div>
//      — drawio diagrams (Screen Sketch, flow charts). The diagram often has extra
//      vector annotations (boxes, red text, arrows) drawn directly as SVG shapes on top
//      of the embedded screenshot — those are NOT separate images, so the only way to see
//      them is to render the whole <svg>...</svg> block, not just pull out the base64 image.
//
// Usage: node extract-images.mjs --html <requirement.html> --out <output-dir>
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { chromium } from 'playwright';

function arg(name, fallback) {
  const idx = process.argv.indexOf(name);
  return idx === -1 ? fallback : process.argv[idx + 1];
}

function fail(msg) {
  console.error('Error: ' + msg);
  process.exit(1);
}

const htmlPath = arg('--html');
const outDir = arg('--out');
if (!htmlPath || !outDir) fail('Usage: node extract-images.mjs --html <file> --out <dir>');

const html = fs.readFileSync(htmlPath, 'utf8');
fs.mkdirSync(outDir, { recursive: true });

const MIN_BASE64_LEN = 2000; // skip tiny logos/icons (a few KB of real screenshot content easily exceeds this)

// --- 1. Plain <img>/<image> base64 sources (dedup by content) ---
const plainRe = /(?:src|xlink:href)=["']?data:(image\/[a-zA-Z+]+);base64,([A-Za-z0-9+/=]+)/g;
const seen = new Set();
let plainCount = 0;
let m;
while ((m = plainRe.exec(html)) !== null) {
  const [, mime, data] = m;
  if (data.length < MIN_BASE64_LEN) continue;
  const key = data.length + ':' + data.slice(0, 60);
  if (seen.has(key)) continue;
  seen.add(key);
  plainCount++;
  const ext = mime.split('/')[1].replace('svg+xml', 'svg');
  const outPath = path.join(outDir, `plain_${String(plainCount).padStart(2, '0')}.${ext}`);
  fs.writeFileSync(outPath, Buffer.from(data, 'base64'));
  console.log('plain image ->', outPath);
}

// --- 2. drawio-macro SVG diagrams (render full SVG incl. vector annotations) ---
const drawioStartRe = /<svg style=left:0px;top:0px;width:100%;height:100%[^>]*>/g;
const svgBlocks = [];
while ((m = drawioStartRe.exec(html)) !== null) {
  const start = m.index;
  const end = html.indexOf('</svg>', start);
  if (end === -1) continue;
  svgBlocks.push(html.slice(start, end + '</svg>'.length));
}
console.log(`Found ${svgBlocks.length} drawio diagram(s), ${plainCount} plain embedded image(s).`);

if (svgBlocks.length > 0) {
  const browser = await chromium.launch({ headless: true });
  const page = await browser.newPage({ viewport: { width: 1400, height: 1000 } });
  for (let i = 0; i < svgBlocks.length; i++) {
    const wrapperHtml = `<!DOCTYPE html><html><head><meta charset="utf-8"><style>body{margin:0;background:#fff;}</style></head><body>${svgBlocks[i]}</body></html>`;
    const wrapperPath = path.join(outDir, `_drawio_wrapper_${i + 1}.html`);
    fs.writeFileSync(wrapperPath, wrapperHtml);
    await page.goto('file:///' + wrapperPath.replace(/\\/g, '/'));
    await page.waitForTimeout(200);
    const outPath = path.join(outDir, `drawio_${String(i + 1).padStart(2, '0')}.png`);
    await page.screenshot({ path: outPath, fullPage: true });
    fs.unlinkSync(wrapperPath);
    console.log('drawio diagram rendered ->', outPath);
  }
  await browser.close();
}

console.log('Done. Read every file in ' + outDir + ' before writing the analysis doc.');
