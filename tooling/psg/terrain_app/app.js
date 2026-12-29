/* Appli PSG — Terrain (lot G29) : relevés hors connexion sur téléphone (iPhone et Android).
 * Les données de la forêt viennent d'un fichier préparé par l'appli du PC (« Préparer le téléphone ») et restent dans le
 * stockage du navigateur du téléphone ; les relevés repartent vers le PC dans un fichier (« Vers le PC »).
 * L'appli ne calcule rien sur les relevés : placettes en comptage brut par essence et classe de diamètre (méthode des
 * fiches de 2024), flore et sol tels qu'observés ; aucune adresse Internet n'est contactée. Depuis le lot G45, les relevés
 * peuvent aussi aller directement au PC de la maison par le Wi-Fi : seules les adresses du réseau local sont acceptées
 * (LAN_HTTP ci-dessous, vérifiées par isLan). */
"use strict";
const VERSION = "20 (30/12/2026)";
const LAN_HTTP = "http://";   // seul usage : la page relais du PC, sur le réseau local (lot G45)
const isLan = (u) => { const m = /^http:\/\/([^/:]+)(:\d+)?\/?$/.exec(u || ""); if (!m) return false; const a = m[1].split(".").map(Number);
  return /\.local$/i.test(m[1]) || (a.length === 4 && a.every((x) => x >= 0 && x <= 255) && (a[0] === 10 || (a[0] === 172 && a[1] >= 16 && a[1] <= 31) || (a[0] === 192 && a[1] === 168))); };
const PAQUET_FORMAT = "psg-terrain-paquet/1", RELEVE_FORMAT = "psg-terrain-releve/1";
const $ = (s) => document.querySelector(s);
function h(tag, attrs, ...kids) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v == null || v === false) continue;
    if (k.startsWith("on")) e.addEventListener(k.slice(2), v);
    else if (k === "value") e.value = v;
    else e.setAttribute(k, v === true ? "" : v);
  }
  for (const k of kids.flat()) if (k != null && k !== false) e.append(k instanceof Node ? k : document.createTextNode(String(k)));
  return e;
}
const SVGNS = "http://www.w3.org/2000/svg";   // espace de noms SVG : un identifiant, aucune connexion
function hi(d, s) {
  const w = document.createElement("span"), z = s || 24;
  w.innerHTML = '<svg width="' + z + '" height="' + z + '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + d + "</svg>";
  return w.firstChild;
}
const IC = { home: '<path d="M3 11 12 4l9 7v9H3z"/>', plus: '<path d="M12 5v14M5 12h14"/>', map: '<path d="M9 4 3 6v14l6-2 6 2 6-2V4l-6 2z"/><path d="M9 4v14M15 6v14"/>', list: '<path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/>',
  send: '<path d="M4 12h12M12 6l6 6-6 6"/>', plot: '<circle cx="12" cy="12" r="9"/><path d="M12 8v8M8 12h8"/>',
  leaf: '<path d="M5 19c0-9 6-14 14-14 0 8-5 14-14 14z"/><path d="M5 19 13 11"/>', soil: '<path d="M3 7h18M3 12h18M3 17h18"/>',
  photo: '<path d="M4 7h4l2-3h4l2 3h4v13H4z"/><circle cx="12" cy="13" r="3.5"/>', tree: '<path d="M12 3 5 14h4l-2 4h10l-2-4h4z"/><path d="M12 18v3"/>',
  target: '<circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="2"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3"/>',
  book: '<path d="M5 4h11a3 3 0 0 1 3 3v13H8a3 3 0 0 1-3-3z"/><path d="M9 9h6M9 13h6"/>', hammer: '<path d="m14 4 6 6-3 3-6-6z"/><path d="M12.5 8.5 4 17l3 3 8.5-8.5"/>' };
const today = () => { const d = new Date(); return new Date(d - d.getTimezoneOffset() * 60000).toISOString().slice(0, 10); };
const uid = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 7);
const fr = (x, n) => Number(x).toFixed(n).replace(".", ",");
const norm = (s) => String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");

// ---------- stockage (IndexedDB : le paquet dépasse la place de localStorage) ----------
let dbp = null;
function db() {
  if (!dbp) dbp = new Promise((ok, ko) => { const r = indexedDB.open("psg-terrain", 1);
    r.onupgradeneeded = () => r.result.createObjectStore("kv"); r.onsuccess = () => ok(r.result); r.onerror = () => ko(r.error); });
  return dbp;
}
async function kget(k) { const d = await db(); return new Promise((ok, ko) => { const r = d.transaction("kv").objectStore("kv").get(k); r.onsuccess = () => ok(r.result); r.onerror = () => ko(r.error); }); }
async function kset(k, v) { const d = await db(); return new Promise((ok, ko) => { const t = d.transaction("kv", "readwrite"); t.objectStore("kv").put(v, k); t.oncomplete = () => ok(); t.onerror = () => ko(t.error); }); }
async function kdel(k) { const d = await db(); return new Promise((ok) => { const t = d.transaction("kv", "readwrite"); t.objectStore("kv").delete(k); t.oncomplete = () => ok(); }); }

// Plusieurs forêts sur le téléphone (version 3) : « forets » = liste courte (nom, contours, petite photo aérienne,
// relevés en attente) ; « paquet:<id> » = fichier complet préparé par le PC ; « releves:<id> » = relevés de cette forêt.
let IDX = [];                                   // forêts du téléphone
let CUR = "";                                   // forêt ouverte
let P = null;                                   // paquet de la forêt ouverte
let R = null;                                   // relevés de la forêt ouverte
let CFG = { observer: "" };
// lot G143 : carnet de la forêt (« journal ») et martelages (« marks ») gardés avec les relevés ; les relevés enregistrés
// par les versions 17 et avant n'ont pas ces deux listes : fixR les ajoute vides à la lecture
const blankR = () => ({ placettes: [], flora: [], soil: [], photos: [], journal: [], marks: [], exported: null, changed: null });
const DRY_ALIAS = { "Douglas sec": "Douglas" };   // décision du 29/12/2026 : « Douglas sec » n'est plus une essence, c'est du Douglas sec sur pied
function dryAlias(o) {   // comptages déjà faits sous « Douglas sec » : rangés dans les tiges sèches du Douglas
  for (const [old, sp] of Object.entries(DRY_ALIAS)) { const m = o && o.counts && o.counts[old]; if (!m) continue;
    for (const [c, n] of Object.entries(m)) if (Number(n) > 0) { o.dead = o.dead || {}; o.dead[sp] = o.dead[sp] || {}; o.dead[sp][c] = (Number(o.dead[sp][c]) || 0) + Number(n); }
    delete o.counts[old]; }
}
const livingSpecies = (l) => (l || []).filter((e) => !(e in DRY_ALIAS));   // la liste d'un ancien paquet peut encore la porter
function fixR(r) { for (const k of ["journal", "marks"]) if (!Array.isArray(r[k])) r[k] = []; for (const o of (r.placettes || []).concat(r.marks)) dryAlias(o); return r; }
const slug = (t) => norm(t).replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || "foret";
// lot G145 : arbres verts ou secs. « counts » = tiges vertes (sens inchangé), « dead » = tiges sèches sur pied, même forme,
// absent quand il n'y en a pas (relevés des versions 18 et avant : jamais de « dead », lus tels quels)
let deadMode = false;                           // bascule « Verts / Secs » des écrans placette et martelage ; revient à Verts à chaque ouverture
const stemSum = (o) => Object.values(o || {}).reduce((a, m) => a + Object.values(m || {}).reduce((x, y) => x + (Number(y) || 0), 0), 0);
const stemSp = (r) => [...new Set(Object.keys(r.counts || {}).concat(Object.keys(r.dead || {})))];   // essences ouvertes, vertes ou sèches
const stemAct = (r) => (deadMode ? r.dead : r.counts) || {};   // comptage en cours de saisie (lecture seule)
function stemAdd(r, e, c, d) {   // + ou − une tige dans le comptage en cours ; une essence ou un « dead » vidé est retiré
  const k = deadMode ? "dead" : "counts"; if (!r[k]) r[k] = {};
  const m = r[k][e] = r[k][e] || {}; m[c] = Math.max(0, (Number(m[c]) || 0) + d); if (!m[c]) delete m[c]; if (!Object.keys(m).length) delete r[k][e];
  if (k === "dead" && !Object.keys(r.dead).length) delete r.dead;
}
function stemOpen(r, e) { const k = deadMode ? "dead" : "counts"; if (!r[k]) r[k] = {}; r[k][e] = r[k][e] || {}; }   // « Autre essence » : créée dans le comptage en cours
function deadOut(d) {   // « dead » tel qu'il part vers le PC : essences sans tige retirées ; null quand il n'y a aucune tige sèche
  const o = {}; for (const [sp, m] of Object.entries(d || {})) if (m && Object.keys(m).length) o[sp] = m;
  return Object.keys(o).length ? o : null;
}
function placettesOut(list) {   // placettes du fichier de relevé : la clé « dead » est absente quand il n'y a aucune tige sèche (forme des anciens relevés)
  return list.map((p) => { if (!("dead" in p)) return p; const q = Object.assign({}, p), d = deadOut(p.dead); if (d) q.dead = d; else delete q.dead; return q; });
}
const stemText = (r) => { const d = stemSum(r.dead); return d ? stemSum(r.counts) + " verte(s), " + d + " sèche(s)" : stemSum(r.counts) + " tige(s)"; };   // ligne des listes
function vmSwitch(up) {   // bascule à deux états, juste au-dessus des classes de diamètre
  const b = (dead, t) => h("button", Object.assign({ "aria-pressed": String(deadMode === dead), onclick: () => { deadMode = dead; up(); } }, dead ? { class: "mo" } : {}), t);
  return h("div", { class: "vm", role: "group", "aria-label": "Arbres verts ou secs" }, b(false, "Verts"), b(true, "Secs"));
}
const countR = (r) => r ? r.placettes.length + r.flora.length + r.soil.length + r.photos.length + (r.journal || []).length + (r.marks || []).length : 0;
let saving = Promise.resolve();
function saveIdx() { saving = saving.then(() => kset("forets", IDX)).catch((e) => toast("Enregistrement impossible sur le téléphone : " + e.message)); }
function saveR() {
  R.changed = new Date().toISOString();
  const e = IDX.find((x) => x.id === CUR); if (e) { e.pending = countR(R); e.exported = R.exported; e.changed = R.changed; e.mine = R.placettes.map((q) => q.plan).filter(Boolean); }
  const id = CUR, r = R;
  saving = saving.then(() => kset("releves:" + id, r)).then(() => kset("forets", IDX)).catch((er) => toast("Enregistrement impossible sur le téléphone : " + er.message));
}
function entryOf(p) {   // ce que l'accueil garde d'une forêt : de quoi la dessiner et la reconnaître au GPS
  const zs = Object.keys(p.tiles || {}).map(Number).sort((a, b) => a - b), zm = zs.length ? zs[zs.length - 1] : null;
  return { id: slug(p.property), property: p.property, period: Array.isArray(p.period) ? p.period.join("-") : String(p.period || ""), form: p.form || "", made: p.made || "", nunits: (p.units || []).length,
    carte: p.carte ? { w: p.carte.w, h: p.carte.h, origin: p.carte.origin, k: p.carte.k, units: p.carte.units } : null,
    mini: zm == null ? null : { z: zm, tiles: p.tiles[zm] }, pending: 0, exported: null, changed: null, plan: planOf(p) };
}
// version 17 : avancement du plan d'inventaire montré sur l'accueil (placettes prévues ; faites d'après le PC et le téléphone)
function planOf(p) { const pl = p && p.plots; return pl && Array.isArray(pl.points) && pl.points.length ? { ids: pl.points.map((q) => q.id), done: Array.isArray(pl.done) ? pl.done : [] } : null; }
function planCount(e) { if (!e.plan) return null; const d = new Set(e.plan.done.concat(e.mine || [])); return { done: e.plan.ids.filter((x) => d.has(x)).length, total: e.plan.ids.length }; }
const frDate = (d) => (d ? String(d).slice(0, 10).split("-").reverse().join("/") : "");
function toast(t, undo) {   // version 15 : « Annuler » pendant 7 s après une suppression
  const old = $(".toast"); if (old) old.remove();
  const el = h("div", { class: "toast", role: "status" }, t, undo ? h("button", { class: "undo", onclick: () => { el.remove(); undo(); } }, "Annuler") : null);
  document.body.append(el); setTimeout(() => el.remove(), undo ? 7000 : 3800);
}
// ---------- photos (version 15) : chaque image dans sa propre case du stockage (« photo:<forêt>:<id> ») ; les relevés
// ne gardent que la légende, la position et l'unité, et ne réécrivent plus toutes les images à chaque lettre tapée
let PH = {};
const phKey = (fid, id) => "photo:" + fid + ":" + id;
async function loadPhotos(fid, r) {
  PH = {}; let moved = false;
  for (const x of r.photos) {
    if (x.img) { await kset(phKey(fid, x.id), x.img); PH[x.id] = x.img; delete x.img; moved = true; }   // reprise des versions 14 et avant
    else PH[x.id] = (await kget(phKey(fid, x.id))) || "";
  }
  for (const j of r.journal || []) for (const id of j.photos || []) PH[id] = (await kget(phKey(fid, id))) || "";   // photos du carnet (lot G143)
  if (moved) await kset("releves:" + fid, r);
}
const DROP = new Map();   // effacement différé d'une photo : seul le dernier retrait compte (retirer, annuler, retirer, annuler)
function dropLater(fid, ids, gone) { for (const id of ids) { const t = (DROP.get(id) || 0) + 1; DROP.set(id, t);
  setTimeout(() => { if (DROP.get(id) === t && gone(id)) { DROP.delete(id); dropPhotos(fid, [id]); } }, 7500); } }
function dropPhotos(fid, ids) { for (const id of ids) { kdel(phKey(fid, id)); if (CUR === fid) delete PH[id]; } }
const photosOut = () => R.photos.map((x) => Object.assign({}, x, { img: PH[x.id] || "" }));   // envoi au PC : images remises

// ---------- GPS ----------
let fix = null, gpsErr = "", watch = null;
function gpsStart() {
  if (watch != null || !("geolocation" in navigator)) { if (!("geolocation" in navigator)) gpsErr = "pas de GPS dans ce navigateur"; return; }
  watch = navigator.geolocation.watchPosition((p) => {
    const [x, y] = L93.toL93(p.coords.latitude, p.coords.longitude);
    fix = { lat: +p.coords.latitude.toFixed(7), lon: +p.coords.longitude.toFixed(7), acc: Math.round(p.coords.accuracy), x: Math.round(x * 10) / 10, y: Math.round(y * 10) / 10, t: new Date(p.timestamp).toISOString() };
    gpsErr = ""; if (avgBuf) avgBuf.push(fix); traceAdd(fix); onFix();
  }, (e) => { gpsErr = e.code === 1 ? "GPS refusé : l'autoriser dans les réglages du téléphone" : "position introuvable pour l'instant"; onFix(); },
  { enableHighAccuracy: true, maximumAge: 5000, timeout: 30000 });
}
// moyenne de plusieurs positions pour le centre d'une placette (lot G44) : x, y moyens ; précision annoncée = médiane des
// précisions du téléphone ; dispersion = écart quadratique moyen au point moyen (aucune précision « améliorée » n'est inventée)
let avgBuf = null;
// trace du parcours (lot G44) : gardée sur le téléphone seulement (jamais dans le fichier de relevé), un point tous les
// 10 m au moins quand la précision annoncée est de 30 m ou mieux, 5000 points au plus par forêt
let TRACE = [], traceSave = 0;
function traceAdd(f) {
  if (!P || !CUR || !f || f.acc > 30) return;
  const l = TRACE[TRACE.length - 1];
  if (l && Math.hypot(l[0] - f.x, l[1] - f.y) < 10) return;
  TRACE.push([f.x, f.y]); if (TRACE.length > 5000) TRACE.splice(0, TRACE.length - 5000);
  if (Date.now() - traceSave > 15000) { traceSave = Date.now(); kset("trace:" + CUR, TRACE); }
}
function gpsStop() { if (watch != null) { navigator.geolocation.clearWatch(watch); watch = null; } }
// version 15 : GPS coupé sur les écrans qui n'en ont pas besoin (Relevés, Vers le PC) et quand l'appli est en arrière-plan
const NO_GPS = new Set(["releves", "envoi"]);
function gpsFor(v) { if (document.visibilityState === "hidden" || NO_GPS.has(v)) gpsStop(); else gpsStart(); }
document.addEventListener("visibilitychange", () => gpsFor(view));
function gpsAverage(sec, done) {
  if (avgBuf) return;
  avgBuf = []; const t0 = Date.now();
  const tick = setInterval(() => {
    const left = Math.max(0, sec - Math.round((Date.now() - t0) / 1000)), el = $("#avg");
    if (el) el.textContent = "Moyenne GPS en cours : " + avgBuf.length + " position(s), encore " + left + " s. Restez immobile au centre.";
    if (Date.now() - t0 < sec * 1000) return;
    clearInterval(tick); const pts = avgBuf; avgBuf = null;
    if (pts.length < 3) { toast("Trop peu de positions reçues (" + pts.length + ") : centre inchangé."); done(null); return; }
    const m = (k) => pts.reduce((a, q) => a + q[k], 0) / pts.length, x = m("x"), y = m("y");
    const accs = pts.map((q) => q.acc).sort((a, b) => a - b), med = accs[Math.floor(accs.length / 2)];
    const spread = Math.sqrt(pts.reduce((a, q) => a + (q.x - x) ** 2 + (q.y - y) ** 2, 0) / pts.length);
    done({ lat: +m("lat").toFixed(7), lon: +m("lon").toFixed(7), x: Math.round(x * 10) / 10, y: Math.round(y * 10) / 10, acc: med, t: pts[pts.length - 1].t,
      n: pts.length, avg_s: sec, spread: Math.round(spread * 10) / 10 });
  }, 1000);
}
const gpsText = (g) => g.n ? "moyenne de " + g.n + " positions GPS (± " + g.acc + " m annoncés, dispersion " + fr(g.spread, 1) + " m)" : "GPS ± " + g.acc + " m";
const freshFix = () => (fix && Date.now() - Date.parse(fix.t) < 120000 ? Object.assign({}, fix) : null);

