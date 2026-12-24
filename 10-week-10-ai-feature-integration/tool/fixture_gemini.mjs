// Server fixture lokal Gemini API untuk dokumentasi screenshot (tanpa API key asli).
// Pemakaian: node fixture_gemini.mjs 8082
import http from 'node:http';

const port = Number(process.argv[2] ?? 8082);

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Content-Type, x-goog-api-key',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function sseChunk(text) {
  return `data: ${JSON.stringify({
    candidates: [
      {
        content: {
          role: 'model',
          parts: [{ text }],
        },
      },
    ],
  })}\n\n`;
}

const server = http.createServer((req, res) => {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, cors);
    res.end();
    return;
  }

  let body = '';
  req.on('data', (c) => (body += c));
  req.on('end', () => {
    if (req.url?.includes('streamGenerateContent')) {
      res.writeHead(200, {
        ...cors,
        'Content-Type': 'text/event-stream; charset=utf-8',
        'Cache-Control': 'no-store',
      });
      const parts = [
        'Tentu! Untuk belajar fokus saat menyusun catatan, ',
        'gunakan teknik Pomodoro 25 menit dan matikan notifikasi. ',
        'Setelah selesai, rangkum poin utama dengan kalimatmu sendiri.',
      ];
      let i = 0;
      const timer = setInterval(() => {
        if (i < parts.length) {
          res.write(sseChunk(parts[i++]));
        } else {
          res.write('data: [DONE]\n\n');
          res.end();
          clearInterval(timer);
        }
      }, 120);
      return;
    }

    res.writeHead(200, {
      ...cors,
      'Content-Type': 'application/json; charset=utf-8',
    });
    res.end(
      JSON.stringify({
        candidates: [
          {
            content: {
              role: 'model',
              parts: [
                {
                  text: 'Ringkasan catatan: fokus pada satu topik inti dan verifikasi hasil uji.',
                },
              ],
            },
          },
        ],
      }),
    );
  });
});

server.listen(port, '127.0.0.1', () => {
  console.log(`fixture Gemini API aktif: http://127.0.0.1:${port}`);
});
