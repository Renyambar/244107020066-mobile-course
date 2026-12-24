// Pemotret dokumentasi Minggu 12 — Catatan Saya Testing & QA (layout mobile 390x844).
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

async function typeInto(page, hintOrLabel, value, timeout = 15000) {
  const target = page
    .locator(`input[aria-label*="${hintOrLabel}"], textarea[aria-label*="${hintOrLabel}"]`)
    .or(page.locator(`flt-semantics[role="textbox"][aria-label*="${hintOrLabel}"]`))
    .first();
  await target.waitFor({ state: 'attached', timeout });
  await target.click({ delay: 40 });
  await page.keyboard.type(value, { delay: 20 });
  await page.waitForTimeout(400);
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
  async '01-home-notes'(page) {
    await openApp(page);
    await expectText(page, 'Offline-first · Minggu 12');
  },

  async '02-validasi-judul-kosong'(page) {
    await openApp(page);
    await tap(page, 'button', 'Tulis');
    await expectText(page, 'Catatan baru');
    await tap(page, 'button', 'Simpan');
    await expectText(page, 'Judul catatan tidak boleh kosong');
    await page.waitForTimeout(400);
  },

  async '03-catatan-ditambahkan'(page) {
    await openApp(page);
    await tap(page, 'button', 'Tulis');
    await expectText(page, 'Catatan baru');
    await typeInto(page, 'Judul', 'Integrasi QA Minggu 12');
    await typeInto(page, 'Isi catatan', 'Terverifikasi melalui unit, widget, dan integration test.');
    await tap(page, 'button', 'Simpan');
    await expectText(page, 'Integrasi QA Minggu 12');
    await page.waitForTimeout(500);
  },

  async '04-pencarian-catatan'(page) {
    await openApp(page);
    await tap(page, 'button', 'Tulis');
    await expectText(page, 'Catatan baru');
    await typeInto(page, 'Judul', 'Integrasi QA Minggu 12');
    await typeInto(page, 'Isi catatan', 'Verifikasi pencarian judul catatan.');
    await tap(page, 'button', 'Simpan');
    await expectText(page, 'Integrasi QA Minggu 12');
    await typeInto(page, 'Cari judul catatan', 'Integrasi QA');
    await expectText(page, 'cocok dengan');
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
