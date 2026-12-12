/* Appli PSG — Terrain : garde ses propres fichiers sur le téléphone pour marcher sans réseau.
   Aucune autre adresse n'est contactée ; les données de la forêt restent dans le stockage du navigateur. */
const CACHE = "psg-terrain-v3";
const FILES = ["./", "./index.html", "./app.js", "./l93.js", "./manifest.webmanifest", "./icone-180.png", "./icone-192.png", "./icone-512.png"];
self.addEventListener("install", (e) => { e.waitUntil(caches.open(CACHE).then((c) => c.addAll(FILES)).then(() => self.skipWaiting())); });
self.addEventListener("activate", (e) => {
  e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener("fetch", (e) => {
  if (e.request.method !== "GET" || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(caches.match(e.request, { ignoreSearch: true }).then((r) => r || fetch(e.request).then((res) => {
    const copy = res.clone(); if (res.ok) caches.open(CACHE).then((c) => c.put(e.request, copy)); return res;
  })));
});
