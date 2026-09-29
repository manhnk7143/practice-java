#!/usr/bin/env node
// Optional live-UI verification for awxadmin-testcase-writer.
// Only run this when the user explicitly asks Claude to self-verify the UI
// instead of describing it manually. Uses Playwright installed locally in
// cowork-admin-be (package.json + node_modules) — fully independent from
// any other project/skill's Playwright install or config.
//
// Usage:
//   node verify-ui.mjs snapshot --config <config.local.json> --route /some/path [--steps '[...]']
//   node verify-ui.mjs check    --config <config.local.json> --route /some/path --locators '[...]' [--steps '[...]']
//
// Never installs Playwright/browsers itself and never prints credentials.
//
// IMPORTANT (Git Bash on Windows): prefix invocations with MSYS_NO_PATHCONV=1,
// otherwise Git Bash mangles route/CSS-selector arguments that start with "/"
// (e.g. "/" becomes "C:/Program Files/Git/") before Node ever sees them.
//   MSYS_NO_PATHCONV=1 node verify-ui.mjs snapshot --config ... --route "/"

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

const SKILL_ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const WORKSPACE_ROOT = 'C:/Users/R40369/Desktop/work/cowork-admin-be';

function arg(name, fallback) {
  const idx = process.argv.indexOf(name);
  if (idx === -1) return fallback;
  return process.argv[idx + 1];
}

function fail(msg) {
  console.error('Error: ' + msg);
  process.exit(1);
}

function findPlaywright(startDir) {
  let dir = path.resolve(startDir);
  for (let i = 0; i < 8; i++) {
    const candidate = path.join(dir, 'node_modules', 'playwright');
    if (fs.existsSync(candidate)) return candidate;
    const parent = path.dirname(dir);
    if (parent === dir) break;
    dir = parent;
  }
  return null;
}

async function loadPlaywright(playwrightRootHint) {
  const searchRoots = [playwrightRootHint, WORKSPACE_ROOT, SKILL_ROOT, process.cwd()].filter(Boolean);

  for (const root of searchRoots) {
    const pkgDir = findPlaywright(root);
    if (pkgDir) {
      const require = createRequire(import.meta.url);
      return require(pkgDir);
    }
  }
  fail(
    `Playwright not found. Run "npm install" in ${WORKSPACE_ROOT} (package.json already declares it as a devDependency), ` +
      'or pass --playwright-root <dir> pointing at a project that has Playwright installed.'
  );
}

function loadConfig(configPath) {
  if (!fs.existsSync(configPath)) fail(`Config not found: ${configPath}`);
  const cfg = JSON.parse(fs.readFileSync(configPath, 'utf8'));
  if (!cfg.baseUrl) fail('config.baseUrl is required');
  return cfg;
}

async function resolveLocator(page, target) {
  switch (target.kind) {
    case 'role':
      return page.getByRole(target.role, target.name ? { name: target.name } : undefined);
    case 'label':
      return page.getByLabel(target.value);
    case 'placeholder':
      return page.getByPlaceholder(target.value);
    case 'text':
      return page.getByText(target.value);
    case 'css':
      return page.locator(target.value);
    default:
      fail(`Unsupported locator kind: ${target.kind}`);
  }
}

async function runSteps(page, baseUrl, steps) {
  for (const step of steps || []) {
    switch (step.action) {
      case 'goto':
        await page.goto(new URL(step.path, baseUrl).toString());
        break;
      case 'click':
        await (await resolveLocator(page, step.target)).click();
        break;
      case 'fill':
        await (await resolveLocator(page, step.target)).fill(step.value ?? '');
        break;
      case 'select':
        await (await resolveLocator(page, step.target)).selectOption(step.value);
        break;
      case 'check':
        await (await resolveLocator(page, step.target)).check();
        break;
      case 'press':
        await page.keyboard.press(step.key);
        break;
      case 'wait':
        await page.waitForTimeout(step.ms ?? 500);
        break;
      case 'waitUrl':
        await page.waitForURL((url) => url.toString().includes(step.contains));
        break;
      default:
        fail(`Unsupported step action: ${step.action}`);
    }
  }
}

async function login(page, baseUrl, login) {
  if (!login) return;
  await page.goto(new URL(login.path, baseUrl).toString());
  await (await resolveLocator(page, login.usernameTarget)).fill(login.username);
  await (await resolveLocator(page, login.passwordTarget)).fill(login.password);
  await (await resolveLocator(page, login.submitTarget)).click();
  if (login.successUrlContains) {
    await page.waitForURL((url) => url.toString().includes(login.successUrlContains), { timeout: 15000 });
  }
}

async function snapshotInteractiveElements(page) {
  return page.evaluate(() => {
    const selectors = 'a, button, input, select, textarea, [role], [aria-label], summary';
    const nodes = Array.from(document.querySelectorAll(selectors));
    const out = [];
    for (const el of nodes) {
      const rect = el.getBoundingClientRect();
      if (rect.width === 0 || rect.height === 0) continue;
      const style = window.getComputedStyle(el);
      if (style.visibility === 'hidden' || style.display === 'none') continue;
      const role = el.getAttribute('role') || el.tagName.toLowerCase();
      const name =
        el.getAttribute('aria-label') ||
        el.getAttribute('placeholder') ||
        (el.innerText ? el.innerText.trim().slice(0, 80) : '') ||
        el.getAttribute('value') ||
        '';
      if (!name) continue;
      out.push({ role, name });
      if (out.length >= 300) break;
    }
    return out;
  });
}

async function main() {
  const command = process.argv[2];
  if (!['snapshot', 'check'].includes(command)) {
    fail('First argument must be "snapshot" or "check"');
  }

  const configPath = arg('--config');
  if (!configPath) fail('Missing --config <path to config.local.json>');
  const route = arg('--route', '/');
  const stepsRaw = arg('--steps');
  const steps = stepsRaw ? JSON.parse(stepsRaw) : [];
  const playwrightRootHint = arg('--playwright-root');

  const cfg = loadConfig(configPath);
  const pw = await loadPlaywright(playwrightRootHint || path.dirname(path.dirname(configPath)));

  const launchOpts = { headless: cfg.browser?.headless ?? true };
  if (cfg.browser?.channel) launchOpts.channel = cfg.browser.channel; // e.g. "chrome" or "msedge" to use the real installed browser
  const browser = await pw.chromium.launch(launchOpts);
  try {
    const page = await browser.newPage({ viewport: { width: 1920, height: 960 } });
    await login(page, cfg.baseUrl, cfg.login);
    await page.goto(new URL(route, cfg.baseUrl).toString());
    await runSteps(page, cfg.baseUrl, steps);
    await page.waitForLoadState('networkidle').catch(() => {});

    if (command === 'snapshot') {
      const elements = await snapshotInteractiveElements(page);
      console.log(JSON.stringify({ url: page.url(), title: await page.title(), elements }, null, 2));
    } else {
      const locatorsRaw = arg('--locators');
      if (!locatorsRaw) fail('Missing --locators <json array>');
      const locators = JSON.parse(locatorsRaw);
      const results = [];
      for (const target of locators) {
        const loc = await resolveLocator(page, target);
        const count = await loc.count();
        let text = null;
        if (count === 1) text = (await loc.first().innerText().catch(() => null)) ?? (await loc.first().getAttribute('value').catch(() => null));
        results.push({ target, matches: count, text });
      }
      console.log(JSON.stringify({ url: page.url(), results }, null, 2));
    }
  } finally {
    await browser.close();
  }
}

main().catch((err) => {
  console.error('Error:', err.message);
  process.exit(1);
});
