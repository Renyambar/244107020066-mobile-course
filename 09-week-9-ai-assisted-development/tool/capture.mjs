// Pemotret dokumentasi Minggu 9 — Catatan Saya (pencarian judul + empty state).
//
// Aturan main:
//   * satu perintah = satu skenario = satu proses browser;
//   * browser selalu ditutup di blok `finally`, jadi tidak ada state yang
//     terbawa ke screenshot berikutnya;
//   * viewport 390x844 (layout mobile) dengan deviceScaleFactor 2.
//
// Prasyarat:
//   1. `flutter build web --release` sudah dijalankan;
//   2. server statis aktif: `node serve.mjs ../build/web 8081`;
//   3. `npm install` di folder tool/ (playwright-core memakai Edge/Chrome sistem).
//
// Pemakaian:
//   node capture.mjs <skenario> <keluaran.png>
//   node capture.mjs probe            (dump accessibility tree untuk inspeksi)
import { chromium } from 'playwright-core';

const BASE = 'http://127.0.0.1:8081';
const [, , scenario, output] = process.argv;

if (!scenario || (!output && !scenario.startsWith('probe'))) {
  console.error('Pemakaian: node capture.mjs <skenario> <keluaran.png>');
  process.exit(1);
}

const NOTES = [
  {
    title: 'Rencana praktikum Jumat',
    body: 'Review modul Minggu 9 dan siapkan demo pencarian judul.',
  },
  {
    title: 'Resep nasi goreng kampung',
    body: 'Telur, kecap manis, dan cabai rawit.',
  },
  {
    title: 'Belanja mingguan',
    body: 'Sayur, buah, dan susu almond.',
  },
  {
    title: 'Catatan belajar Flutter',
    body: 'Riverpod, Clean Architecture, dan widget test.',
  },
  {
    title: 'Ide proyek akhir',
    body: 'Aplikasi catatan offline dengan pencarian judul.',
  },
];

// --- helper semantik Flutter web -------------------------------------------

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
  await page.waitForTimeout(450);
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

async function addNote(page, title, body) {
  await tap(page, 'button', 'Tulis');

  // Dengan ?semantics=true, Flutter web mengekspos field dialog sebagai
  // <input aria-label="Judul"> dan <textarea aria-label="Isi catatan">.
  // aria-label Judul memuat hint (baris baru), jadi cocokkan lewat prefix.
  const titleInput = page.locator('input[aria-label^="Judul"]');
  const bodyInput = page.locator('textarea[aria-label^="Isi catatan"]');
  await titleInput.waitFor({ state: 'visible', timeout: 15000 });
  await titleInput.click();
  await titleInput.pressSequentially(title, { delay: 4 });
  await bodyInput.click();
  await bodyInput.pressSequentially(body, { delay: 3 });
  await page.waitForTimeout(150);

  await tap(page, 'button', 'Simpan');
  await expectText(page, title);
  await page.waitForTimeout(350);
}

async function seedNotes(page) {
  for (const note of NOTES) {
    await addNote(page, note.title, note.body);
  }
}

async function typeQuery(page, query) {
  // Kotak pencarian adalah satu-satunya <input> di halaman utama.
  const searchInput = page.locator('input[aria-label^="Cari judul"]');
  await searchInput.waitFor({ state: 'visible', timeout: 15000 });
  await searchInput.click();
  await searchInput.pressSequentially(query, { delay: 35 });
  await page.waitForTimeout(800);
}

async function dump(page) {
  return page.evaluate(() => {
    const lines = [];
    const describe = (el) => {
      const r = el.getBoundingClientRect();
      const attrs = Array.from(el.attributes)
        .map((a) => `${a.name}=${a.value.slice(0, 60)}`)
        .join(' ');
      return `${el.tagName.toLowerCase()} [${Math.round(r.x)},${Math.round(r.y)} ${Math.round(r.width)}x${Math.round(r.height)}] ${attrs} :: ${(el.textContent || '').replace(/\s+/g, ' ').slice(0, 60)}`;
    };
    document
      .querySelectorAll('input, textarea, flt-semantics')
      .forEach((el) => lines.push(describe(el)));
    return lines.join('\n');
  });
}

// --- skenario ---------------------------------------------------------------

const scenarios = {
  async probe(page) {
    await openApp(page);
    console.log('--- setelah buka ---');
    console.log(await dump(page));
    await tap(page, 'button', 'Tulis');
    await page.waitForTimeout(900);
    console.log('--- dialog tambah ---');
    console.log(await dump(page));
    console.log('--- active element ---');
    console.log(
      await page.evaluate(() => {
        const el = document.activeElement;
        return el
          ? `${el.tagName} ${el.getAttribute('aria-label') ?? ''} ${el.getAttribute('role') ?? ''}`
          : 'none';
      }),
    );
  },

  async 'probe-search'(page) {
    await openApp(page);
    await addNote(page, NOTES[0].title, NOTES[0].body);
    await expectText(page, 'Rencana praktikum Jumat');
    console.log('--- setelah tambah 1 catatan ---');
    console.log(await dump(page));
  },

  /** 01 — query kosong: seluruh catatan tampil, kotak pencarian masih kosong. */
  async 'query-kosong'(page) {
    await openApp(page);
    await seedNotes(page);
    await expectText(page, 'Ide proyek akhir');
    await expectText(page, 'Belanja mingguan');
  },

  /** 02 — query cocok: "belajar" (huruf kecil) menemukan "Catatan belajar Flutter". */
  async 'query-cocok'(page) {
    await openApp(page);
    await seedNotes(page);
    await typeQuery(page, 'belajar');
    await expectText(page, 'Catatan belajar Flutter');
    await expectText(page, 'cocok dengan');
  },

  /** 03 — query tidak cocok: empty state + tombol Hapus pencarian. */
  async 'query-tidak-cocok'(page) {
    await openApp(page);
    await seedNotes(page);
    await typeQuery(page, 'zzz-tak-ada');
    await expectText(page, 'Catatan tidak ditemukan');
    await expectText(page, 'Hapus pencarian');
  },
};

const fn = scenarios[scenario];
if (!fn) {
  console.error(
    `Skenario "${scenario}" tidak dikenal. Tersedia: ${Object.keys(scenarios).join(', ')}`,
  );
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

page.on('console', (msg) => {
  const text = msg.text();
  if (text.startsWith('[') || msg.type() === 'error') {
    console.log(`  [console] ${text}`);
  }
});
page.on('pageerror', (err) => console.log(`  [pageerror] ${err.message}`));

try {
  console.log(`skenario: ${scenario}`);
  await fn(page);
  if (!scenario.startsWith('probe')) {
    // Pindahkan kursor ke pojok agar tidak ada hover/tooltip yang menutupi UI,
    // lalu tunggu animasi terakhir selesai sebelum memotret.
    await page.mouse.move(4, 4);
    await page.waitForTimeout(1000);
    await page.screenshot({ path: output });
    console.log(`screenshot tersimpan: ${output}`);
  }
} finally {
  await browser.close(); // tutup aplikasi; state tidak terbawa ke skenario berikutnya
}