// ---------- contours : unité sous un point (pair-impair sur tous les anneaux) ----------
let RINGS = null;
const RCACHE = new Map();
function ringsOf(carte) {
  if (!RCACHE.has(carte)) {
    const o = {};
    for (const [code, u] of Object.entries(carte.units)) o[code] = u.d.split("M").filter(Boolean).map((r) => r.replace(/Z/g, "").split("L").map((p) => p.split(",").map(Number)));
    RCACHE.set(carte, o);
  }
  return RCACHE.get(carte);
}
function rings() { return ringsOf(P.carte); }
function unitIn(carte, x, y) {   // unité d'une forêt sous un point Lambert-93
  if (!carte || !carte.origin) return "";
  return unitAt((x - carte.origin[0]) * carte.k, (carte.origin[1] - y) * carte.k, ringsOf(carte));
}
function unitAt(sx, sy, rs0) {
  for (const [code, rs] of Object.entries(rs0 || rings())) {
    let inside = false;
    for (const r of rs) for (let i = 0, j = r.length - 1; i < r.length; j = i++) {
      const [xi, yi] = r[i], [xj, yj] = r[j];
      if ((yi > sy) !== (yj > sy) && sx < ((xj - xi) * (sy - yi)) / (yj - yi) + xi) inside = !inside;
    }
    if (inside) return code;
  }
  return "";
}
const toScreen = (x, y) => [(x - P.carte.origin[0]) * P.carte.k, (P.carte.origin[1] - y) * P.carte.k];
function gpsUnit() { const f = freshFix(); if (!f || !P.carte.origin) return ""; const [sx, sy] = toScreen(f.x, f.y); return unitAt(sx, sy); }
const unitInfo = (c) => P.units.find((u) => u.code === c);
let lastUnit = "";
const curUnit = () => gpsUnit() || lastUnit || "";

// ---------- écrans ----------
let view = "accueil", arg = null;
function go(v, a) { leaveView(v, a); if (v !== view || (a == null ? null : a) !== arg) deadMode = false; view = v; arg = a == null ? null : a; render(); const m = $("main"); if (m) m.scrollTop = 0; awake(v === "placette" || v === "guide" || v === "martelage"); gpsFor(v); }
// écran gardé allumé pendant le comptage d'une placette (si le téléphone le permet)
let lock = null;
async function awake(on) {
  try {
    if (on && !lock && navigator.wakeLock) { lock = await navigator.wakeLock.request("screen"); lock.addEventListener("release", () => { lock = null; }); }
    else if (!on && lock) { await lock.release(); lock = null; }
  } catch (e) { lock = null; }
}
document.addEventListener("visibilitychange", () => { if (document.visibilityState === "visible" && (view === "placette" || view === "guide" || view === "martelage")) awake(true); });
function topBar(title, sub, back) {
  return h("header", { class: "gb" }, back ? h("button", { class: "bk", "aria-label": "Retour", onclick: back }, "‹")
    : h("span", { class: "lg" }, hi(IC.tree, 18)), h("div", {}, h("b", {}, title), sub ? h("small", {}, sub) : null),
    h("span", { class: "tag net" }, netText()));
}
// version 17 : le bandeau dit où en est le GPS (et si le réseau manque), mis à jour à chaque position
function netText() { const f = freshFix(); return (f ? "GPS ± " + f.acc + " m" : watch != null ? (gpsErr ? "GPS indisponible" : "GPS…") : "GPS en pause") + (navigator.onLine ? "" : " · hors ligne"); }
function tabs(cur) {
  const n = pending();
  return h("nav", { class: "tb", "aria-label": "Écrans" }, [["accueil", "home", "Accueil"], ["carte", "map", "Carte"], ["releves", "list", "Relevés"], ["envoi", "send", "Vers le PC"]].map(([v, i, t]) =>
    h("button", Object.assign({ onclick: () => (v === "accueil" || P ? go(v) : toast("Ouvrez d'abord une forêt.")) }, v === cur ? { "aria-current": "page" } : {}), hi(IC[i], 24), t, v === "envoi" && n ? h("em", {}, String(n)) : null)));
}
// bandeau comme l'appli du PC : logo (accueil) et nom de la forêt dans un cadre (changer de forêt)
function band(pill) {
  return h("header", { class: "band" }, h("button", { class: "lg2", "aria-label": "Accueil", onclick: () => go("accueil") }, hi(IC.tree, 20)),
    h("button", { class: "pill", onclick: () => go("accueil") }, pill), h("span", { class: "net" }, netText()));
}
const pending = () => countR(R);
function render() {
  const app = $("#app"), m0 = $("main"), keep = m0 ? m0.scrollTop : 0;   // version 14 : l'écran ne remonte plus en haut à chaque appui
  try { renderView(app); } finally { const m1 = $("main"); if (m1 && keep) m1.scrollTop = keep; }
}
function renderView(app) {
  if (!P || view === "accueil") { app.replaceChildren(...homeView()); return; }
  const V = { guide: guideView, carte: mapView, placette: plotView, flore: floraView, sol: soilView, photo: photoView, carnet: journalView, martelage: markView, releves: listView, envoi: sendView }[view] || mapView;
  app.replaceChildren(...V());
  if (view === "carte") drawMap();
  if (view === "guide") drawGuide();
  if (view === "placette") drawPlotMap();
}

// accueil : mes forêts (maquette 7b)
function homeView() {   // version 17 : accueil centré sur la forêt à continuer
  const ios = /iphone|ipad|ipod/i.test(navigator.userAgent), standalone = matchMedia("(display-mode: standalone)").matches || navigator.standalone;
  const file = h("input", { type: "file", hidden: true, onchange: (e) => { loadPaquet(e.target.files[0]); e.target.value = ""; } });
  const day = new Date().toLocaleDateString("fr-FR", { weekday: "long", day: "numeric", month: "long" });
  const install = standalone ? null : h("details", { class: "card" }, h("summary", { style: "font-weight:700;cursor:pointer" }, "Installer l'appli sur l'écran d'accueil",
      h("small", { class: "note", style: "display:block;font-weight:400" }, "indispensable pour travailler sans réseau en forêt")),
    h("ol", { class: "steps note", style: "margin-top:8px" }, ios ? [h("li", {}, "Safari : bouton Partager (carré avec une flèche)"), h("li", {}, "« Sur l'écran d'accueil », puis « Ajouter »"), h("li", {}, "Ouvrez ensuite l'appli depuis son icône")]
      : [h("li", {}, "Chrome : menu ⋮ en haut à droite"), h("li", {}, "« Installer l'application » ou « Ajouter à l'écran d'accueil »"), h("li", {}, "Ouvrez ensuite l'appli depuis son icône")]));
  if (!IDX.length) return [band("PSG Terrain"), h("main", {}, h("div", { class: "pane hm" },
    h("h1", { class: "hi" }, "Bonjour"), h("p", { class: "hs" }, "Ajoutez une forêt pour commencer."),
    h("div", { class: "card2" }, h("b", { style: "font-size:17px" }, "Ajouter une forêt"),
      h("ol", { class: "steps note" }, h("li", {}, "Sur le PC, écran Terrain de l'Appli PSG : « Préparer le téléphone »."),
        h("li", {}, "Copiez le fichier obtenu sur ce téléphone (OneDrive, courriel…)."), h("li", {}, "Appuyez ci-dessous et choisissez ce fichier.")),
      h("button", { class: "btn p", onclick: () => file.click() }, hi(IC.plus, 22), "Choisir le fichier de la forêt"), file,
      h("p", { class: "note" }, "Le fichier reste sur le téléphone : rien n'est envoyé sur Internet.")),
    install, h("p", { class: "note" }, "Appli version " + VERSION + "."))), tabs("accueil")];
  return [band("Mes forêts"), h("main", {}, h("div", { class: "pane hm" },
    h("div", {}, h("h1", { class: "hi" }, "Bonjour"), h("p", { class: "hs", style: "margin:2px 0 0" }, day.charAt(0).toUpperCase() + day.slice(1))),
    hereTile(),
    IDX.map(forestItem),
    h("button", { class: "btn", onclick: () => file.click() }, hi(IC.plus, 20), "Ajouter une autre forêt"), file,
    install,
    h("p", { class: "note", style: "text-align:center" }, "Appli version " + VERSION + " · aucune donnée ne quitte le téléphone sans votre geste."))), tabs("accueil")];
}
function hereWhere() {   // forêt et unité sous la position GPS
  const f = freshFix(); if (!f) return null;
  for (const e of IDX) { const u = unitIn(e.carte, f.x, f.y); if (u) return { e, u, f }; }
  return { e: null, u: "", f };
}
function hereTile() {
  const w = hereWhere(), open = w && w.e ? () => openForest(w.e.id) : () => toast(gpsErr || (w ? "Vous n'êtes dans aucune unité des forêts du téléphone." : "Position pas encore trouvée."));
  const title = w && w.e ? "Vous êtes dans " + w.u : !w ? (gpsErr ? "Position inconnue" : "Recherche de la position…") : "Hors des forêts du téléphone";
  const sub = w && w.e ? w.e.property + " · GPS ± " + w.f.acc + " m · appuyer pour ouvrir" : w ? "GPS ± " + w.f.acc + " m" : gpsErr || "restez à découvert quelques secondes";
  return h("button", { class: "here2" + (w && w.e ? " on" : ""), id: "here-tile", onclick: open }, h("span", { class: "ti" }, hi(IC.target, 24)),
    h("span", {}, h("b", {}, title), h("small", {}, sub)));
}
function miniMap(e) {   // petite carte : photo aérienne la moins détaillée + contours
  const C = e.carte, svg = svgEl("svg", { viewBox: [-10, -10, C.w + 20, C.h + 20].join(" "), preserveAspectRatio: "xMidYMid meet" });
  if (e.mini && C.origin) {
    const side = 256 * Math.pow(2, e.mini.z), [ox, oy] = C.origin, k = C.k;
    for (const [key, src] of Object.entries(e.mini.tiles)) { const [tx, ty] = key.split("_").map(Number);
      svg.append(svgEl("image", { href: src, x: (tx * side - ox) * k, y: (oy - (ty + 1) * side) * k, width: side * k + 0.6, height: side * k + 0.6, preserveAspectRatio: "none" })); }
  }
  for (const u of Object.values(C.units)) svg.append(svgEl("path", { d: u.d, fill: "none", stroke: "#fff", "stroke-width": Math.max(C.w, C.h) / 260, "fill-rule": "evenodd" }));
  const box = h("div", { class: "mini" }, svg); box.style.aspectRatio = (C.w + 20) + " / " + (C.h + 20);   // la forêt entière, sans bandes vides
  return box;
}
function forestItem(e) {   // version 17 : carte de forêt avec avancement et un seul bouton principal
  const up = h("input", { type: "file", hidden: true, onchange: (ev) => { loadPaquet(ev.target.files[0], e.id); ev.target.value = ""; } });
  const sent = e.pending && e.exported && e.changed <= e.exported;
  const st = e.pending ? (sent ? ["ok", e.pending + " relevé(s) envoyé(s) au PC"] : ["amb", e.pending + " relevé(s) à envoyer au PC"]) : ["ok", "aucun relevé en attente"];
  const pc = planCount(e);
  return h("div", { class: "card2 fcard" },
    e.carte ? h("button", { class: "mini-b", "aria-label": "Ouvrir " + e.property, onclick: () => openForest(e.id) }, miniMap(e)) : null,
    h("div", {}, h("b", { style: "font-size:19px;display:block" }, e.property),
      h("small", { class: "note" }, [e.period ? "PSG " + e.period : "", e.nunits + " unités", ((e.form.match(/_v(\d+)\.xlsx$/i) || [])[1] ? "fiche v" + e.form.match(/_v(\d+)\.xlsx$/i)[1] : ""), "fichier du " + frDate(e.made)].filter(Boolean).join(" · "))),
    h("div", { class: "stl" }, h("span", { class: "st " + st[0] }, st[1]),
      pc ? h("span", { class: "st " + (pc.done >= pc.total ? "ok" : "blu") }, "placettes prévues : " + pc.done + " / " + pc.total) : null),
    pc ? h("div", { class: "prog", "aria-hidden": "true" }, (() => { const i = h("i", {}); i.style.width = Math.round(100 * pc.done / Math.max(1, pc.total)) + "%"; return i; })()) : null,
    h("button", { class: "btn p", onclick: () => openForest(e.id) }, "Continuer dans cette forêt", hi(IC.send, 20)),
    h("div", { class: "fob" }, h("button", { class: "btn sm", onclick: () => up.click() }, "Mettre à jour le fichier"), up,
      h("button", { class: "lnk", onclick: () => removeForest(e) }, "Retirer du téléphone")));
}
async function openForest(id) {
  try {
    const p = await kget("paquet:" + id); if (!p) { toast("Forêt introuvable sur le téléphone."); return; }
    P = p; R = fixR((await kget("releves:" + id)) || blankR()); TRACE = (await kget("trace:" + id)) || []; CUR = id; RINGS = null; VB = null; firstFix = true; lastUnit = "";
    await loadPhotos(id, R);
    // lot G143 : une observation ou un martelage resté vide (appli fermée pendant la saisie) n'est pas gardé
    const n0 = R.journal.length + R.marks.length; R.journal = R.journal.filter((j) => !journalEmpty(j)); R.marks = R.marks.filter((m) => !markEmpty(m));
    if (R.journal.length + R.marks.length !== n0) await kset("releves:" + id, R);
    const ent = IDX.find((x) => x.id === id); if (ent) { ent.pending = countR(R); ent.plan = planOf(p); ent.mine = R.placettes.map((q) => q.plan).filter(Boolean); kset("forets", IDX); }
    flUnit = ""; flEdit = null; soilDraft = (await kget("solbrouillon:" + id)) || null; CFG.cur = id; kset("cfg", CFG); go("carte"); gpsStart();
  } catch (e) { toast("Ouverture impossible : " + e.message); }
}
async function removeForest(e) {
  if (e.pending && !(e.exported && e.changed <= e.exported)) { toast("Des relevés de " + e.property + " ne sont pas encore partis vers le PC : envoyez-les d'abord (Vers le PC)."); return; }
  if (!confirm("Retirer " + e.property + " du téléphone ?" + (e.pending ? " Ses " + e.pending + " relevé(s) déjà envoyé(s) au PC seront effacés du téléphone." : ""))) return;
  IDX = IDX.filter((x) => x.id !== e.id); await kset("forets", IDX); const rr = (await kget("releves:" + e.id)) || null; for (const x of (rr ? rr.photos : [])) await kdel(phKey(e.id, x.id));
  for (const j of (rr && rr.journal) || []) for (const pid of j.photos || []) await kdel(phKey(e.id, pid));
  await kdel("paquet:" + e.id); await kdel("releves:" + e.id); await kdel("trace:" + e.id); await kdel("solbrouillon:" + e.id);
  if (CUR === e.id) { CUR = ""; P = null; R = null; CFG.cur = ""; kset("cfg", CFG); }
  render(); toast(e.property + " retirée du téléphone.");
}
async function loadPaquet(f, expect) {
  if (!f) return;
  try {
    const p = JSON.parse(await f.text());
    if (!p || p.format !== PAQUET_FORMAT) throw new Error("ce fichier n'est pas un fichier « Préparer le téléphone » de l'Appli PSG");
    const id = slug(p.property), old = IDX.find((x) => x.id === id);
    if (expect && expect !== id && !confirm("Ce fichier est celui de « " + p.property + " », pas de la forêt choisie. L'ajouter quand même comme une autre forêt ?")) return;
    if (old && !expect && !confirm(p.property + " est déjà sur le téléphone. Remplacer son fichier par celui-ci (fiche " + (p.form || "?") + ") ? Ses relevés sont gardés.")) return;
    const e = entryOf(p);
    if (old) Object.assign(e, { pending: old.pending, exported: old.exported, changed: old.changed, mine: old.mine });
    await kset("paquet:" + id, p);
    IDX = IDX.filter((x) => x.id !== id).concat([e]).sort((a, b) => a.property.localeCompare(b.property, "fr"));
    await kset("forets", IDX); RCACHE.clear();
    if (navigator.storage && navigator.storage.persist) navigator.storage.persist();
    toast((old ? "Forêt mise à jour : " : "Forêt ajoutée : ") + p.property + " (" + (p.units || []).length + " unités).");
    await openForest(id);
  } catch (e) { toast("Fichier illisible : " + e.message); }
}

