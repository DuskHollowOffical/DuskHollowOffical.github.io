// Keeps DUSKHOLLOW playable offline: every file is stored on the headset the first time the app opens.
const V = 'duskhollow-617aba6e88';
const FILES = ["./", "./fonts/creepster-latin-400-normal.woff2", "./fonts/fonts.css", "./fonts/rubik-latin-400-normal.woff2", "./fonts/rubik-latin-600-normal.woff2", "./fonts/rubik-latin-800-normal.woff2", "./fonts/vt323-latin-400-normal.woff2", "./icons/icon-192.png", "./icons/icon-512.png", "./icons/icon-maskable-512.png", "./index.html", "./lib/peerjs.min.js", "./lib/three.core.min.js", "./lib/three.module.min.js", "./manifest.webmanifest"];
self.addEventListener('install', e => e.waitUntil(caches.open(V).then(c => c.addAll(FILES)).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== V).map(k => caches.delete(k)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
  const r = e.request, u = new URL(r.url);
  if (r.method !== 'GET' || u.origin !== location.origin) return;
  if (r.mode === 'navigate') { // the newest game when online, the stored one when not
    e.respondWith(fetch(r).then(res => { const copy = res.clone(); caches.open(V).then(c => c.put('./index.html', copy)); return res; }).catch(() => caches.match('./index.html')));
    return;
  }
  e.respondWith(caches.match(r, { ignoreSearch: true }).then(hit => hit || fetch(r)));
});
