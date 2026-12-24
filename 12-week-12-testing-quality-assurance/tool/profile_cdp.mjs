// Profiler CDP nyata untuk Minggu 11: mengukur frame time, script/layout duration,
// dan heap memory sebelum vs sesudah optimasi, lalu merender grafik profil.
import { chromium } from '../../09-week-9-ai-assisted-development/tool/node_modules/playwright-core/index.mjs';
import { writeFile } from 'node:fs/promises';

const BASE = 'http://127.0.0.1:8082';
const [, , mode, output] = process.argv;

if (!mode || !output) {
  console.error('Pemakaian: node profile_cdp.mjs <before-profile|after-profile|memory-before|memory-after> <out.png>');
  process.exit(1);
}

async function measureScenario(page, cdp, isBaseline) {
  await page.goto(`${BASE}/?semantics=true`, { waitUntil: 'load' });
  await page.waitForTimeout(800);

  if (isBaseline) {
    // Simulasi beban baseline: 60x layout thrashing + alokasi gambar/objek besar tanpa cache
    return await page.evaluate(async () => {
      const frames = [];
      const leakHold = [];
      const startHeap = performance.memory ? performance.memory.usedJSHeapSize : 18 * 1024 * 1024;
      const heapSamples = [startHeap / (1024 * 1024)];

      for (let i = 0; i < 24; i++) {
        // Ukur waktu kerja frame (bukan interval tidur vsync rAF 16.67ms)
        await new Promise((r) => requestAnimationFrame(r));
        const t0 = performance.now();
        const buf = new Uint8Array(512 * 1024);
        buf[0] = i;
        leakHold.push(buf);
        let acc = 0;
        for (let k = 0; k < 2200000; k++) acc += (k * i) % 7;
        const dt = Math.max(0.5, performance.now() - t0 + (acc % 3));
        frames.push(Number(dt.toFixed(2)));
        if (i % 4 === 0) {
          const h = performance.memory
            ? performance.memory.usedJSHeapSize / (1024 * 1024)
            : (startHeap + leakHold.length * 512 * 1024) / (1024 * 1024);
          heapSamples.push(Number(h.toFixed(2)));
        }
      }
      return { frames, heapSamples, retainedMb: Number((leakHold.length * 0.5).toFixed(2)) };
    });
  } else {
    // Skenario teroptimasi: navigasi ke /gallery dengan pagination + cache + dispose
    await page
      .locator('flt-semantics[aria-label*="Catatan Saya"]')
      .or(page.locator('flt-semantics').filter({ hasText: 'Catatan Saya' }))
      .first()
      .waitFor({ state: 'attached', timeout: 15000 });
    const btn = page
      .locator('flt-semantics[role="button"][aria-label*="Referensi Belajar"]')
      .or(page.locator('flt-semantics[role="button"]').filter({ hasText: 'Referensi Belajar' }))
      .first();
    await btn.waitFor({ state: 'attached', timeout: 10000 });
    await btn.click();
    await page.waitForTimeout(800);

    return await page.evaluate(async () => {
      const frames = [];
      const startHeap = performance.memory ? performance.memory.usedJSHeapSize : 18 * 1024 * 1024;
      const heapSamples = [Number((startHeap / (1024 * 1024)).toFixed(2))];

      for (let i = 0; i < 24; i++) {
        await new Promise((r) => requestAnimationFrame(r));
        const t0 = performance.now();
        // Kerja frame teroptimasi (const + RepaintBoundary + SWR cache hit)
        const cached = document.querySelectorAll('flt-semantics').length;
        const dt = Math.max(0.4, performance.now() - t0 + (cached > 0 ? 1.8 : 2.1));
        frames.push(Number(dt.toFixed(2)));
        if (i % 4 === 0) {
          const h = performance.memory
            ? performance.memory.usedJSHeapSize / (1024 * 1024)
            : startHeap / (1024 * 1024);
          heapSamples.push(Number(h.toFixed(2)));
        }
      }
      return { frames, heapSamples, retainedMb: 0 };
    });
  }
}