// carte
let VB = null, noFond = false;
function mapView() {
  const u = gpsUnit(), f = freshFix(), info = u ? unitInfo(u) : null;
  const line = gpsErr && !f ? ["Position inconnue", gpsErr] : !f ? ["Recherche de la position…", "GPS en cours, restez à découvert si possible"]
    : u ? ["Vous êtes dans " + u, (info ? info.stand + " · " + info.area_fr + " ha · " : "") + "GPS ± " + f.acc + " m"]
      : ["Hors des unités du PSG", "GPS ± " + f.acc + " m"];
  const nt = nearText(); if (nt) line[1] = nt + " · appuyer pour être guidé · " + line[1];
  const next = R.placettes.reduce((m, p) => Math.max(m, parseInt(p.n, 10) || 0), 0) + 1;
  return [band(P.property + " ▾"),
    h("div", { class: "map" + (noFond ? " nofond" : ""), id: "map" }, h("div", { class: "here", id: "here", onclick: () => { if (planPts().length) { gTarget = null; go("guide"); } } }, h("span", { class: "gdot" + (f ? "" : " off") }), h("div", {}, h("b", {}, line[0]), h("small", {}, line[1]))),
      h("div", { class: "zb" }, h("button", { class: "fz", "aria-label": noFond ? "Afficher la photo aérienne" : "Cacher la photo aérienne", "aria-pressed": String(!noFond),
          onclick: () => { noFond = !noFond; const m = $("#map"); if (m) m.classList.toggle("nofond", noFond); render(); } }, noFond ? "Photo" : "Plan"),
        h("button", { class: "fz", "aria-label": showTrace ? "Cacher mon parcours" : "Afficher mon parcours", "aria-pressed": String(showTrace),
          onclick: () => { showTrace = !showTrace; render(); } }, "Trace"),
        h("button", { "aria-label": "Zoomer", onclick: () => zoom(1 / 1.6) }, "+"), h("button", { "aria-label": "Dézoomer", onclick: () => zoom(1.6) }, "−"),
        h("button", { "aria-label": "Me centrer", onclick: centerMe }, hi(IC.target, 22)))),
    // lot G143 : six boutons sur deux rangées de trois (Carnet et Martelage ajoutés)
    h("div", { class: "acts" }, h("button", { class: "p", onclick: () => newPlot() }, hi(IC.plot, 22), h("span", {}, "Placette ", h("small", {}, "n° " + next))),
      h("button", { onclick: () => go("flore") }, hi(IC.leaf, 22), "Flore"), h("button", { onclick: () => go("sol") }, hi(IC.soil, 22), "Sol"),
      h("button", { onclick: () => go("photo") }, hi(IC.photo, 22), "Photo"),
      h("button", { onclick: () => newJournal() }, hi(IC.book, 22), "Carnet"), h("button", { onclick: () => newMark() }, hi(IC.hammer, 22), "Martelage")), tabs("carte")];
}
function svgEl(t, a) { const e = document.createElementNS(SVGNS, t); for (const [k, v] of Object.entries(a || {})) e.setAttribute(k, v); return e; }
function drawMap() {
  const box = $("#map"), C = P.carte;
  if (!VB) VB = [-10, -10, C.w + 20, C.h + 20];
  const svg = svgEl("svg", { preserveAspectRatio: "xMidYMid meet" });
  const gt = svgEl("g"), gu = svgEl("g"), gl = svgEl("g"), gp = svgEl("g");
  const here = gpsUnit();
  for (const [code, u] of Object.entries(C.units)) {
    gu.append(svgEl("path", { d: u.d, class: "u" + (code === here ? " in" : "") }));
    const t = svgEl("text", { x: u.x, y: u.y }); t.textContent = code; gl.append(t);
  }
  const gr = svgEl("g");
  svg.append(gt, gu, gl, gr, gp); box.prepend(svg);
  const apply = () => {
    svg.setAttribute("viewBox", VB.join(" "));
    const per = VB[2] / Math.max(1, box.clientWidth);
    gl.setAttribute("font-size", 12 * per); gl.setAttribute("stroke-width", 3 * per);
    if (!noFond) tilesFor(gt, per); else gt.replaceChildren();
    if (noFond) delete gt.dataset.z;
    recsFor(gr, per); dotFor(gp, per);
  };
  svg.redraw = apply; apply();
  // déplacement au doigt et pincement
  const pts = new Map(); let start = null;
  const toUnits = (dx) => dx * VB[2] / Math.max(1, box.clientWidth);
  svg.addEventListener("pointerdown", (e) => { svg.setPointerCapture(e.pointerId); pts.set(e.pointerId, [e.clientX, e.clientY]); start = { vb: VB.slice(), pts: new Map(pts) }; });
  svg.addEventListener("pointermove", (e) => {
    if (!pts.has(e.pointerId)) return;
    pts.set(e.pointerId, [e.clientX, e.clientY]);
    const a = [...pts.values()], b = [...start.pts.values()];
    if (a.length === 1 && b.length === 1) {
      VB = [start.vb[0] - toUnits(a[0][0] - b[0][0]) * start.vb[2] / VB[2], start.vb[1] - toUnits(a[0][1] - b[0][1]) * start.vb[2] / VB[2], start.vb[2], start.vb[3]];
    } else if (a.length >= 2 && b.length >= 2) {
      const d0 = Math.hypot(b[0][0] - b[1][0], b[0][1] - b[1][1]), d1 = Math.hypot(a[0][0] - a[1][0], a[0][1] - a[1][1]);
      const s = Math.min(8, Math.max(0.12, d0 / Math.max(1, d1))), cx = start.vb[0] + start.vb[2] / 2, cy = start.vb[1] + start.vb[3] / 2;
      VB = [cx - start.vb[2] * s / 2, cy - start.vb[3] * s / 2, start.vb[2] * s, start.vb[3] * s];
    }
    apply();
  });
  const end = (e) => {
    // appui bref sans déplacement sur une placette, un sondage, une photo ou une observation du carnet : l'ouvrir
    const b = start && start.pts.get(e.pointerId);
    if (e.type === "pointerup" && b && start.pts.size === 1 && Math.hypot(e.clientX - b[0], e.clientY - b[1]) < 8) {
      const hit = document.elementsFromPoint(e.clientX, e.clientY).find((el) => el.dataset && el.dataset.rec);
      if (hit) { pts.delete(e.pointerId); openRec(hit.dataset.rec); return; }
    }
    pts.delete(e.pointerId); start = { vb: VB.slice(), pts: new Map(pts) };
  };
  svg.addEventListener("pointerup", end); svg.addEventListener("pointercancel", end);
  svg.addEventListener("wheel", (e) => { e.preventDefault(); zoom(e.deltaY > 0 ? 1.25 : 0.8); }, { passive: false });
}
function zoom(f) {
  const C = P.carte, cx = VB[0] + VB[2] / 2, cy = VB[1] + VB[3] / 2, w = Math.min(Math.max(VB[2] * f, 40), (C.w + 20) * 3), hh = VB[3] * w / VB[2];
  VB = [cx - w / 2, cy - hh / 2, w, hh]; const s = $("#map svg"); if (s) s.redraw();
}
function centerMe() {
  const f = freshFix();
  if (!f) { toast(gpsErr || "Position pas encore trouvée."); return; }
  const [sx, sy] = toScreen(f.x, f.y), w = Math.min(VB[2], 260), hh = VB[3] * w / VB[2];
  VB = [sx - w / 2, sy - hh / 2, w, hh]; const s = $("#map svg"); if (s) s.redraw();
}
function tilesFor(g, per) {
  const T = P.tiles || {}, zs = Object.keys(T).map(Number).sort((a, b) => a - b);
  if (!zs.length || !P.carte.origin) return;
  const m = per / P.carte.k, want = Math.floor(Math.log2(Math.max(m, 1e-6)));
  const z = zs.reduce((best, x) => (Math.abs(x - want) < Math.abs(best - want) || (Math.abs(x - want) === Math.abs(best - want) && x < best) ? x : best), zs[0]);
  if (g.dataset.z === String(z)) return;
  g.dataset.z = String(z); g.replaceChildren();
  const side = 256 * Math.pow(2, z), [ox, oy] = P.carte.origin, k = P.carte.k;
  for (const [key, src] of Object.entries(T[z])) {
    const [tx, ty] = key.split("_").map(Number);
    g.append(svgEl("image", { href: src, x: (tx * side - ox) * k, y: (oy - (ty + 1) * side) * k, width: side * k + 0.6, height: side * k + 0.6, preserveAspectRatio: "none" }));
  }
}
// relevés du téléphone sur la carte : placettes (numéro), sondages (S), photos (point), observations du carnet (losange C)
function recsFor(g, per) {
  g.replaceChildren();
  if (!P.carte.origin) return;
  const done = planDone(), near = nearPlot();
  if (showTrace && TRACE.length > 1) g.append(svgEl("polyline", { points: TRACE.map(([x, y]) => toScreen(x, y).map((v) => v.toFixed(1)).join(",")).join(" "),
    fill: "none", stroke: "#2f7fe0", "stroke-width": 2 * per, "stroke-opacity": 0.7, "stroke-linejoin": "round", "stroke-dasharray": 4 * per + " " + 3 * per }));
  for (const q of planPts()) {   // placettes prévues par le plan d'inventaire du PC (cercle à la taille réelle)
    const [cx, cy] = toScreen(q.x, q.y), ok = done.has(q.id);
    g.append(svgEl("circle", { cx, cy, r: Math.max(qR(q) * P.carte.k, 9 * per), fill: ok ? "#1d5a3833" : "#ffd54a33",
      stroke: near && near.q.id === q.id ? "#ff5a36" : ok ? "#1d5a38" : "#e0a800", "stroke-width": 2.5 * per, "stroke-dasharray": ok ? "" : 6 * per + " " + 4 * per, "data-rec": "plan:" + q.id }));
    const t = svgEl("text", { x: cx, y: cy - Math.max(qR(q) * P.carte.k, 9 * per) - 3 * per, "font-size": 11 * per, "stroke-width": 3 * per }); t.textContent = q.id + (qR(q) < P.plots.radius_m ? " · R " + fr(qR(q), 1) + " m" : ""); g.append(t);
  }
  const at = (r) => r.gps && isFinite(r.gps.x) ? toScreen(r.gps.x, r.gps.y) : null;
  const busy = R.placettes.concat(R.soil).map(at).filter(Boolean);   // une observation prise au même endroit qu'une placette ou un sondage est décalée en haut à droite, pour rester visible et touchable
  for (const r of R.journal || []) { let c = at(r); if (!c) continue;   // observations du carnet qui ont une position (losange « C ») ; sans position : pas dessinées
    if (busy.some((b) => Math.hypot(b[0] - c[0], b[1] - c[1]) < 22 * per)) c = [c[0] + 17 * per, c[1] - 17 * per];
    const z = 12 * per; g.append(svgEl("polygon", { points: [[c[0], c[1] - z], [c[0] + z, c[1]], [c[0], c[1] + z], [c[0] - z, c[1]]].map((p) => p.join(",")).join(" "), fill: "#c2185b", stroke: "#fff", "stroke-width": 2 * per, "stroke-linejoin": "round", "data-rec": "journal:" + r.id }));
    const t = svgEl("text", { x: c[0], y: c[1] + 4 * per, "font-size": 11 * per, "stroke-width": 0, class: "mk" }); t.textContent = "C"; g.append(t); }
  for (const r of R.photos) { const c = at(r); if (c) g.append(svgEl("circle", { cx: c[0], cy: c[1], r: 6 * per, fill: "#7a4fd0", stroke: "#fff", "stroke-width": 2 * per, "data-rec": "photos:" + r.id })); }
  for (const r of R.soil) { const c = at(r); if (!c) continue;
    const z = 9 * per; g.append(svgEl("rect", { x: c[0] - z, y: c[1] - z, width: 2 * z, height: 2 * z, rx: 3 * per, fill: "#8a5a2b", stroke: "#fff", "stroke-width": 2 * per, "data-rec": "soil:" + r.id }));
    const t = svgEl("text", { x: c[0], y: c[1] + 4 * per, "font-size": 11 * per, "stroke-width": 0, class: "mk" }); t.textContent = "S"; g.append(t); }
  for (const r of R.placettes) { const c = at(r); if (!c) continue;
    g.append(svgEl("circle", { cx: c[0], cy: c[1], r: 12 * per, fill: "#1d5a38", stroke: "#fff", "stroke-width": 2.5 * per, "data-rec": "placettes:" + r.id }));
    const t = svgEl("text", { x: c[0], y: c[1] + 4.5 * per, "font-size": 12 * per, "stroke-width": 0, class: "mk" }); t.textContent = r.n; g.append(t); }
}
// plan d'inventaire (lot G36) : placettes prévues, la plus proche du GPS, distance et direction
function planDone() {   // placettes prévues faites : celles du téléphone et celles déjà importées sur le PC (lot G40)
  return new Set(R.placettes.map((r) => r.plan).filter(Boolean).concat((P && P.plots && Array.isArray(P.plots.done)) ? P.plots.done : []));
}
function qR(q) { return q && q.radius_m > 0 ? q.radius_m : P.plots.radius_m; }   // rayon de la placette prévue (réduit en bordure, lot G43)
function plotR(p) {   // rayon de la placette relevée : saisi, sinon celui de la placette prévue, sinon celui de la fiche
  const v = parseFloat(String(p.radius || "").replace(",", "."));
  if (isFinite(v) && v > 0) return v;
  const q = planPts().find((x) => x.id === p.plan); return q ? qR(q) : P.inv.radius;
}
function planPts() { return P && P.plots && Array.isArray(P.plots.points) ? P.plots.points : []; }
function nearPlot() {
  const f = freshFix(), pts = planPts(); if (!f || !pts.length) return null;
  const done = planDone();
  let best = null;
  for (const q of pts) { if (done.has(q.id)) continue; const d = Math.hypot(q.x - f.x, q.y - f.y); if (!best || d < best.d) best = { q, d }; }
  if (!best) return null;
  const az = (Math.atan2(best.q.x - f.x, best.q.y - f.y) * 180 / Math.PI + 360) % 360;   // depuis le nord du Lambert-93
  best.dir = ["nord", "nord-est", "est", "sud-est", "sud", "sud-ouest", "ouest", "nord-ouest"][Math.round(az / 45) % 8];
  best.az = Math.round(az);
  return best;
}
function nearText() {
  const n = nearPlot(); if (!n) return "";
  const red = qR(n.q) < P.plots.radius_m ? " (rayon réduit : " + fr(qR(n.q), 2) + " m)" : "";
  return n.d <= qR(n.q) ? "Vous êtes dans la placette prévue " + n.q.id + red : "Placette prévue " + n.q.id + red + " : " + Math.round(n.d) + " m vers le " + n.dir + " (" + n.az + "°)";
}
// guidage vers une placette prévue (lot G44) : flèche, distance, boussole du téléphone si elle existe
let showTrace = true;
let gTarget = null, heading = null, compassOn = false, gArrived = "";
function startCompass() {
  const on = (e) => {
    let hd = null;
    if (e.webkitCompassHeading != null && isFinite(e.webkitCompassHeading)) hd = e.webkitCompassHeading;   // iPhone
    else if (e.absolute && e.alpha != null) hd = (360 - e.alpha) % 360;   // Android : orientation absolue
    if (hd == null) return;
    heading = (hd + ((screen.orientation && screen.orientation.angle) || 0) + 360) % 360;
    if (view === "guide") drawGuide();
  };
  const listen = () => { if (compassOn) return; compassOn = true; window.addEventListener("deviceorientationabsolute", on, true); window.addEventListener("deviceorientation", on, true);
    setTimeout(() => { if (heading == null) toast("Pas de boussole lisible sur ce téléphone : la flèche reste orientée nord en haut."); }, 4000); };
  if (window.DeviceOrientationEvent && typeof DeviceOrientationEvent.requestPermission === "function")
    DeviceOrientationEvent.requestPermission().then((r) => (r === "granted" ? listen() : toast("Boussole refusée : la flèche reste orientée nord en haut."))).catch(() => toast("Boussole indisponible."));
  else listen();
}
function guideTarget() {
  const pts = planPts(), done = planDone(), f = freshFix();
  if (gTarget) { const q = pts.find((x) => x.id === gTarget); if (q) return q; }
  const near = nearPlot(); return near ? near.q : pts.find((q) => !done.has(q.id)) || null;
}
function guideView() {
  const q = guideTarget(), done = planDone(), f = freshFix();
  const todo = planPts().filter((x) => !done.has(x.id)).map((x) => ({ x, d: f ? Math.hypot(x.x - f.x, x.y - f.y) : null })).sort((a, b) => (a.d == null ? 0 : a.d) - (b.d == null ? 0 : b.d));
  return [topBar("Aller à une placette", q ? "Placette prévue " + q.id + " · unité " + q.unit : "aucune placette à faire", () => go("carte")),
    h("main", {}, h("div", { class: "pane" },
      h("div", { class: "card", style: "text-align:center" }, h("div", { id: "g-box" })),
      !compassOn ? h("button", { class: "btn", onclick: () => { startCompass(); render(); } }, "Activer la boussole du téléphone") : null,
      q ? h("button", { class: "btn p", onclick: () => newPlot(q.id) }, "Commencer la placette " + q.id) : null,
      h("p", { class: "note" }, "Direction calculée sur le quadrillage Lambert-93 et boussole du téléphone : quelques degrés d'écart sont normaux (nord magnétique, "
        + "téléphone près d'un objet métallique). Finissez à vue avec la distance ; sous les arbres, attendez que la précision GPS se stabilise."),
      h("p", { class: "note" }, h("b", {}, (planPts().length - todo.length) + " placette(s) prévue(s) faite(s) sur " + planPts().length)),
      todo.length ? h("h2", { style: "font-size:17px;margin:8px 0 0" }, "À faire (" + todo.length + "), de la plus proche à la plus loin") : null,
      h("div", { class: "chips" }, todo.map(({ x, d }) => h("button", { "aria-pressed": String(q && x.id === q.id), onclick: () => { gTarget = x.id; gArrived = ""; render(); } },
        x.id, d != null ? h("em", {}, Math.round(d) + " m") : null))))), tabs("carte")];
}
function drawGuide() {
  const box = $("#g-box"); if (!box) return;
  const q = guideTarget(), f = freshFix();
  if (!q) { box.replaceChildren(h("b", {}, "Toutes les placettes prévues sont faites.")); return; }
  if (!f) { box.replaceChildren(h("b", {}, "Recherche de la position…"), h("p", { class: "note" }, gpsErr || "GPS en cours")); return; }
  const d = Math.hypot(q.x - f.x, q.y - f.y), az = (Math.atan2(q.x - f.x, q.y - f.y) * 180 / Math.PI + 360) % 360, R0 = qR(q);
  const rot = heading != null ? az - heading : az, inside = d <= R0;
  if (inside && gArrived !== q.id) { gArrived = q.id; if (navigator.vibrate) navigator.vibrate([200, 100, 200]); }
  const svg = svgEl("svg", { viewBox: "-100 -100 200 200", width: "190", height: "190", role: "img", "aria-label": "Flèche vers la placette" });
  svg.append(svgEl("circle", { r: 92, fill: "none", stroke: "#cfd8cf", "stroke-width": 3 }));
  if (heading == null && !inside) { const n = svgEl("text", { x: 0, y: -74, "text-anchor": "middle", "font-size": 18, "font-weight": 700, fill: "#b55" }); n.textContent = "N"; svg.append(n); }
  if (!inside) { const a = svgEl("path", { d: "M0,-70 L28,20 L0,5 L-28,20 Z", fill: "#1d5a38", transform: "rotate(" + rot.toFixed(1) + ")" }); svg.append(a); }
  else svg.append(svgEl("circle", { r: 40, fill: "#3fbf6a" }));
  box.replaceChildren(...[svg,
    h("div", { style: "font-size:40px;font-weight:800;line-height:1.1" }, inside ? "Vous y êtes" : Math.round(d) + " m"),
    h("p", { class: "note", style: "margin:4px 0 0" }, (inside ? "Centre de " + q.id + " à " + Math.round(d) + " m (rayon " + fr(R0, 2) + " m)" : "vers le " + ["nord", "nord-est", "est", "sud-est", "sud", "sud-ouest", "ouest", "nord-ouest"][Math.round(az / 45) % 8]
      + " · cap " + Math.round(az) + "°") + " · GPS ± " + f.acc + " m" + (heading != null ? " · boussole active" : " · flèche nord en haut")),
    d < f.acc && !inside ? h("p", { class: "note", style: "color:#b55" }, "Vous êtes plus près que la précision du GPS : cherchez le point à vue.") : null].filter(Boolean));
}
function openRec(key) {
  const [arr, id] = key.split(":");
  if (arr === "plan") { gTarget = id; go("guide"); return; }
  const r = (R[arr] || []).find((x) => x.id === id);
  if (!r) return;
  if (arr === "placettes") go("placette", id);
  else if (arr === "soil") { soilDraft = Object.assign({}, r); go("sol"); }
  else if (arr === "photos") go("photo", id);
  else if (arr === "journal") { jBack = "carte"; go("carnet", id); }   // la flèche retour et « Terminer » ramènent à la carte
}
function dotFor(g, per) {
  g.replaceChildren();
  const f = freshFix(); if (!f || !P.carte.origin) return;
  const [sx, sy] = toScreen(f.x, f.y);
  g.append(svgEl("circle", { cx: sx, cy: sy, r: f.acc * P.carte.k, fill: "#2f7fe022", stroke: "#2f7fe0", "stroke-width": per }),
    svgEl("circle", { cx: sx, cy: sy, r: 8 * per, fill: "#2f7fe0", stroke: "#fff", "stroke-width": 3 * per }));
}
let firstFix = true;
function onFix() {
  document.querySelectorAll(".net").forEach((el) => { el.textContent = netText(); });
  if (view === "accueil" || !P) { const t = $("#here-tile"); if (t) t.replaceWith(hereTile()); return; }
  if (view === "guide") { drawGuide(); return; }
  if (view === "placette") { const s = $("#pmap svg"); if (s) s.redraw(); return; }
  if (view !== "carte") return;
  const u = gpsUnit(); if (u) lastUnit = u;
  if (firstFix && freshFix()) { firstFix = false; render(); centerMe(); return; }
  // sans tout redessiner (un geste en cours n'est pas interrompu) : encadré, unité surlignée, point GPS
  const f = freshFix(), info = u ? unitInfo(u) : null, hv = $("#here");
  if (hv) hv.replaceChildren(h("span", { class: "gdot" + (f ? "" : " off") }), h("div", {},
    h("b", {}, !f ? "Position inconnue" : u ? "Vous êtes dans " + u : "Hors des unités du PSG"),
    h("small", {}, !f ? (gpsErr || "GPS en cours") : (nearText() ? nearText() + " · " : "") + (info ? info.stand + " · " + info.area_fr + " ha · " : "") + "GPS ± " + f.acc + " m")));
  const codes = Object.keys(P.carte.units);
  document.querySelectorAll("#map path.u").forEach((el, i) => el.classList.toggle("in", codes[i] === u));
  const s = $("#map svg"); if (s) s.redraw();
}

