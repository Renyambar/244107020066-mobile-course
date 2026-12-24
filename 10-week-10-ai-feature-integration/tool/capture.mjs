// Pemotret dokumentasi Minggu 10 — Catatan Saya AI (layout mobile 390x844).
//
// Aturan eksekusi:
//   * satu perintah = satu skenario = satu proses browser;
//   * browser selalu ditutup di blok `finally` agar tidak ada state tersisa;
//   * viewport 390x844 (layout mobile) dengan deviceScaleFactor 2.
import { chromium } from '../../09-week-9-ai-assisted-development/tool/node_modules/playwright-core/index.mjs';

const BASE = 'http://127.0.0.1:8081';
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

async function tap(page, role, text, timeout = 20000) {
  const target = find(page, role, text).first();
  await target.waitFor({ state: 'attached', timeout });
  await target.click({ delay: 40 });
  await page.waitForTimeout(500);
}

async function expectText(page, text, timeout = 20000) {
  await page
    .locator(`flt-semantics[aria-label*="${text}"]`)
    .or(page.locator('flt-semantics').filter({ hasText: text }))
    .first()
    .waitFor({ state: 'attached', timeout });
}

async function openApp(page) {
  await page.goto(`${BASE}/?semantics=true`, { waitUntil: 'load' });
  await expectText(page, 'Catatan Saya');
  await page.waitForTimeout(1000);
}

async function openChat(page) {
  await openApp(page);
  await tap(page, 'button', 'Tanya AI');
  await expectText(page, 'Asisten Catatan');
  await page.waitForTimeout(600);
}

const scenarios = {
  async '01-home-tanya-ai'(page) {
    await openApp(page);
    await expectText(page, 'Tanya AI');
  },

  async '02-chat-empty'(page) {
    await openChat(page);
    await expectText(page, 'Halo, aku Asisten Catatan');
  },

  async '03-api-key-dialog'(page) {
    await openChat(page);
    await tap(page, 'button', 'Atur API key');
    await expectText(page, 'API Key Gemini');
  },

  async '04-privacy-guard'(page) {
    await openChat(page);
    const input = page.locator('input[aria-label*="Tulis pertanyaan"], textarea[aria-label*="Tulis pertanyaan"]').first();
    await input.waitFor({ state: 'visible', timeout: 15000 });
    await input.click();
    await input.pressSequentially('NIK saya 3507123456789012 tolong cek', { delay: 15 });
    await tap(page, 'button', 'Kirim');
    await expectText(page, 'data pribadi');
  },

  async '05-chat-streaming'(page) {
    await openChat(page);
    await tap(page, 'button', 'Atur API key');
    await expectText(page, 'API Key Gemini');
    const keyInput = page.locator('input[aria-label*="API key"]').first();
    await keyInput.waitFor({ state: 'visible', timeout: 15000 });
    await keyInput.click();
    await keyInput.pressSequentially('demo-fixture-key-1234567890', { delay: 10 });
    await tap(page, 'button', 'Simpan');
    await expectText(page, 'API key tersimpan di perangkat');
    const input = page.locator('input[aria-label*="Tulis pertanyaan"], textarea[aria-label*="Tulis pertanyaan"]').first();
    await input.waitFor({ state: 'visible', timeout: 15000 });
    await input.click();
    await input.pressSequentially('Bagaimana tips belajar fokus saat menyusun catatan?', { delay: 12 });
    await tap(page, 'button', 'Kirim');
    await expectText(page, 'Pomodoro');
  },

  async '06-chat-fallback'(page) {
    await openChat(page);
    const input = page.locator('input[aria-label*="Tulis pertanyaan"], textarea[aria-label*="Tulis pertanyaan"]').first();
    await input.waitFor({ state: 'visible', timeout: 15000 });
    await input.click();
    await input.pressSequentially('Bagaimana tips belajar fokus saat menyusun catatan?', { delay: 12 });
    await tap(page, 'button', 'Kirim');
    await expectText(page, 'MODE OFFLINE');
  },

  async '07-attachment-sheet'(page) {
    await openChat(page);
    await tap(page, 'button', 'Lampirkan gambar atau suara');
    await expectText(page, 'Lampirkan ke AI');
  },
};

const fn = scenarios[scenario];
if (!fn) {
  console.error(`Skenario "${scenario}" tidak dikenal. Tersedia: ${Object.keys(scenarios).join(', ')}`);
  process.exit(1);
}

const browser = await chromium.launch({
  channel: process.env.CAPTURE_CHANNEL || 'msedge',
  headless: true,
});
const context = await browser.newContext({
  viewport: { width: 390, height: 844 },
  deviceScaleFactor: 2,
  locale: 'id-ID',
  colorScheme: 'light',
});
const page = await context.newPage();
page.on('pageerror', (err) => console.log(`  [pageerror] ${err.message}`));

try {
  console.log(`skenario: ${scenario}`);
  await fn(page);
  await page.mouse.move(4, 4);
  await page.waitForTimeout(900);
  await page.screenshot({ path: output });
  console.log(`screenshot tersimpan: ${output}`);
} finally {
  await browser.close();
}
