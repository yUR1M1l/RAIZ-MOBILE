const CACHE = 'raiz-dados-v1';
const LOCAL = ['./index.html', './style.css', './app.js', '../config/persistencia-config.js'];
self.addEventListener('install', evt => evt.waitUntil(caches.open(CACHE).then(c => c.addAll(LOCAL)).then(() => self.skipWaiting())));
self.addEventListener('activate', evt => evt.waitUntil(self.clients.claim()));
self.addEventListener('fetch', evt => {
  const u = new URL(evt.request.url);
  if (evt.request.method !== 'GET' || u.origin !== self.location.origin) return;
  evt.respondWith(fetch(evt.request).then(res => { if (res.ok) { const copy = res.clone(); caches.open(CACHE).then(c => c.put(evt.request, copy)); } return res; }).catch(() => caches.match(evt.request)));
});