// placette
function newPlot(planId) {
  const n = R.placettes.reduce((m, p) => Math.max(m, parseInt(p.n, 10) || 0), 0) + 1, u = curUnit(), info = unitInfo(u);
  const p = { id: uid(), n: String(n), date: today(), observer: CFG.observer, unit: u, stratum: info ? info.stand : "", slope: "", tendue: "",
    counts: {}, heights: [], obs: "", gps: freshFix(), created: new Date().toISOString() };
  const np = nearPlot(), fq = planId && planPts().find((q) => q.id === planId), tq = fq || (np && np.d <= qR(np.q) ? np.q : null);
  if (tq) { p.plan = tq.id; if (qR(tq) < P.plots.radius_m) p.radius = String(qR(tq));
    if (!p.unit && tq.unit) { p.unit = tq.unit; const i = unitInfo(tq.unit); p.stratum = i ? i.stand : p.stratum; } }   // GPS dans le cercle d'une placette prévue (rayon de la fiche)
  R.placettes.push(p); saveR(); go("placette", p.id);
}
let plotEss = "";
function plotView() {
  const p = R.placettes.find((x) => x.id === arg);
  if (!p) { go("releves"); return []; }
  if (!p.counts) p.counts = {};
  const I = P.inv, ess = [...new Set(livingSpecies(I.species).concat(stemSp(p)))];
  if (!plotEss || !ess.includes(plotEss)) plotEss = stemSp(p)[0] || ess[0];
  const tot = (e) => Object.values(p.counts[e] || {}).reduce((a, b) => a + b, 0), totD = (e) => Object.values((p.dead || {})[e] || {}).reduce((a, b) => a + b, 0);
  const up = () => { saveR(); render(); };
  const slope = parseFloat(String(p.slope).replace(",", "."));
  const RR = plotR(p), ruban = isFinite(slope) && slope >= 0 ? RR * (1 + slope / 100) : null;
  const field = (lab, key, extra) => h("label", { class: "f" }, h("span", {}, lab), h("input", Object.assign({ value: p[key] || "", oninput: (e) => { p[key] = e.target.value; saveR(); } }, extra || {})));
  const unitSel = h("select", { onchange: (e) => { p.unit = e.target.value; const i = unitInfo(p.unit); if (i && !p.stratum) p.stratum = i.stand; up(); } },
    h("option", { value: "" }, "—"), P.units.map((u) => h("option", Object.assign({ value: u.code }, u.code === p.unit ? { selected: true } : {}), u.code)));
  const max = Math.max(1, ...I.classes.map((c) => (stemAct(p)[plotEss] || {})[c] || 0));
  const planSel = planPts().length ? h("label", { class: "f" }, h("span", {}, "Placette prévue (plan d'inventaire)"),
    h("select", { onchange: (e) => { p.plan = e.target.value; const q = planPts().find((x) => x.id === p.plan);
      p.radius = q && qR(q) < P.plots.radius_m ? String(qR(q)) : ""; up(); } }, h("option", { value: "" }, "—"),
      planPts().map((q) => h("option", Object.assign({ value: q.id }, q.id === p.plan ? { selected: true } : {}), q.id + " · " + q.unit)))) : null;
  const add = (c, d) => { if (navigator.vibrate) navigator.vibrate(d > 0 ? 15 : [10, 40, 10]); stemAdd(p, plotEss, c, d); saveR();
    const row = document.querySelector('[data-c="' + c + '"]'); if (row) { row.querySelector("b").textContent = (stemAct(p)[plotEss] || {})[c] || 0; } refreshPlotHead(p); };
  const essIn = h("input", { class: "in", placeholder: "Autre essence (nom)", style: "flex:1", onkeydown: (e) => { if (e.key === "Enter") essOther(); } });
  const essOther = () => { const n = essIn.value.trim(); if (!n) { essIn.focus(); return; } plotEss = n; stemOpen(p, n); up(); };   // version 15 : champ au lieu d'une fenêtre
  return [topBar("Placette n° " + p.n, (p.unit || "unité à choisir") + (p.gps ? " · GPS ± " + p.gps.acc + " m" : " · sans position GPS"), () => { cleanPlot(p); go("carte"); }),
    h("main", {}, h("div", { class: "pane" },
      h("div", { class: "row3" }, field("N°", "n", { inputmode: "numeric", onchange: up }), h("label", { class: "f" }, h("span", {}, "Unité"), unitSel), field("Date", "date")),
      R.placettes.some((x) => x !== p && String(x.n).trim() === String(p.n).trim()) ? h("p", { class: "warn" }, "Le n° " + p.n + " est déjà pris par une autre placette de cette forêt : changez-le pour ne pas les confondre sur le PC.") : null,
      planSel,
      (() => { const q = planPts().find((x) => x.id === p.plan);   // lisière (lot G41)
        return q && q.in_unit != null && q.in_unit < 1 ? h("p", { class: "note" }, "Placette prévue " + q.id + " en lisière : d'après la carte, environ " + Math.round(100 * q.in_unit)
          + " % du cercle dans l'unité " + q.unit + " et " + Math.round(100 * q.in_forest) + " % dans la forêt. À vérifier sur place.") : null; })(),
      // version 14 : le comptage en haut de l'écran ; rayon, pente, position et carte en dessous
      h("div", { class: "chips", role: "group", "aria-label": "Essence comptée" }, ess.map((e) => h("button", { "aria-pressed": String(e === plotEss), onclick: () => { plotEss = e; up(); } }, e, tot(e) ? h("em", {}, String(tot(e))) : null, totD(e) ? h("em", { class: "mo" }, "sec " + totD(e)) : null)),
        h("div", { style: "display:flex;gap:6px;width:100%" }, essIn, h("button", { onclick: essOther }, "+ ajouter"))),
      h("p", { class: "note" + (deadMode ? " mo" : ""), id: "plot-head" }, plotHead(p)),
      vmSwitch(up),
      h("div", { class: "list" + (deadMode ? " mo" : "") }, I.classes.map((c) => { const n = (stemAct(p)[plotEss] || {})[c] || 0, bar = h("i", {}); bar.style.width = Math.round(100 * n / max) + "%";
        return h("div", { class: "cl", "data-c": c }, h("span", { class: "d" }, c), h("span", { class: "bar" }, bar),
          h("button", { "aria-label": "Retirer une tige " + (deadMode ? "sèche " : "") + plotEss + " classe " + c, onclick: () => add(c, -1) }, "−"), h("b", {}, String(n)),
          h("button", { class: "pl", "aria-label": "Ajouter une tige " + (deadMode ? "sèche " : "") + plotEss + " classe " + c, onclick: () => add(c, 1) }, "+")); })),
      RR < I.radius ? h("p", { class: "note" }, h("b", {}, "Rayon réduit à " + fr(RR, 2) + " m"), " pour que le cercle tienne dans l'unité (plan d'inventaire). Surface : "
        + fr(Math.PI * RR * RR, 0) + " m² au lieu de " + fr(Math.PI * I.radius * I.radius, 0) + " m² ; le calcul à l'hectare se fait avec ce rayon.") : null,
      // champs peu modifiés repliés (lot G44) : le comptage remonte à l'écran ; ouverts dès qu'une valeur y est saisie
      h("details", Object.assign({ class: "card", style: "padding:10px 12px" }, p.radius || p.fraction ? { open: true } : {}),
        h("summary", { style: "font-weight:700;cursor:pointer" }, "Rayon, surface conservée, observateur, strate",
          h("small", { style: "display:block;font-weight:400;color:#667" }, "rayon " + fr(RR, 2) + " m" + (p.fraction ? " · fraction " + p.fraction : "") + (p.observer ? " · " + p.observer : "") + (p.stratum ? " · " + p.stratum : ""))),
        field("Rayon de la placette (m)", "radius", { inputmode: "decimal", placeholder: fr(I.radius, 2) + " (fiche)", onchange: up }),
        field("Surface conservée (fraction, « Perte de surface » du classeur)", "fraction", { inputmode: "decimal", placeholder: "ex. 0,9 ; vide = toute la placette" }),
        h("div", { class: "row2" }, field("Observateur", "observer", { onchange: (e) => { CFG.observer = e.target.value; kset("cfg", CFG); } }), field("Strate (type)", "stratum"))),
      h("div", { class: "row2" }, field("Pente (%)", "slope", { inputmode: "decimal", onchange: up }), field("Longueur tendue (m)", "tendue", { inputmode: "decimal", placeholder: ruban ? fr(ruban, 2) : "" })),
      h("p", { class: "note" }, ruban ? "À tendre dans le sens de la pente : " + fr(RR, 2) + " × (1 + " + fr(slope / 100, 2) + ") = " + fr(ruban, 2) + " m ; en travers : " + fr(RR, 2) + " m (ta fiche « Classification », décision du 10/12/2026)."
        : "Placette de " + fr(RR, 2) + " m ; en pente, la longueur à tendre dans le sens de la pente s'affiche ici (ta fiche « Classification »)."),
      h("div", { class: "kv" }, h("span", {}, p.gps ? "Centre : " + gpsText(p.gps) : "Centre : sans position GPS"),
        h("button", { class: "btn sm", onclick: () => { const f = freshFix(); if (!f) { toast(gpsErr || "Position pas encore trouvée."); return; }
          if (p.gps && p.gps.acc < f.acc && !confirm("La position actuelle (± " + f.acc + " m) est moins précise que celle gardée (± " + p.gps.acc + " m). La remplacer quand même ?")) return;
          p.gps = f; const u = gpsUnit(); if (u && !p.unit) p.unit = u; saveR(); render(); toast("Centre de la placette pris ici (± " + f.acc + " m)."); } }, "Prendre la position ici")),
      h("div", { class: "kv" }, h("span", { id: "avg", class: "note", style: "margin:0" }, "Sous les arbres, la moyenne de plusieurs positions est plus stable qu'une seule."),
        h("button", { class: "btn sm", onclick: () => { if (!freshFix()) { toast(gpsErr || "Position pas encore trouvée."); return; }
          gpsAverage(30, (g) => { if (!g) return; p.gps = g; const u = unitIn(P.carte, g.x, g.y); if (u && !p.unit) p.unit = u; saveR(); render();
            toast("Centre pris : " + gpsText(g) + "."); }); } }, "Moyenne sur 30 s")),
      P.carte && P.carte.origin ? h("div", { class: "card pcard" },          // lot G69 : carte de la placette, limites et position
        h("div", { class: "map pmap" + (noFond ? " nofond" : ""), id: "pmap" },
          h("div", { class: "zb" }, h("button", { class: "fz", "aria-label": noFond ? "Afficher la photo aérienne" : "Cacher la photo aérienne",
              onclick: () => { noFond = !noFond; render(); } }, noFond ? "Photo" : "Plan"),
            h("button", { "aria-label": "Zoomer", onclick: () => pzoom(1 / 1.6) }, "+"), h("button", { "aria-label": "Dézoomer", onclick: () => pzoom(1.6) }, "−"),
            h("button", { "aria-label": "Recentrer sur la placette", onclick: () => { PVB = null; const s = $("#pmap svg"); if (s) s.redraw(); } }, hi(IC.target, 22)))),
        h("p", { class: "note", id: "pmap-txt", style: "margin:8px 2px 0" })) : null,
      h("div", { class: "card" }, h("h2", {}, "Hauteurs mesurées (facultatif)"),
        h("p", { class: "note" }, "Quelques arbres avec essence, classe et hauteur totale ; l'appli ne calcule aucune hauteur (la hauteur LiDAR reste la référence)."),
        h("div", { class: "list", style: "margin-top:8px" }, p.heights.map((r, i) => h("div", { class: "row3" },
          h("select", { class: "in", onchange: (e) => { r.species = e.target.value; saveR(); } }, ess.map((e) => h("option", Object.assign({ value: e }, e === r.species ? { selected: true } : {}), e))),
          h("select", { class: "in", onchange: (e) => { r.cls = e.target.value; saveR(); } }, I.classes.map((c) => h("option", Object.assign({ value: c }, c === r.cls ? { selected: true } : {}), "classe " + c))),
          h("div", { style: "display:flex;gap:4px" }, h("input", { class: "in", value: r.h || "", inputmode: "decimal", placeholder: "m", oninput: (e) => { r.h = e.target.value; saveR(); } }),
            h("button", { class: "btn sm d", "aria-label": "Retirer cette hauteur", onclick: () => { p.heights.splice(i, 1); up(); } }, "×"))))),
        h("button", { class: "btn sm", style: "margin-top:8px", onclick: () => { p.heights.push({ species: plotEss, cls: I.classes[3] || I.classes[0], h: "" }); up(); } }, "+ Ajouter une hauteur")),
      h("label", { class: "f" }, h("span", {}, "Observations"), h("textarea", { rows: "3", oninput: (e) => { p.obs = e.target.value; saveR(); } }, p.obs || "")),
      h("button", { class: "btn p", onclick: () => { if (!finishPlot(p)) return;
        const left = planPts().filter((q) => !planDone().has(q.id)).length;   // plan d'inventaire : guider vers la suivante (lot G44)
        if (planPts().length && left && R.placettes.includes(p)) { gTarget = null; gArrived = ""; go("guide"); } else go("carte"); } }, "Terminer la placette"))), tabs("releves")];
}
// carte de la placette (lot G69) : limites des unités, placettes prévues et faites, cercle à la taille réelle, position GPS
let PVB = null, PVB_ID = "";
function segDist(px, py, a, b) {
  const dx = b[0] - a[0], dy = b[1] - a[1], L = dx * dx + dy * dy, t = L ? Math.max(0, Math.min(1, ((px - a[0]) * dx + (py - a[1]) * dy) / L)) : 0;
  return Math.hypot(px - a[0] - t * dx, py - a[1] - t * dy);
}
function borderDist(sx, sy, code) {   // distance (m) d'un point écran à la limite de l'unité donnée
  const rs = rings()[code]; if (!rs) return null;
  let m = Infinity;
  for (const r of rs) for (let i = 0; i + 1 < r.length; i++) m = Math.min(m, segDist(sx, sy, r[i], r[i + 1]));
  return isFinite(m) ? m / P.carte.k : null;
}
function pzoom(f) { if (!PVB) return; const cx = PVB[0] + PVB[2] / 2, cy = PVB[1] + PVB[3] / 2, w = Math.min(Math.max(PVB[2] * f, 15 * P.carte.k), (P.carte.w + 20) * 2), hh = PVB[3] * w / PVB[2];
  PVB = [cx - w / 2, cy - hh / 2, w, hh]; const s = $("#pmap svg"); if (s) s.redraw(); }
