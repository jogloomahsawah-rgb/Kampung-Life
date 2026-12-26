// Saat online selalu memakai versi terbaru (server cukup menjawab "tidak berubah");
// cache hanya dipakai ketika jaringan putus.
const CACHE = 'kampung-life';
const FILES = ['index.html', 'index.js', 'index.wasm', 'index.pck', 'index.icon.png', 'index.apple-touch-icon.png',
	'index.manifest.json', 'index.audio.worklet.js', 'index.audio.position.worklet.js', 'privasi.html'];

self.addEventListener('install', (event) => {
	self.skipWaiting();
	event.waitUntil(caches.open(CACHE).then((cache) => cache.addAll(FILES)));
});

self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()));

self.addEventListener('fetch', (event) => {
	const url = new URL(event.request.url);
	if (event.request.method !== 'GET' || !url.href.startsWith(self.registration.scope)) {
		return;
	}
	const key = url.pathname.endsWith('/') ? url.origin + url.pathname + 'index.html' : url.origin + url.pathname;
	event.respondWith((async () => {
		const cache = await caches.open(CACHE);
		try {
			const response = await fetch(url.href, { cache: 'no-cache' });
			if (response.ok) {
				event.waitUntil(cache.put(key, response.clone()));
			}
			return response;
		} catch (error) {
			const saved = await cache.match(key);
			if (saved) {
				return saved;
			}
			throw error;
		}
	})());
});