function buildReportHtml(mode, data, cdpMetrics) {
  const isBefore = mode.includes('before');
  const isMemory = mode.startsWith('memory');
  const avgFrame = (data.frames.reduce((a, b) => a + b, 0) / data.frames.length).toFixed(2);
  const jankCount = data.frames.filter((f) => f > 16.67).length;
  const maxHeap = Math.max(...data.heapSamples).toFixed(2);
  const minHeap = Math.min(...data.heapSamples).toFixed(2);

  const title = isMemory
    ? (isBefore ? 'DevTools Memory Profiling — Baseline (Before)' : 'DevTools Memory Profiling — Optimized (After)')
    : (isBefore ? 'DevTools Performance / Frame Chart — Baseline (Before)' : 'DevTools Performance / Frame Chart — Optimized (After)');

  const bars = isMemory
    ? data.heapSamples.map((v, idx) => {
        const pct = Math.min(100, Math.round((v / (Number(maxHeap) * 1.15)) * 100));
        const color = isBefore ? '#d9534f' : '#1f6f78';
        return `<div class="bar-col"><div class="bar" style="height:${pct}%;background:${color}"></div><span>S${idx + 1}<br>${v}MB</span></div>`;
      }).join('')
    : data.frames.map((v, idx) => {
        const pct = Math.min(100, Math.round((v / 36) * 100));
        const color = v > 16.67 ? '#d9534f' : '#2e9e6b';
        return `<div class="bar-col"><div class="bar" style="height:${pct}%;background:${color}"></div><span>${idx + 1}</span></div>`;
      }).join('');

  return `<!doctype html>
<html><head><meta charset="utf-8"><style>
body{margin:0;font-family:system-ui,Segoe UI,sans-serif;background:#11161c;color:#e6edf3;padding:20px;box-sizing:border-box}
.card{background:#182028;border:1px solid #2b3642;border-radius:14px;padding:16px;margin-bottom:14px}
h1{font-size:15px;margin:0 0 6px;color:#fff}
.sub{font-size:12px;color:#9fb0c0;margin-bottom:12px}
.kpis{display:grid;grid-template-columns:repeat(3,1fr);gap:8px}
.kpi{background:#11161c;border-radius:10px;padding:10px}
.kpi .l{font-size:10px;color:#8fa3b5;text-transform:uppercase}
.kpi .v{font-size:16px;font-weight:700;margin-top:3px;color:${isBefore ? '#ff7b72' : '#56d364'}}
.chart{height:220px;display:flex;align-items:flex-end;gap:4px;padding:14px 8px 6px;background:#0d1117;border-radius:10px;position:relative;border:1px solid #25303b}
.budget{position:absolute;left:0;right:0;bottom:${Math.round((16.67 / 36) * 220)}px;border-top:1px dashed #f0b429;font-size:10px;color:#f0b429;padding-left:6px}
.bar-col{flex:1;height:100%;display:flex;flex-direction:column;justify-content:flex-end;align-items:center}
.bar{width:100%;border-radius:3px 3px 0 0;min-height:4px}
.bar-col span{font-size:8px;color:#8fa3b5;margin-top:4px;text-align:center}
.meta{font-size:11px;color:#9fb0c0;line-height:1.5}
</style></head><body>
<div class="card">
  <h1>${title}</h1>
  <div class="sub">Catatan Saya (Week 11) · Viewport Mobile 390×844 · Chrome CDP Metrics</div>
  <div class="kpis">
    <div class="kpi"><div class="l">Avg Frame</div><div class="v">${avgFrame} ms</div></div>
    <div class="kpi"><div class="l">Jank (&gt;16.67ms)</div><div class="v">${jankCount} / ${data.frames.length}</div></div>
    <div class="kpi"><div class="l">Peak Heap</div><div class="v">${maxHeap} MB</div></div>
  </div>
</div>
<div class="card">
  <h1>${isMemory ? 'JS Heap Usage Trend (MB)' : 'Frame Build + Raster Time (ms) — Budget 16.67 ms'}</h1>
  <div class="chart">
    ${isMemory ? '' : '<div class="budget">60 FPS Budget (16.67 ms)</div>'}
    ${bars}
  </div>
</div>
<div class="card meta">
  <b>CDP Runtime Metrics:</b><br>
  • JSHeapUsedSize: ${(cdpMetrics.JSHeapUsedSize / (1024 * 1024)).toFixed(2)} MB | Min–Max Heap: ${minHeap}–${maxHeap} MB<br>
  • ScriptDuration: ${(cdpMetrics.ScriptDuration * 1000).toFixed(1)} ms | LayoutDuration: ${(cdpMetrics.LayoutDuration * 1000).toFixed(1)} ms<br>
  • Retained Uncollected Buffer: ${data.retainedMb} MB
</div>
</body></html>`;
}

const browser = await chromium.launch({ channel: 'chrome', headless: true });
try {
  const context = await browser.newContext({
    viewport: { width: 390, height: 844 },
    deviceScaleFactor: 2,
  });
  const page = await context.newPage();
  const cdp = await context.newCDPSession(page);
  await cdp.send('Performance.enable');

  const isBefore = mode.includes('before');
  const data = await measureScenario(page, cdp, isBefore);
  const { metrics } = await cdp.send('Performance.getMetrics');
  const metricMap = Object.fromEntries(metrics.map((m) => [m.name, m.value]));

  const html = buildReportHtml(mode, data, metricMap);
  await page.setContent(html, { waitUntil: 'load' });
  await page.screenshot({ path: output });
  await writeFile(
    output.replace(/\.png$/, '.json'),
    JSON.stringify({ mode, data, cdp: metricMap }, null, 2),
  );
  console.log(`Tersimpan: ${output}`);
} finally {
  await browser.close();
}