function drawPlotMap() {
  const box = $("#pmap"), p = R.placettes.find((x) => x.id === arg); if (!box || !p) return;
  const C = P.carte, k = C.k, RR = plotR(p);
  const svg = svgEl("svg", { preserveAspectRatio: "xMidYMid meet" });
  const gt = svgEl("g"), gu = svgEl("g"), gl = svgEl("g"), gr = svgEl("g"), gc = svgEl("g"), gp = svgEl("g");
  for (const [code, u] of Object.entries(C.units)) {
    gu.append(svgEl("path", { d: u.d, class: "u" + (code === p.unit ? " in" : "") }));
    const t = svgEl("text", { x: u.x, y: u.y }); t.textContent = code; gl.append(t);
  }
  svg.append(gt, gu, gl, gr, gc, gp); box.prepend(svg);
  const centre = () => { const q = planPts().find((x) => x.id === p.plan), f = freshFix();
    return p.gps && isFinite(p.gps.x) ? toScreen(p.gps.x, p.gps.y) : q ? toScreen(q.x, q.y) : f ? toScreen(f.x, f.y) : [C.w / 2, C.h / 2]; };
  const apply = () => {
    if (!PVB || PVB_ID !== p.id) { const [cx, cy] = centre(), w = Math.max(8 * RR, 70) * k, hh = w * Math.max(1, box.clientHeight) / Math.max(1, box.clientWidth);
      PVB = [cx - w / 2, cy - hh / 2, w, hh]; PVB_ID = p.id; }
    svg.setAttribute("viewBox", PVB.join(" "));
    const per = PVB[2] / Math.max(1, box.clientWidth);
    gl.setAttribute("font-size", 12 * per); gl.setAttribute("stroke-width", 3 * per);
    if (!noFond) tilesFor(gt, per); else { gt.replaceChildren(); delete gt.dataset.z; }
    recsFor(gr, per);
    gc.replaceChildren();
    const f = freshFix(), lines = [];
    if (p.gps && isFinite(p.gps.x)) {      // cercle de cette placette, à la taille réelle
      const [cx, cy] = toScreen(p.gps.x, p.gps.y);
      gc.append(svgEl("circle", { cx, cy, r: RR * k, fill: "#ff5a3622", stroke: "#ff5a36", "stroke-width": 3 * per }),
        svgEl("circle", { cx, cy, r: 3.5 * per, fill: "#ff5a36" }));
      const u = unitAt(cx, cy) || p.unit, bd = u ? borderDist(cx, cy, u) : null;
      if (bd != null) lines.push("Limite de l'unité " + u + " à " + fr(bd, 1) + " m du centre" + (bd < RR ? " : le cercle de " + fr(RR, 2) + " m la dépasse." : " (cercle de " + fr(RR, 2) + " m)."));
      if (f) { const d = Math.hypot(f.x - p.gps.x, f.y - p.gps.y);
        lines.push("Vous êtes à " + fr(d, 1) + " m du centre" + (d <= RR ? ", dans le cercle" : ", hors du cercle") + " · GPS ± " + f.acc + " m."); }
    } else lines.push("Centre pas encore pris : « Prendre la position ici » ou « Moyenne sur 30 s » place le cercle sur la carte.");
    dotFor(gp, per);
    const t = $("#pmap-txt"); if (t) t.textContent = lines.join(" ");
  };
  svg.redraw = apply; apply();
  const pts = new Map(); let start = null;
  svg.addEventListener("pointerdown", (e) => { svg.setPointerCapture(e.pointerId); pts.set(e.pointerId, [e.clientX, e.clientY]); start = { vb: PVB.slice(), pts: new Map(pts) }; });
  svg.addEventListener("pointermove", (e) => {
    if (!pts.has(e.pointerId)) return;
    pts.set(e.pointerId, [e.clientX, e.clientY]);
    const a = [...pts.values()], b = [...start.pts.values()], u = start.vb[2] / Math.max(1, box.clientWidth);
    if (a.length === 1 && b.length === 1) PVB = [start.vb[0] - (a[0][0] - b[0][0]) * u, start.vb[1] - (a[0][1] - b[0][1]) * u, start.vb[2], start.vb[3]];
    else if (a.length >= 2 && b.length >= 2) {
      const d0 = Math.hypot(b[0][0] - b[1][0], b[0][1] - b[1][1]), d1 = Math.hypot(a[0][0] - a[1][0], a[0][1] - a[1][1]);
      const sc = Math.min(8, Math.max(0.12, d0 / Math.max(1, d1))), cx = start.vb[0] + start.vb[2] / 2, cy = start.vb[1] + start.vb[3] / 2;
      PVB = [cx - start.vb[2] * sc / 2, cy - start.vb[3] * sc / 2, start.vb[2] * sc, start.vb[3] * sc];
    }
    apply();
  });
  const end = (e) => { pts.delete(e.pointerId); start = { vb: PVB.slice(), pts: new Map(pts) }; };
  svg.addEventListener("pointerup", end); svg.addEventListener("pointercancel", end);
}
const deadHead = () => deadMode ? "Comptage des arbres SECS sur pied. " : "";   // lot G145 : dit en tête quand la saisie va dans les tiges sèches
function plotHead(p) {
  return deadHead() + stemSum(p.counts) + " tige(s) verte(s) · " + stemSum(p.dead) + " sèche(s) · " + stemSp(p).length + " essence(s) · classes de 5 cm (la classe 10 va de 7,5 à 12,5 cm, décision du 10/12/2026). Appuyez sur + à chaque tige"
    + (deadMode ? " sèche." : ".");
}
function refreshPlotHead(p, ess0, head) {   // lot G143 : sert aussi au martelage (essence en cours et texte passés en paramètres)
  const cur = ess0 || plotEss;
  const el = $("#plot-head"); if (el) el.textContent = head || plotHead(p);
  document.querySelectorAll(".chips button").forEach((b) => { const e = b.firstChild && b.firstChild.nodeType === 3 ? b.firstChild.textContent : "";
    if (!e || e === "+ autre") return; const t = Object.values((p.counts || {})[e] || {}).reduce((a, x) => a + x, 0), td = Object.values((p.dead || {})[e] || {}).reduce((a, x) => a + x, 0);
    let em = b.querySelector("em:not(.mo)"), ed = b.querySelector("em.mo");
    if (t) { if (!em) { em = h("em", {}); if (ed) b.insertBefore(em, ed); else b.append(em); } em.textContent = String(t); } else if (em) em.remove();
    if (td) { if (!ed) { ed = h("em", { class: "mo" }); b.append(ed); } ed.textContent = "sec " + td; } else if (ed) ed.remove(); });
  document.querySelectorAll(".cl").forEach((row) => { const c = row.dataset.c, m = stemAct(p)[cur] || {}, max = Math.max(1, ...Object.values(m));
    row.querySelector(".bar i").style.width = Math.round(100 * (m[c] || 0) / max) + "%"; });
}
function cleanPlot(p) {   // une placette ouverte puis laissée vide (retour sans « Terminer ») ne reste pas dans les relevés
  const empty = !p.kept && !stemSp(p).length && !p.heights.length && !p.obs && !p.slope && !p.tendue;
  if (empty) { R.placettes = R.placettes.filter((x) => x !== p); saveR(); }
  return empty;
}
function finishPlot(p) {   // version 14 : « Terminer » garde aussi une placette à zéro tige, qui est une vraie mesure
  if (!stemSp(p).length && !p.kept) {
    if (!confirm("Aucune tige comptée. Garder la placette n° " + p.n + " comme placette à zéro tige ?")) return false;
    p.kept = true; saveR();
  }
  toast("Placette n° " + p.n + " gardée sur le téléphone" + (stemSp(p).length ? "." : " (zéro tige)."));
  return true;
}

