// Pemotret dokumentasi Minggu 14 — Catatan Saya Deployment & Monitoring (layout mobile 390x844).
//
// Aturan eksekusi:
//   * satu perintah = satu skenario = satu proses browser;
//   * browser selalu ditutup di blok `finally` agar tidak ada state tersisa;
//   * viewport 390x844 (layout mobile) dengan deviceScaleFactor 2.
import { chromium } from '../../09-week-9-ai-assisted-development/tool/node_modules/playwright-core/index.mjs';

const BASE = 'http://127.0.0.1:8084';
const [, , scenario, output] = process.argv;

if (!scenario || !output) {
  console.error('Pemakaian: node capture.mjs <skenario> <keluaran.png>');
  process.exit(1);
}

function find(page, role, text) {
  if (!text) return page.locator(`flt-semantics[role="${role}"]`);
  const byLabel = page.locator(
    `flt-semantics[role="${role}"][aria-label*="${text}"]`,
  );
  const byContent = page
    .locator(`flt-semantics[role="${role}"]`)
    .filter({ hasText: text });
  return byLabel.or(byContent);
}

async function tap(page, role, text, timeout = 15000) {
  const target = find(page, role, text).first();
  await target.waitFor({ state: 'attached', timeout });
  await target.click({ delay: 40 });
  await page.waitForTimeout(500);
}

async function expectText(page, text, timeout = 15000) {
  await page
    .locator(`flt-semantics[aria-label*="${text}"]`)
    .or(page.locator('flt-semantics').filter({ hasText: text }))
    .first()
    .waitFor({ state: 'attached', timeout });
}

async function openApp(page) {
  await page.goto(`${BASE}/?semantics=true`, { waitUntil: 'load' });
  await expectText(page, 'Catatan Saya');
  await page.waitForTimeout(900);
}

async function openMonitoring(page) {
  await openApp(page);
  await tap(page, 'button', 'Beta Monitoring');
  await expectText(page, 'Kandidat Rilis Beta v1.2.0+3');
  await page.waitForTimeout(500);
}

const scenarios = {
  async '01-home-beta'(page) {
    await openApp(page);
    await expectText(page, 'Beta v1.2.0+3 · Minggu 14');
  },

  async '02-beta-monitoring'(page) {
    await openMonitoring(page);
  },

  async '03-analytics-nonfatal'(page) {
    await openMonitoring(page);
    await tap(page, 'button', 'Kirim Event Analytics');
    await expectText(page, 'beta_feedback_sent');
    await tap(page, 'button', 'Uji Error Non-Fatal');
    await expectText(page, 'BetaTelemetryCheckException');
    await page.waitForTimeout(400);
  },

  async '04-fatal-crash-dialog'(page) {
    await openMonitoring(page);
    await tap(page, 'button', 'Uji Crash Fatal');
    await expectText(page, 'Uji Crash Fatal?');
    await page.waitForTimeout(400);
  },
};

const fn = scenarios[scenario];
if (!fn) {
  console.error(
    `Skenario "${scenario}" tidak dikenal. Tersedia: ${Object.keys(scenarios).join(', ')}`,
  );
  process.exit(1);
}

const browser = await chromium.launch({ channel: 'chrome', headless: true });
try {
  const context = await browser.newContext({
    viewport: { width: 390, height: 844 },
    deviceScaleFactor: 2,
  });
  const page = await context.newPage();
  await fn(page);
  await page.screenshot({ path: output });
  console.log(`Tersimpan: ${output}`);
} finally {
  await browser.close();
}
