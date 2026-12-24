// Pemotret dokumentasi Minggu 11 — Catatan Saya Performance Optimization (layout mobile 390x844).
//
// Aturan eksekusi:
//   * satu perintah = satu skenario = satu proses browser;
//   * browser selalu ditutup di blok `finally` agar tidak ada state tersisa;
//   * viewport 390x844 (layout mobile) dengan deviceScaleFactor 2.
import { chromium } from '../../09-week-9-ai-assisted-development/tool/node_modules/playwright-core/index.mjs';

const BASE = 'http://127.0.0.1:8082';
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

const scenarios = {
  async '01-home-optimized'(page) {
    await openApp(page);
    await expectText(page, 'Offline-first');
  },

  async '02-gallery-cached-image'(page) {
    await openApp(page);
    await tap(page, 'button', 'Referensi Belajar');
    await expectText(page, 'Referensi Belajar');
    await page.waitForTimeout(1200);
  },

  async '03-perf-lab'(page) {
    await openApp(page);
    await tap(page, 'button', 'Performance Lab');
    await expectText(page, 'Performance Lab');
    await tap(page, 'button', 'Jalankan Micro-Benchmark');
    await expectText(page, 'lebih cepat');
    await page.waitForTimeout(400);
  },

  async '04-chat-repaint-boundary'(page) {
    await openApp(page);
    await tap(page, 'button', 'Tanya AI');
    await expectText(page, 'Asisten Catatan');
    await page.waitForTimeout(500);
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