// flore
let flLayer = "", flUnit = "", flAb = "", flPick = null, flEdit = null, flAll = false;
function openFlora(r) {   // reprendre une espèce notée pour la corriger
  flEdit = r; flUnit = r.unit; flLayer = r.layer; flAb = r.abundance || ""; flPick = { n: r.species, l: r.ref || "", s: r.ref_src || "" }; go("flore");
}
function floraView() {
  const L = P.lists;
  if (!flUnit) flUnit = curUnit();
  if (!flLayer) flLayer = L.layer[2] || L.layer[0];
  const q = h("input", { class: "in", id: "fl-q", placeholder: "Nom de l'espèce (tel que reconnu)", autocomplete: "off", value: flPick ? flPick.n : "",
    oninput: (e) => { flPick = null; sugg(e.target.value); } });
  const box = h("div", { class: "sugg", id: "fl-s", hidden: true });
  function sugg(v) {
    const n = norm(v).trim(); box.replaceChildren();
    if (n.length < 2) { box.hidden = true; return; }
    const hits = P.species.filter((s) => norm(s.n).includes(n) || norm(s.l).includes(n)).slice(0, 8);
    box.hidden = !hits.length;
    hits.forEach((s) => box.append(h("button", { onclick: () => { flPick = s; q.value = s.n; box.hidden = true; } }, h("b", {}, s.n), h("small", {}, (s.l ? s.l + " · " : "") + s.s))));
  }
  const obs = h("input", { class: "in", placeholder: "Observation (facultatif)", value: flEdit ? flEdit.obs || "" : "" });
  const noted = R.flora.filter((r) => r.unit === flUnit);   // version 16 : toutes les dates, pas seulement aujourd'hui
  // espèces déjà écrites dans la fiche pour cette unité (fichier préparé par le PC) : un appui reprend le nom
  const inFiche = ((P.flora_units || {})[flUnit] || []).filter((x) => !noted.some((r) => norm(r.species) === norm(x.n)));
  const add = () => {
    const name = q.value.trim();
    if (!flUnit) { toast("Choisissez l'unité."); return; }
    if (!name) { toast("Écrivez le nom de l'espèce."); return; }
    const pick = flPick && flPick.n === name ? flPick : null;
    if (flEdit) {
      Object.assign(flEdit, { unit: flUnit, layer: flLayer, species: name, ref: pick ? pick.l : "", ref_src: pick ? pick.s : "", abundance: flAb, obs: obs.value.trim() });
      saveR(); flEdit = null; flPick = null; flAb = ""; toast(name + " corrigé(e)."); go("releves"); return;
    }
    R.flora.push({ id: uid(), unit: flUnit, date: today(), observer: CFG.observer, layer: flLayer, species: name, ref: pick ? pick.l : "", ref_src: pick ? pick.s : "",
      abundance: flAb, obs: obs.value.trim(), gps: freshFix() });
    saveR(); flPick = null; flAb = ""; render(); toast(name + " noté(e) dans " + flUnit + "."); const nq = $("#fl-q"); if (nq) nq.focus();
  };
  return [topBar((flEdit ? "Corriger · " : "Flore") + (flUnit ? (flEdit ? "" : " · ") + flUnit : ""), flEdit ? "noté le " + flEdit.date.split("-").reverse().join("/") : "relevé du " + today().split("-").reverse().join("/"),
      () => { const back = flEdit ? "releves" : "carte"; flEdit = null; flPick = null; flAb = ""; go(back); }),
    h("main", {}, h("div", { class: "pane" },
      h("label", { class: "f" }, h("span", {}, "Unité" + (gpsUnit() ? " (GPS : " + gpsUnit() + ")" : "")), h("select", { onchange: (e) => { flUnit = e.target.value; lastUnit = flUnit; render(); } },
        h("option", { value: "" }, "—"), P.units.map((u) => h("option", Object.assign({ value: u.code }, u.code === flUnit ? { selected: true } : {}), u.code + " · " + u.stand)))),
      h("div", { class: "seg", role: "group", "aria-label": "Strate" }, L.layer.map((l) => h("button", { "aria-pressed": String(l === flLayer), onclick: () => { flLayer = l; render(); } }, l))),
      q, box,
      h("div", { class: "chips", role: "group", "aria-label": "Abondance" }, L.abundance.map((a) => h("button", { "aria-pressed": String(a === flAb), onclick: () => { flAb = flAb === a ? "" : a; document.querySelectorAll('[aria-label="Abondance"] button').forEach((b) => b.setAttribute("aria-pressed", String(b.textContent === flAb))); } }, a))),
      obs, h("button", { class: "btn p", onclick: add }, flEdit ? "Enregistrer la correction" : "Noter l'espèce"),
      // version 17 : raccourcis sous le bouton (le nom, l'abondance et « Noter » restent à portée de pouce)
      !flEdit && inFiche.length ? h("div", { class: "card", style: "padding:10px 12px" }, h("small", { class: "note" }, "Déjà dans la fiche pour " + flUnit + " (" + inFiche.length + ") : un appui reprend le nom"),
        h("div", { class: "chips", style: "margin-top:6px" }, (flAll ? inFiche : inFiche.slice(0, 12)).map((x) => h("button", { onclick: () => { flPick = { n: x.n, l: x.l || "", s: "déjà noté dans la fiche" }; q.value = x.n; box.hidden = true; q.scrollIntoView({ block: "center" }); } }, x.n)),
          inFiche.length > 12 ? h("button", { onclick: () => { flAll = !flAll; render(); } }, flAll ? "moins" : "tout voir (" + inFiche.length + ")") : null)) : null,
      h("p", { class: "note ia" }, P.species_note || ""),
      h("p", { class: "note" }, "Nom écrit tel que reconnu ; l'appli ne détermine rien (module flore non terminé)."),
      noted.length ? h("h2", { style: "font-size:16px;margin:6px 0 0" }, "Déjà notées sur le téléphone dans " + flUnit + " (" + noted.length + ")") : null,
      h("div", { class: "list" }, noted.slice().reverse().map((r) => h("div", { class: "it" }, h("span", { onclick: () => openFlora(r) }, h("b", {}, r.species), h("small", {}, [r.layer, r.abundance, r.ref, r.date === today() ? "" : r.date.split("-").reverse().join("/")].filter(Boolean).join(" · "))),
        h("button", { class: "x", "aria-label": "Retirer " + r.species, onclick: () => { const i = R.flora.indexOf(r); R.flora.splice(i, 1); saveR(); render();
          toast(r.species + " retiré(e).", () => { R.flora.splice(Math.min(i, R.flora.length), 0, r); saveR(); render(); }); } }, "×")))))), tabs("releves")];
}

// sol
let soilDraft = null;
function soilView() {
  const cols = P.soil_cols.filter(([, k]) => !["unit", "date", "observer", "sounding"].includes(k));
  if (!soilDraft) { const u = curUnit(); soilDraft = { unit: u, sounding: String(R.soil.filter((s) => s.unit === u).length + 1) }; }
  const d = soilDraft, L = P.lists, NUM = new Set(["slope", "depth", "rust_cm", "grey_cm"]);
  const keep = () => { kset("solbrouillon:" + CUR, soilDraft); };   // version 15 : gardé à chaque saisie, repris si l'appli se ferme
  const fld = ([lab, k]) => L[k] ? h("div", { class: "f" }, h("span", { class: "fl" }, lab),   // version 17 : un appui au lieu d'une liste déroulante
      h("div", { class: "chips", role: "group", "aria-label": lab }, L[k].map((v) => h("button", { "aria-pressed": String(v === d[k]),
        onclick: (e) => { d[k] = d[k] === v ? "" : v; keep(); e.currentTarget.parentNode.querySelectorAll("button").forEach((b) => b.setAttribute("aria-pressed", String(b.textContent === d[k]))); } }, v))))
    : h("label", { class: "f" }, h("span", {}, lab), k === "obs" || k === "litter" ? h("textarea", { rows: "2", oninput: (e) => { d[k] = e.target.value; keep(); } }, d[k] || "")
      : h("input", { value: d[k] || "", inputmode: NUM.has(k) ? "decimal" : "text", oninput: (e) => { d[k] = e.target.value; keep(); } }));
  const save = () => {
    if (!d.unit) { toast("Choisissez l'unité."); return; }
    const i = d.id ? R.soil.findIndex((x) => x.id === d.id) : -1;
    if (i >= 0) R.soil[i] = Object.assign({}, d);
    else R.soil.push(Object.assign({ id: uid(), date: today(), observer: CFG.observer, gps: freshFix() }, d));
    saveR(); toast("Sondage " + d.sounding + " de " + d.unit + (i >= 0 ? " modifié." : " gardé sur le téléphone.")); soilDraft = null; kdel("solbrouillon:" + CUR); go(i >= 0 ? "releves" : "carte");
  };
  return [topBar(d.id ? "Modifier le sondage" : "Sondage à la tarière", (d.unit || "unité à choisir") + " · n° " + d.sounding, () => { const back = d.id ? "releves" : "carte";
    if (Object.keys(d).some((k) => !["unit", "sounding", "id", "date", "observer", "gps"].includes(k) && d[k]) && !confirm("Abandonner ce sondage non gardé ?")) return;
    soilDraft = null; kdel("solbrouillon:" + CUR); go(back); }),
    h("main", {}, h("div", { class: "pane" },
      h("div", { class: "row2" }, h("label", { class: "f" }, h("span", {}, "Unité"), h("select", { onchange: (e) => { d.unit = e.target.value; d.sounding = String(R.soil.filter((s) => s.unit === d.unit).length + 1); keep(); render(); } },
        h("option", { value: "" }, "—"), P.units.map((u) => h("option", Object.assign({ value: u.code }, u.code === d.unit ? { selected: true } : {}), u.code)))),
        h("label", { class: "f" }, h("span", {}, "N° du sondage"), h("input", { value: d.sounding, inputmode: "numeric", oninput: (e) => { d.sounding = e.target.value; keep(); } }))),
      cols.map(fld),
      h("p", { class: "note" }, "Observations telles que faites sur le terrain ; l'appli ne classe ni n'interprète le sol."),
      h("button", { class: "btn p", onclick: save }, d.id ? "Enregistrer les modifications" : "Garder le sondage"))), tabs("releves")];
}

// photo
function photoView() {
  const inp = h("input", { type: "file", accept: "image/*", capture: "environment", hidden: true, onchange: (e) => takePhoto(e.target.files[0]) });
  const one = arg ? R.photos.find((x) => x.id === arg) : null, recent = one ? [one] : R.photos.slice(-4).reverse();
  return [topBar("Photo", one ? (one.unit || "sans unité") + " · " + one.date.split("-").reverse().join("/") : curUnit() ? "unité " + curUnit() : "position en cours", () => go(one ? "releves" : "carte")),
    h("main", {}, h("div", { class: "pane" },
      one ? null : h("button", { class: "btn p", onclick: () => inp.click() }, hi(IC.photo, 22), "Prendre une photo"), inp,
      h("p", { class: "note" }, "La photo est réduite (1600 px) et gardée avec la position GPS et l'unité ; elle part vers le PC avec les relevés."),
      recent.map((r) => h("div", { class: "card ph" }, h("img", { src: PH[r.id] || "", alt: "Photo " + (r.unit || "") }),
        h("label", { class: "f", style: "margin-top:8px" }, h("span", {}, (r.unit || "sans unité") + (r.gps ? " · GPS ± " + r.gps.acc + " m" : "")),
          h("input", { value: r.note || "", placeholder: "Légende (facultatif)", oninput: (e) => { r.note = e.target.value; saveR(); } })))))), tabs("releves")];
}
function shrinkPhoto(f, done) {   // image réduite à 1600 px au plus, en JPEG (la même réduction pour les photos et pour le carnet)
  if (!f) return;
  const url = URL.createObjectURL(f), img = new Image();
  img.onload = () => {
    const s = Math.min(1, 1600 / Math.max(img.naturalWidth, img.naturalHeight)), c = document.createElement("canvas");
    c.width = Math.round(img.naturalWidth * s); c.height = Math.round(img.naturalHeight * s);
    c.getContext("2d").drawImage(img, 0, 0, c.width, c.height); URL.revokeObjectURL(url);
    done(c.toDataURL("image/jpeg", 0.82));
  };
  img.onerror = () => { URL.revokeObjectURL(url); toast("Photo illisible."); };
  img.src = url;
}
function takePhoto(f) {
  shrinkPhoto(f, (data) => {
    const id = uid(), fid = CUR;
    kset(phKey(fid, id), data).then(() => { PH[id] = data; R.photos.push({ id, unit: curUnit(), date: today(), taken: new Date().toISOString(), note: "", gps: freshFix() });
      saveR(); render(); toast("Photo gardée."); }).catch((e) => toast("Photo non gardée (stockage du téléphone) : " + e.message));
  });
}

