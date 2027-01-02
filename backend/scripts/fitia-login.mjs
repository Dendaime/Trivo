#!/usr/bin/env node
import http from 'node:http';
import { exec } from 'node:child_process';

const PORT = 60166;
const FIREBASE_KEY =
  process.env.FITIA_FIREBASE_KEY?.trim() ||
  'AIzaSyDuydfUsIFGRZttSiB3mEy0yBwAnnAa2yA';

const html = `<!doctype html>
<html lang="es">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Conectar Fitia · Trivo</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; background: #0B0E14; color: #F8FAFC; display: flex; align-items: center; justify-content: center; min-height: 100vh; margin: 0; padding: 24px; }
    .card { background: #141923; border: 1px solid #2B3445; border-radius: 20px; padding: 32px 24px; max-width: 440px; width: 100%; text-align: center; }
    button { background: #0099DB; color: white; border: 0; border-radius: 12px; padding: 14px 22px; font-size: 16px; font-weight: 700; cursor: pointer; }
    button:disabled { opacity: 0.5; cursor: wait; }
    p { color: #94A3B8; line-height: 1.5; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Conectar Fitia a Trivo</h1>
    <p>Iniciá sesión con la misma cuenta de Google que usás en Fitia. Esto imprime tu <code>FITIA_REFRESH_TOKEN</code> en la Terminal para pegarlo una sola vez en Vercel.</p>
    <button id="login" disabled>Continuar con Google</button>
    <p id="status">Cargando...</p>
  </div>
  <script type="module">
    import { initializeApp } from 'https://www.gstatic.com/firebasejs/12.4.0/firebase-app.js';
    import { initializeAuth, inMemoryPersistence, browserPopupRedirectResolver, signInWithPopup, GoogleAuthProvider } from 'https://www.gstatic.com/firebasejs/12.4.0/firebase-auth.js';

    const app = initializeApp({
      apiKey: '${FIREBASE_KEY}',
      authDomain: 'fitia-27c84.firebaseapp.com',
      projectId: 'fitia-27c84',
    });
    const auth = initializeAuth(app, {
      persistence: inMemoryPersistence,
      popupRedirectResolver: browserPopupRedirectResolver,
    });

    const btn = document.getElementById('login');
    const status = document.getElementById('status');
    btn.disabled = false;
    status.textContent = 'Listo. Tocá el botón.';

    btn.onclick = async () => {
      btn.disabled = true;
      status.textContent = 'Completá el inicio de sesión de Google...';
      try {
        const result = await signInWithPopup(auth, new GoogleAuthProvider());
        const refreshToken = result.user.refreshToken;
        const uid = result.user.uid;
        const email = result.user.email || '';
        const res = await fetch('/done', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ refreshToken, uid, email }),
        });
        if (!res.ok) throw new Error('Error enviando el token al script local');
        status.textContent = '¡Listo! Ya podés volver a la Terminal y copiar tu FITIA_REFRESH_TOKEN.';
      } catch (err) {
        status.textContent = 'Error: ' + (err?.message || err);
        btn.disabled = false;
      }
    };
  </script>
</body>
</html>`;

const server = http.createServer((req, res) => {
  if (req.method === 'GET' && req.url === '/') {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(html);
    return;
  }

  if (req.method === 'POST' && req.url === '/done') {
    let body = '';
    req.on('data', (chunk) => {
      body += chunk;
    });
    req.on('end', () => {
      try {
        const data = JSON.parse(body);
        console.log('\n========================================');
        console.log('FITIA CONECTADO:', data.email);
        console.log('FITIA_UID=' + data.uid);
        console.log('\nCopiá este valor y pegalo en Vercel como FITIA_REFRESH_TOKEN:\n');
        console.log(data.refreshToken);
        console.log('========================================\n');
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ ok: true }));
        setTimeout(() => process.exit(0), 400);
      } catch (err) {
        res.writeHead(400, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ ok: false, error: String(err) }));
      }
    });
    return;
  }

  res.writeHead(404);
  res.end('Not found');
});

const url = `http://localhost:${PORT}`;
server.listen(PORT, '127.0.0.1', () => {
  console.log(`\nAbrí esta URL en tu navegador (se intenta abrir sola):\n  ${url}\n`);
  if (process.platform === 'darwin') {
    exec(`open "${url}"`);
  }
});
