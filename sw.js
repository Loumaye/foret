/* Appli PSG — Terrain : garde ses propres fichiers sur le téléphone pour marcher sans réseau.
   Aucune autre adresse n'est contactée ; les données de la forêt restent dans le stockage du navigateur.
   Lot G45 : la forêt envoyée par le PC de la maison (page du PC qui renvoie un formulaire vers « recevoir-paquet ») est
   reçue ici, sans passer par Internet, rangée dans le cache « psg-recu », puis ouverte par l'appli. */
const CACHE = "psg-terrain-v21";
const FILES = ["./", "./index.html", "./app.js", "./l93.js", "./manifest.webmanifest", "./icone-180.png", "./icone-192.png", "./icone-512.png", "./foret.jpg", "./grumes.jpg"];
self.addEventListener("install", (e) => { e.waitUntil(caches.open(CACHE).then((c) => c.addAll(FILES)).then(() => self.skipWaiting())); });
self.addEventListener("activate", (e) => {
  e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE && k !== "psg-recu").map((k) => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener("fetch", (e) => {
  const u = new URL(e.request.url);
  if (e.request.method === "POST" && u.origin === location.origin && u.pathname.endsWith("/recevoir-paquet")) {
    e.respondWith((async () => {
      const fd = await e.request.formData(), pk = fd.get("paquet");
      if (typeof pk !== "string" || !pk) return new Response("Forêt absente", { status: 400 });
      await (await caches.open("psg-recu")).put("paquet", new Response(pk, { headers: { "Content-Type": "application/json" } }));
      return Response.redirect(new URL("./#paquet-recu=" + encodeURIComponent(fd.get("attendu") || ""), location.href).href, 303);
    })());
    return;
  }
  if (e.request.method !== "GET" || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(caches.match(e.request, { ignoreSearch: true }).then((r) => r || fetch(e.request).then((res) => {
    const copy = res.clone(); if (res.ok) caches.open(CACHE).then((c) => c.put(e.request, copy)); return res;
  })));
});