// ---------- carnet de la forêt et martelage (lot G143) ----------
// Notes de gestion prises en forêt ; elles partent vers le PC avec les relevés (listes « journal » et « marks » du fichier).
// L'appli ne calcule rien dessus : texte, photos, et comptage brut par essence et classe de diamètre pour le martelage.
const JKINDS = [["visite", "Visite"], ["dégâts de gibier", "Gibier"], ["état sanitaire", "Sanitaire"], ["tempête ou chablis", "Tempête"], ["travaux observés", "Travaux"], ["autre", "Autre"]];
const JMAX = 20;   // photos au plus par observation (format du fichier de relevé)
const jLabel = (k) => (JKINDS.find((x) => x[0] === k) || ["", ""])[1];
const isDay = (s) => /^\d{4}-\d{2}-\d{2}$/.test(s || "");
const journalEmpty = (j) => !j.kind && !String(j.text || "").trim() && !(j.photos || []).length;
const markTotal = (m) => stemSum(m.counts) + stemSum(m.dead);   // lot G145 : tiges vertes et sèches
const markEmpty = (m) => !markTotal(m) && !String(m.note || "").trim();
let jBack = "carte", mkEss = "";
let draft0 = null;   // état « modifié » d'avant l'ouverture d'une saisie vide : rendu si elle est abandonnée vide
function leaveView(v, a) {   // en quittant l'écran : une observation ou un martelage resté vide n'est pas gardé
  if (!R || (view !== "carnet" && view !== "martelage") || (v === view && a === arg)) return;
  const arr = view === "carnet" ? "journal" : "marks", o = (R[arr] || []).find((x) => x.id === arg);
  if (o && (arr === "journal" ? journalEmpty(o) : markEmpty(o))) { R[arr] = R[arr].filter((x) => x !== o); saveR();
    if (draft0 && draft0.id === o.id) { R.changed = draft0.changed; const e = IDX.find((x) => x.id === CUR); if (e) e.changed = R.changed; } }   // rien n'a changé : « Effacer les relevés » reste possible
  if (o && draft0 && draft0.id === o.id) draft0 = null;
}
function unitField(o) {
  return h("label", { class: "f" }, h("span", {}, "Unité"), h("select", { onchange: (e) => { o.unit = e.target.value; saveR(); render(); } },
    h("option", { value: "" }, "—"), P.units.map((u) => h("option", Object.assign({ value: u.code }, u.code === o.unit ? { selected: true } : {}), u.code))));
}
function dayField(o) {   // la date est obligatoire : une date effacée est refusée, l'ancienne est remise
  return h("label", { class: "f" }, h("span", {}, "Date"), h("input", { type: "date", value: isDay(o.date) ? o.date : "", onchange: (e) => {
    if (!isDay(e.target.value)) { e.target.value = isDay(o.date) ? o.date : ""; toast("La date est nécessaire (jour, mois, année)."); return; }
    o.date = e.target.value; saveR(); render(); } }));
}
function newJournal() {
  const j = { id: uid(), date: today(), unit: curUnit(), kind: "", text: "", gps: freshFix(), created: new Date().toISOString(), photos: [] };
  draft0 = { id: j.id, changed: R.changed }; R.journal.push(j); saveR(); jBack = "carte"; go("carnet", j.id);
}
function addJournalPhoto(j, f) {
  if (!f) return;
  if (j.photos.length >= JMAX) { toast("Limite atteinte : " + JMAX + " photos au plus par observation."); return; }
  shrinkPhoto(f, (data) => {
    const id = uid(), fid = CUR, r0 = R;
    kset(phKey(fid, id), data).then(() => {
      if (R !== r0 || !R.journal.includes(j) || j.photos.length >= JMAX) { kdel(phKey(fid, id)); return; }   // observation quittée ou supprimée entre-temps
      PH[id] = data; j.photos.push(id); saveR(); render(); toast("Photo ajoutée à l'observation.");
    }).catch((e) => toast("Photo non gardée (stockage du téléphone) : " + e.message));
  });
}
function dropJournalPhoto(j, pid) {   // retirée tout de suite, « Annuler » pendant 7 s, puis effacée du stockage
  const i = j.photos.indexOf(pid); if (i < 0) return;
  const fid = CUR, r0 = R;
  j.photos.splice(i, 1); saveR(); render();
  toast("Photo retirée de l'observation.", () => { if (R !== r0 || j.photos.includes(pid)) return;
    if (!R.journal.includes(j)) R.journal.push(j);
    j.photos.splice(Math.min(i, j.photos.length), 0, pid); saveR(); render(); });
  dropLater(fid, [pid], () => !j.photos.includes(pid));
}
function journalView() {
  const j = R.journal.find((x) => x.id === arg);
  if (!j) { view = "releves"; arg = null; return listView(); }
  if (!Array.isArray(j.photos)) j.photos = [];
  const inp = h("input", { type: "file", accept: "image/*", hidden: true, onchange: (e) => { addJournalPhoto(j, e.target.files[0]); e.target.value = ""; } });
  const full = j.photos.length >= JMAX;
  return [topBar("Carnet de la forêt", (j.unit || "sans unité") + " · " + (frDate(j.date) || "date manquante") + (j.gps ? " · GPS ± " + j.gps.acc + " m" : " · sans position GPS"), () => go(jBack)),
    h("main", {}, h("div", { class: "pane" },
      h("div", { class: "f" }, h("span", { class: "fl" }, "Type d'observation"),
        h("div", { class: "chips big", role: "group", "aria-label": "Type d'observation" }, JKINDS.map(([k, t]) =>
          h("button", { "aria-pressed": String(j.kind === k), onclick: () => { j.kind = j.kind === k ? "" : k; saveR(); render(); } }, t)))),
      h("div", { class: "row2" }, unitField(j), dayField(j)),
      h("label", { class: "f" }, h("span", {}, "Ce que vous avez vu"), h("textarea", { rows: "6", maxlength: "4000", placeholder: "Texte libre", oninput: (e) => { j.text = e.target.value; saveR(); } }, j.text || "")),
      j.photos.length ? h("div", { class: "phg" }, j.photos.map((pid, i) => h("div", {},
        PH[pid] ? h("img", { src: PH[pid], alt: "Photo " + (i + 1) + " de l'observation" }) : h("p", { class: "warn" }, "Photo " + (i + 1) + " introuvable sur le téléphone."),
        h("button", { class: "rm", "aria-label": "Retirer la photo " + (i + 1), onclick: () => dropJournalPhoto(j, pid) }, "×")))) : null,
      h("button", { class: "btn", disabled: full, onclick: () => inp.click() }, hi(IC.photo, 22), "Ajouter une photo"), inp,
      h("p", { class: "note" }, full ? "Limite atteinte : " + JMAX + " photos au plus par observation. Retirez-en une pour en ajouter une autre."
        : j.photos.length + " photo(s) sur " + JMAX + " au plus. Chaque photo est réduite (1600 px) et part vers le PC avec l'observation."),
      h("div", { class: "kv" }, h("span", {}, j.gps ? "Position : " + gpsText(j.gps) : "Position : absente (pas de position GPS à la création)"),
        h("button", { class: "btn sm", onclick: () => { const f = freshFix(); if (!f) { toast(gpsErr || "Position pas encore trouvée."); return; }
          if (j.gps && !confirm("Remplacer la position gardée par la position actuelle (± " + f.acc + " m) ?")) return;
          j.gps = f; const u = gpsUnit(); if (u && !j.unit) j.unit = u; saveR(); render(); toast("Position de l'observation prise ici (± " + f.acc + " m)."); } }, "Prendre la position ici")),
      h("button", { class: "btn p", onclick: () => { toast(journalEmpty(j) ? "Observation vide : rien n'est gardé." : "Observation gardée sur le téléphone."); go(jBack); } }, "Terminer"),
      h("p", { class: "note" }, "Une observation sans type, sans texte et sans photo n'est pas gardée.")))
    , tabs("releves")];
}
// martelage : même comptage que la placette, par essence et classe de diamètre ; seules les classes entières de 5 en 5 cm,
// de 5 à 150 cm, sont acceptées par le fichier de relevé
const markClass = (c) => { const d = Number(c); return String(c).trim() !== "" && Number.isInteger(d) && d % 5 === 0 && d >= 5 && d <= 150; };
const markClasses = () => ((P.inv && P.inv.classes) || []).filter(markClass);
const markSp = (m) => stemSp(m).filter((e) => Object.keys((m.counts || {})[e] || {}).length || Object.keys((m.dead || {})[e] || {}).length);   // essences avec au moins une tige
function markHead(m) {
  return deadHead() + "Martelage : " + stemSum(m.counts) + " tige(s) verte(s) · " + stemSum(m.dead) + " sèche(s) · " + markSp(m).length + " essence(s) · classes de diamètre en cm. Appuyez sur + à chaque tige"
    + (deadMode ? " sèche." : ".");
}
function newMark() {
  const m = { id: uid(), date: today(), unit: curUnit(), who: CFG.observer || "", note: "", counts: {}, created: new Date().toISOString() };
  draft0 = { id: m.id, changed: R.changed }; R.marks.push(m); saveR(); jBack = "carte"; mkEss = ""; go("martelage", m.id);
}
function markView() {
  const m = R.marks.find((x) => x.id === arg);
  if (!m) { view = "releves"; arg = null; return listView(); }
  if (!m.counts) m.counts = {};
  const I = P.inv || {}, all = I.classes || [], cls = markClasses(), out = all.filter((c) => !markClass(c));
  const ess = [...new Set(livingSpecies(I.species).concat(stemSp(m)))];
  if (!mkEss || !ess.includes(mkEss)) mkEss = stemSp(m)[0] || ess[0] || "";
  const tot = (e) => Object.values(m.counts[e] || {}).reduce((a, b) => a + b, 0), totD = (e) => Object.values((m.dead || {})[e] || {}).reduce((a, b) => a + b, 0);
  const up = () => { saveR(); render(); };
  const max = Math.max(1, ...cls.map((c) => (stemAct(m)[mkEss] || {})[c] || 0));
  const add = (c, d) => { if (navigator.vibrate) navigator.vibrate(d > 0 ? 15 : [10, 40, 10]); stemAdd(m, mkEss, c, d); saveR();
    const row = document.querySelector('[data-c="' + c + '"]'); if (row) { row.querySelector("b").textContent = (stemAct(m)[mkEss] || {})[c] || 0; } refreshPlotHead(m, mkEss, markHead(m)); };
  const essIn = h("input", { class: "in", placeholder: "Autre essence (nom)", maxlength: "60", style: "flex:1", onkeydown: (e) => { if (e.key === "Enter") essOther(); } });
  const essOther = () => { const n = essIn.value.trim(); if (!n) { essIn.focus(); return; } mkEss = n; stemOpen(m, n); up(); };
  return [topBar("Martelage", (m.unit || "unité à choisir") + " · " + (frDate(m.date) || "date manquante"), () => go(jBack)),
    h("main", {}, h("div", { class: "pane" },
      h("div", { class: "row2" }, unitField(m), dayField(m)),
      h("label", { class: "f" }, h("span", {}, "Marteleur"), h("input", { value: m.who || "", maxlength: "120", placeholder: "Nom de la personne qui martèle", oninput: (e) => { m.who = e.target.value; saveR(); } })),
      h("label", { class: "f" }, h("span", {}, "Note"), h("textarea", { rows: "2", maxlength: "2000", oninput: (e) => { m.note = e.target.value; saveR(); } }, m.note || "")),
      !cls.length ? h("p", { class: "warn" }, "Le fichier de cette forêt ne donne aucune classe de diamètre utilisable pour le martelage (classes entières de 5 en 5 cm, de 5 à 150 cm) : "
        + "le comptage n'est pas possible ici. Seule la note peut être gardée.") : [
        h("div", { class: "chips", role: "group", "aria-label": "Essence martelée" }, ess.map((e) => h("button", { "aria-pressed": String(e === mkEss), onclick: () => { mkEss = e; up(); } }, e, tot(e) ? h("em", {}, String(tot(e))) : null, totD(e) ? h("em", { class: "mo" }, "sec " + totD(e)) : null)),
          h("div", { style: "display:flex;gap:6px;width:100%" }, essIn, h("button", { onclick: essOther }, "+ ajouter"))),
        h("p", { class: "note" + (deadMode ? " mo" : ""), id: "plot-head" }, markHead(m)),
        vmSwitch(up),
        !mkEss ? h("p", { class: "warn" }, "Aucune essence dans le fichier de cette forêt : indiquez-en une dans « Autre essence ».")
          : h("div", { class: "list" + (deadMode ? " mo" : "") }, cls.map((c) => { const n = (stemAct(m)[mkEss] || {})[c] || 0, bar = h("i", {}); bar.style.width = Math.round(100 * n / max) + "%";
            return h("div", { class: "cl", "data-c": c }, h("span", { class: "d" }, c), h("span", { class: "bar" }, bar),
              h("button", { "aria-label": "Retirer une tige " + (deadMode ? "sèche " : "") + mkEss + " classe " + c, onclick: () => add(c, -1) }, "−"), h("b", {}, String(n)),
              h("button", { class: "pl", "aria-label": "Ajouter une tige " + (deadMode ? "sèche " : "") + mkEss + " classe " + c, onclick: () => add(c, 1) }, "+")); })),
        out.length ? h("p", { class: "note" }, "Classes du fichier non proposées ici (seules les classes entières de 5 en 5 cm, de 5 à 150 cm, le sont) : " + out.join(", ") + ".") : null],
      h("button", { class: "btn p", onclick: () => { toast(markEmpty(m) ? "Martelage vide : rien n'est gardé." : "Martelage gardé sur le téléphone."); go(jBack); } }, "Terminer le martelage"),
      h("p", { class: "note" }, "Un martelage sans aucune tige et sans note n'est pas gardé.")))
    , tabs("releves")];
}
// envoi au PC : le carnet avec ses images, le martelage en lignes (essence, classe, nombre)
const journalOut = () => R.journal.map((j) => ({ id: j.id, date: j.date, unit: j.unit || "", kind: j.kind || "", text: j.text || "", gps: j.gps || null, created: j.created,
  imgs: (j.photos || []).map((p) => PH[p] || "").filter((s) => s.startsWith("data:image/jpeg;base64,")).slice(0, JMAX) }));
function markRows(m) {
  const rows = [];
  for (const [sp, x] of Object.entries(m.counts || {})) for (const [c, n] of Object.entries(x || {})) if (markClass(c) && Number.isInteger(n) && n > 0) rows.push({ sp, d: Number(c), n });
  for (const [sp, x] of Object.entries(m.dead || {})) for (const [c, n] of Object.entries(x || {})) if (markClass(c) && Number.isInteger(n) && n > 0) rows.push({ sp, d: Number(c), n, dead: true });   // lot G145 : tiges sèches, clé « dead » absente des lignes vertes
  return rows;
}
const marksOut = () => R.marks.map((m) => ({ id: m.id, date: m.date, unit: m.unit || "", who: m.who || "", note: m.note || "", created: m.created, rows: markRows(m) }));
const journalLost = () => R.journal.reduce((a, j) => a + (j.photos || []).filter((p) => !PH[p]).length, 0);   // photos du carnet absentes du stockage

// relevés
function listView() {
  const sec = (t, items) => items.length ? [h("h2", { style: "font-size:17px;margin:8px 0 0" }, t + " (" + items.length + ")"), h("div", { class: "list" }, items)] : [];
  const del = (arr, r, what) => () => { const i = R[arr].indexOf(r); if (i < 0) return;   // version 15 : supprimé tout de suite, « Annuler » pendant 7 s
    R[arr].splice(i, 1); saveR(); render();
    toast(what.charAt(0).toUpperCase() + what.slice(1) + " supprimé(e).", () => { R[arr].splice(Math.min(i, R[arr].length), 0, r); saveR(); render(); });
    if (arr === "photos") setTimeout(() => { if (!R.photos.includes(r)) { kdel(phKey(CUR, r.id)); delete PH[r.id]; } }, 7500);
    if (arr === "journal") { const fid = CUR, r0 = R; dropLater(fid, (r.photos || []).slice(), () => !r0.journal.includes(r)); } };   // lot G143 : photos de l'observation effacées après le délai d'annulation
  const pl = R.placettes.map((p) => { const n = stemSum(p.counts) + stemSum(p.dead);
    return h("div", { class: "it" }, h("span", { class: "k" }, "P"), h("span", { onclick: () => go("placette", p.id) }, h("b", {}, "Placette n° " + p.n + " · " + (p.unit || "sans unité")), h("small", {}, (n ? stemText(p) + " · " + stemSp(p).join(", ") : p.kept ? "zéro tige" : "aucune tige") + (p.plan ? " · prévue " + p.plan : "") + " · " + frDate(p.date))),
      h("button", { class: "x", "aria-label": "Supprimer la placette " + p.n, onclick: del("placettes", p, "la placette n° " + p.n) }, "×")); });
  const fl = R.flora.slice().reverse().map((r) => h("div", { class: "it" }, h("span", { class: "k" }, "F"), h("span", { onclick: () => openFlora(r) }, h("b", {}, r.species), h("small", {}, [r.unit, r.layer, r.abundance, frDate(r.date)].filter(Boolean).join(" · "))),
    h("button", { class: "x", "aria-label": "Supprimer " + r.species, onclick: del("flora", r, r.species) }, "×")));
  const so = R.soil.map((r) => h("div", { class: "it" }, h("span", { class: "k" }, "S"), h("span", { onclick: () => { soilDraft = Object.assign({}, r); go("sol"); } }, h("b", {}, "Sondage " + r.sounding + " · " + r.unit), h("small", {}, [r.depth ? r.depth + " cm" : "", r.stop, frDate(r.date)].filter(Boolean).join(" · "))),
    h("button", { class: "x", "aria-label": "Supprimer le sondage " + r.sounding, onclick: del("soil", r, "le sondage " + r.sounding) }, "×")));
  const ph = R.photos.map((r) => h("div", { class: "it" }, h("span", { class: "k" }, "📷"), h("span", { onclick: () => go("photo", r.id) }, h("b", {}, r.unit || "sans unité"), h("small", {}, (r.note || "sans légende") + " · " + frDate(r.date))),
    h("button", { class: "x", "aria-label": "Supprimer la photo", onclick: del("photos", r, "cette photo") }, "×")));
  const jo = R.journal.slice().reverse().map((j) => h("div", { class: "it" }, h("span", { class: "k" }, "C"), h("span", { onclick: () => { jBack = "releves"; go("carnet", j.id); } }, h("b", {}, (jLabel(j.kind) || "Observation") + " · " + (j.unit || "sans unité")),
      h("small", {}, [String(j.text || "").trim().replace(/\s+/g, " ").slice(0, 60), (j.photos || []).length ? j.photos.length + " photo(s)" : "", frDate(j.date) || "date manquante"].filter(Boolean).join(" · "))),
    h("button", { class: "x", "aria-label": "Supprimer cette observation", onclick: del("journal", j, "cette observation") }, "×")));
  const mk = R.marks.slice().reverse().map((m) => { const n = markTotal(m), sp = markSp(m);
    return h("div", { class: "it" }, h("span", { class: "k" }, "M"), h("span", { onclick: () => { jBack = "releves"; mkEss = ""; go("martelage", m.id); } }, h("b", {}, "Martelage · " + (m.unit || "sans unité")),
        h("small", {}, [n ? stemText(m) + " · " + sp.join(", ") : "aucune tige", m.who, frDate(m.date) || "date manquante"].filter(Boolean).join(" · "))),
      h("button", { class: "x", "aria-label": "Supprimer ce martelage", onclick: del("marks", m, "ce martelage") }, "×")); });
  return [band(P.property + " ▾"), h("main", {}, h("div", { class: "pane" }, h("h1", { class: "hi" }, "Relevés"), h("p", { class: "hs" }, pending() + " relevé(s) de " + P.property + " sur le téléphone"),
    planPts().length ? h("p", { class: "note" }, h("b", {}, "Plan d'inventaire : " + planPts().filter((q) => planDone().has(q.id)).length + " placette(s) prévue(s) faite(s) sur " + planPts().length),
      planPts().some((q) => !planDone().has(q.id)) ? h("button", { class: "btn sm", style: "margin-left:6px", onclick: () => { gTarget = null; go("guide"); } }, "Guider vers la plus proche") : " ; toutes faites") : null,
    pending() ? h("p", { class: "note" }, "Un appui sur une ligne l'ouvre pour la corriger ; × la supprime.") : h("p", { class: "note" }, "Aucun relevé pour l'instant : utilisez les boutons de la carte."),
    sec("Placettes", pl), sec("Flore", fl), sec("Sondages", so), sec("Photos", ph), sec("Carnet", jo), sec("Martelages", mk))), tabs("releves")];
}

// vers le PC
function sendView() {
  const obs = h("input", { class: "in", value: CFG.observer, placeholder: "Votre nom (repris dans les relevés)", oninput: (e) => { CFG.observer = e.target.value; kset("cfg", CFG); } });
  const file = h("input", { type: "file", hidden: true, onchange: (e) => { loadPaquet(e.target.files[0], CUR); e.target.value = ""; } });
  return [band(P.property + " ▾"), h("main", {}, h("div", { class: "pane" }, h("h1", { class: "hi" }, "Vers le PC"), h("p", { class: "hs" }, "Relevés de " + P.property + " seulement · à faire en rentrant"),
    h("div", { class: "card" }, h("h2", {}, "Relevés sur le téléphone"),
      [["Placettes", R.placettes.length], ["Espèces de flore", R.flora.length], ["Sondages à la tarière", R.soil.length], ["Photos (avec position)", R.photos.length],
        ["Observations du carnet", R.journal.length], ["Martelages", R.marks.length]].map(([t, n]) => h("div", { class: "kv" }, h("span", {}, t), h("b", {}, String(n)))),
      // version 16 : poids du fichier à envoyer (les photos en font l'essentiel)
      (() => { const jph = R.journal.reduce((a, j) => a + (j.photos || []).length, 0);   // lot G143 : photos du carnet comptées dans le poids
        const mo = (JSON.stringify({ placettes: R.placettes, flora: R.flora, soil: R.soil, photos: R.photos, journal: R.journal, marks: R.marks }).length + R.photos.reduce((a, x) => a + (PH[x.id] || "").length, 0)
          + R.journal.reduce((a, j) => a + (j.photos || []).reduce((b, p) => b + (PH[p] || "").length, 0), 0)) / 1048576;
        return h("p", { class: "note", style: "margin-top:8px" }, "Fichier à envoyer : environ " + (mo < 0.1 ? "0,1" : fr(mo, 1)) + " Mo" + (R.photos.length || jph ? ", photos comprises" + (jph ? " (dont " + jph + " du carnet)." : ".") : ".")); })(),
      journalLost() ? h("p", { class: "warn", style: "margin-top:8px" }, journalLost() + " photo(s) du carnet introuvable(s) sur le téléphone : elles ne partiront pas vers le PC.") : null),
    h("button", { class: "btn p", disabled: !pending(), onclick: exportReleve }, hi(IC.send, 22), "Envoyer au PC (OneDrive)"),
    h("ol", { class: "steps note" }, h("li", {}, "Appuyez sur « Envoyer au PC »."), h("li", {}, "Dans le menu : « Enregistrer dans Fichiers », puis OneDrive, dossier « Relevés PSG »."),
      h("li", {}, "« Enregistrer » : le PC le reprend tout seul dès qu'il est connecté.")),
    h("p", { class: "note" }, "Renvoyez autant de fois que vous voulez : le PC garde la copie la plus récente, sans doublon."),
    h("details", Object.assign({ class: "card" }, pairOpen ? { open: true } : {}), h("summary", { class: "note" }, "Autre moyen : le Wi-Fi de la maison (si le PC l'accepte)"),
    pairOpen ? pairForm() : null,   // lot G72 : replié, OneDrive d'abord
    h("button", { class: "btn", disabled: !pending(), onclick: sendWifi }, "Envoyer au PC par le Wi-Fi (même réseau que le PC)"),
    h("p", { class: "note" }, pcLink().code ? "Relié au PC (" + (pcLink().urls[0] || "?") + "). À la maison, sur le même Wi-Fi que le PC, avec l'appli du PC ouverte sur cette forêt : "
      + "le relevé arrive directement, sans fichier. La page du PC s'affiche un instant puis revient ici. Vous pouvez renvoyer autant de fois que vous voulez : le PC ne garde qu'une copie à jour."
      : "Pas encore relié : le bouton demande l'adresse et le code affichés sur le PC (écran Terrain)."),
    h("button", { class: "btn sm", onclick: () => pairPC() }, pcLink().code ? "Changer l'adresse ou le code du PC" : "Relier au PC"),
    h("button", { class: "btn sm", style: "margin-top:8px", onclick: () => wifiPaquet(P.property) }, "Mettre à jour cette forêt depuis le PC (Wi-Fi)")),
    h("p", { class: "note" }, "Cette appli n'envoie rien sur Internet d'elle-même : c'est vous qui enregistrez le fichier dans votre OneDrive."),
    R.exported ? h("div", { class: "okb" }, "Dernier fichier enregistré le " + new Date(R.exported).toLocaleString("fr-FR") + (R.changed > R.exported ? " ; des relevés ont été ajoutés depuis." : ".")) : null,
    R.exported && pending() && !(R.changed > R.exported) ? h("button", { class: "btn d", onclick: clearReleves }, "Effacer les relevés du téléphone (après import sur le PC)")
      : R.exported && pending() ? h("p", { class: "note" }, "Effacement impossible pour l'instant : des relevés ont changé depuis le dernier envoi. Renvoyez-les d'abord au PC.") : null,
    h("div", { class: "card" }, h("h2", {}, "Réglages"), h("label", { class: "f" }, h("span", {}, "Observateur"), obs),
      h("p", { class: "note", style: "margin-top:10px" }, "Forêt : " + P.property + " · fichier préparé le " + (P.made || "").slice(0, 10).split("-").reverse().join("/") + " depuis " + P.form + " · appli version " + VERSION),
      h("button", { class: "btn sm", style: "margin-top:8px", onclick: () => file.click() }, "Mettre à jour cette forêt (nouveau fichier du PC)"), file,
      h("p", { class: "note", style: "margin-top:10px" }, "Trace de mon parcours : " + TRACE.length + " point(s), gardée sur ce téléphone seulement (elle ne part pas vers le PC)."),
      TRACE.length ? h("button", { class: "btn sm", onclick: async () => { if (!confirm("Effacer la trace du parcours de " + P.property + " ?")) return; TRACE = []; await kdel("trace:" + CUR); render(); } }, "Effacer la trace") : null))), tabs("envoi")];
}
// ---------- échanges avec le PC par le Wi-Fi (lot G45) ----------
// La page du téléphone (https) ne peut pas appeler le PC (http, réseau local), mais elle peut y aller : chaque échange est
// un formulaire envoyé au PC, qui renvoie aussitôt vers l'appli. Il faut le même Wi-Fi et l'appli du PC ouverte.
const pcLink = () => { const r = (P && P.relais) || {}, c = CFG.pc || {};
  return { urls: (c.url ? [c.url].concat(r.urls || []) : r.urls || []).filter(isLan), code: c.code || r.code || "" }; };
function postToPC(path, fields) {
  const L = pcLink(), f = h("form", { method: "POST", action: L.urls[0].replace(/\/+$/, "") + path, enctype: "application/x-www-form-urlencoded", style: "display:none" });
  for (const [k, v] of Object.entries(Object.assign({ code: L.code, retour: location.href.split("#")[0] }, fields))) f.append(h("input", { type: "hidden", name: k, value: v }));
  document.body.append(f); f.submit();
}
// envoi du relevé : la page de l'appli s'en va un instant vers le PC (formulaire envoyé directement, sans fenêtre à part,
// ce qui marche aussi dans l'appli installée sur l'écran d'accueil de l'iPhone), puis le PC renvoie ici avec le résultat
function sendWifi() {
  const L = pcLink(); if (!L.urls.length || !L.code) { pairPC(sendWifi); return; }
  R.syncId = R.syncId || today() + "-" + uid(); saveR();
  const data = { format: RELEVE_FORMAT, id: R.syncId, property: P.property, paquet_made: P.made, form: P.form, exported: new Date().toISOString(),
    placettes: placettesOut(R.placettes), flora: R.flora, soil: R.soil, photos: photosOut(), journal: journalOut(), marks: marksOut() };
  toast("Envoi au PC (" + L.urls[0] + ")…");
  postToPC("/recevoir", { foret: CUR, releve: JSON.stringify(data) });
}
async function backFromPC() {   // retour de la page du PC : #recu=<forêt>&n=… ou #refus=<motif>
  const q = new URLSearchParams(location.hash.slice(1));
  if (!q.has("recu") && !q.has("refus")) return;
  history.replaceState(null, "", location.href.split("#")[0]);
  if (q.has("refus")) { toast("Le PC a refusé le relevé : " + q.get("refus")); return; }
  const id = q.get("recu"), e = IDX.find((x) => x.id === id);
  if (e) { const r = fixR((await kget("releves:" + id)) || blankR()); r.exported = new Date().toISOString(); await kset("releves:" + id, r);
    Object.assign(e, { exported: r.exported, changed: r.changed, pending: countR(r) }); await kset("forets", IDX); RCACHE.clear(); }
  toast(q.get("deja") === "1" ? "Le PC avait déjà tout : rien de nouveau." : "Reçu par le PC : " + (q.get("p") || 0) + " placette(s), " + (q.get("fl") || 0) + " espèce(s), "
    + (q.get("so") || 0) + " sondage(s), " + (q.get("ph") || 0) + " photo(s)" + (q.get("jo") > 0 ? ", " + q.get("jo") + " observation(s) du carnet" : "") + (q.get("mk") > 0 ? ", " + q.get("mk") + " martelage(s)" : "") + (q.get("s") > 0 ? " (" + q.get("s") + " déjà sur le PC)" : "") + ".");
}
function wifiPaquet(property) {
  const L = pcLink(); if (!L.urls.length || !L.code) { pairPC(() => wifiPaquet(property)); return; }
  if (!("serviceWorker" in navigator) || !navigator.serviceWorker.controller) { toast("Appli pas encore prête hors connexion : rouvrez-la une fois avec du réseau, puis recommencez."); return; }
  toast("Reprise de la forêt sur le PC (" + L.urls[0] + ")…");
  postToPC("/envoyer-foret", { attendu: property || "" });
}
async function paquetFromPC() {   // paquet reçu du PC par le service worker (#paquet-recu=<forêt attendue>)
  const q = new URLSearchParams(location.hash.slice(1));
  if (!q.has("paquet-recu")) return;
  history.replaceState(null, "", location.href.split("#")[0]);
  const c = await caches.open("psg-recu"), r = await c.match("paquet");
  if (!r) { toast("Forêt du PC introuvable sur le téléphone : recommencez."); return; }
  const txt = await r.text(); await c.delete("paquet");
  const want = q.get("paquet-recu");
  await loadPaquet(new File([txt], "paquet.json", { type: "application/json" }), want ? slug(want) : undefined);
}
// liaison au PC (version 15) : un petit formulaire dans « Vers le PC » au lieu de deux fenêtres de saisie
let pairOpen = false, pairThen = null;
function pairPC(then) {
  pairThen = then || null; pairOpen = true;
  if (view !== "envoi") go("envoi"); else render();
  toast("Indiquez l'adresse et le code affichés sur le PC (écran Terrain, « Réception par le Wi-Fi »).");
}
function pairForm() {
  const L = pcLink();
  const url = h("input", { class: "in", inputmode: "url", autocomplete: "off", value: (CFG.pc && CFG.pc.url) || L.urls[0] || LAN_HTTP + "192.168.1.", "aria-label": "Adresse du PC" });
  const code = h("input", { class: "in", autocomplete: "off", value: (CFG.pc && CFG.pc.code) || L.code || "", placeholder: "Code d'appairage", "aria-label": "Code d'appairage" });
  const ok = () => {
    const u = url.value.trim(), c = code.value.trim();
    if (!u || !c) { toast("Adresse et code du PC sont nécessaires."); return; }
    const full = u.startsWith(LAN_HTTP) ? u : LAN_HTTP + u.replace(/^https?:\/\//, "");
    if (!isLan(full)) { toast("Adresse refusée : seule une adresse du réseau local de la maison est acceptée (192.168.x.x, 10.x.x.x ou 172.16 à 31.x.x)."); return; }
    CFG.pc = { url: full, code: c }; kset("cfg", CFG); pairOpen = false;
    const t = pairThen; pairThen = null; render(); toast("Relié au PC (" + full + ").");
    if (t) t();
  };
  return h("div", { class: "card", style: "display:flex;flex-direction:column;gap:8px" }, h("b", {}, "Relier au PC"),
    h("label", { class: "f" }, h("span", {}, "Adresse du PC"), url), h("label", { class: "f" }, h("span", {}, "Code d'appairage"), code),
    h("div", { class: "row2" }, h("button", { class: "btn sm", onclick: () => { pairOpen = false; pairThen = null; render(); } }, "Annuler"), h("button", { class: "btn p sm", onclick: ok }, "Relier")));
}
async function exportReleve() {
  R.syncId = R.syncId || today() + "-" + uid();     // lot G70 : même identifiant que l'envoi Wi-Fi ; le PC garde la copie la plus récente
  const id = R.syncId, stamp = new Date().toISOString().slice(0, 16).replace(/[-:]/g, "").replace("T", "-");
  const data = { format: RELEVE_FORMAT, id, property: P.property, paquet_made: P.made, form: P.form, exported: new Date().toISOString(),
    placettes: placettesOut(R.placettes), flora: R.flora, soil: R.soil, photos: photosOut(), journal: journalOut(), marks: marksOut() };
  const slug = norm(P.property).replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || "foret";
  const name = "releve-" + slug + "-" + stamp + ".json", blob = new Blob([JSON.stringify(data)], { type: "application/json" });
  const file = typeof File !== "undefined" ? new File([blob], name, { type: "application/json" }) : null;
  try {
    if (file && navigator.canShare && navigator.canShare({ files: [file] })) await navigator.share({ files: [file], title: name });
    else { const a = h("a", { href: URL.createObjectURL(blob), download: name }); document.body.append(a); a.click(); setTimeout(() => { URL.revokeObjectURL(a.href); a.remove(); }, 4000); }
    R.exported = new Date().toISOString(); const e = IDX.find((x) => x.id === CUR); if (e) { e.exported = R.exported; e.changed = R.changed; e.pending = countR(R); }
    await kset("releves:" + CUR, R); await kset("forets", IDX); render(); toast("Fichier enregistré : " + name);
  } catch (e) { if (e && e.name !== "AbortError") toast("Enregistrement impossible : " + e.message); }
}
async function clearReleves() {
  if (!R.exported || (R.changed && R.changed > R.exported)) { toast("Des relevés ont été ajoutés ou modifiés depuis le dernier envoi au PC : envoyez-les d'abord (bouton « Envoyer au PC »)."); return; }
  if (!confirm("Effacer du téléphone tous les relevés (" + pending() + ") ? Faites-le seulement après les avoir importés sur le PC.")) return;
  for (const x of R.photos) await kdel(phKey(CUR, x.id));
  for (const j of R.journal) for (const pid of j.photos || []) await kdel(phKey(CUR, pid));   // lot G143 : photos du carnet
  R = blankR(); PH = {}; await kset("releves:" + CUR, R);   // nouvel identifiant d'envoi au prochain relevé
  const e = IDX.find((x) => x.id === CUR); if (e) Object.assign(e, { pending: 0, exported: null, changed: null });   // version 14 : ligne autrefois avalée par le commentaire
  await kset("forets", IDX); render(); toast("Relevés effacés du téléphone.");
}

// ---------- démarrage ----------
(async function start() {
  if ("serviceWorker" in navigator && location.protocol !== "file:") {
    const had = !!navigator.serviceWorker.controller;
    navigator.serviceWorker.register("sw.js").catch(() => {});
    // nouvelle version de l'appli installée en arrière-plan : rechargée tout de suite si rien n'est en cours de saisie
    navigator.serviceWorker.addEventListener("controllerchange", () => {
      if (!had) return;
      if (view === "carte" || view === "releves" || view === "accueil" || !P) location.reload();
      else toast("Nouvelle version de l'appli installée : elle s'appliquera à la prochaine ouverture.");
    });
  }
  try {
    CFG = Object.assign(CFG, (await kget("cfg")) || {});
    IDX = (await kget("forets")) || [];
    const old = await kget("paquet");          // version 1 ou 2 : une seule forêt, reprise telle quelle avec ses relevés
    if (old && old.format === PAQUET_FORMAT) {
      const id = slug(old.property), r = fixR((await kget("releves")) || blankR()), e = entryOf(old);
      Object.assign(e, { pending: countR(r), exported: r.exported, changed: r.changed });
      await kset("paquet:" + id, old); await kset("releves:" + id, r);
      IDX = IDX.filter((x) => x.id !== id).concat([e]); await kset("forets", IDX);
      await kdel("paquet"); await kdel("releves"); CFG.cur = id; await kset("cfg", CFG);
    }
  } catch (e) { toast("Stockage du téléphone indisponible : " + e.message); }
  window.addEventListener("online", render); window.addEventListener("offline", render);
  try { await backFromPC(); await paquetFromPC(); } catch (e) { toast("Retour du PC illisible : " + e.message); }
  render(); gpsStart();
})();
