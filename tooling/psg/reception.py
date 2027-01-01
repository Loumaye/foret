"""Échanges téléphone ↔ PC par le Wi-Fi de la maison (lot G45, demande de Loumaye du 12/12/2026 : « que les données
soient données direct à l'ordi, sans charger des fichiers »).

Pourquoi pas un simple appel : l'appli terrain est servie en https (GitHub Pages, indispensable au GPS et au travail
hors connexion) ; un navigateur interdit à une page https d'appeler une adresse http du réseau local. Il la laisse en
revanche y *aller* (navigation), et c'est ce qui est fait, sans fenêtre à part (cela marche donc aussi dans l'appli
installée sur l'écran d'accueil de l'iPhone) :
- relevé (téléphone → PC) : l'appli envoie un formulaire à `http://<PC>:8766/recevoir` ; le PC garde le relevé et
  renvoie le téléphone vers l'appli avec le résultat dans l'adresse (`#recu=<forêt>&p=…`) ;
- forêt (téléphone ← PC) : l'appli envoie un formulaire à `http://<PC>:8766/envoyer-foret` ; le PC répond par une page
  qui renvoie aussitôt le dernier paquet préparé vers l'appli (`<appli>/recevoir-paquet`), où le service worker du
  téléphone le reçoit sans réseau Internet et le range ; l'appli l'ouvre ensuite comme un fichier « Ajouter une forêt ».

Ce qui est ouvert sur le réseau local, et seulement cela : `POST /recevoir` et `POST /envoyer-foret`, avec le code
d'appairage (gardé dans `data/telephone.json`, hors git, et repris dans le paquet du téléphone). Rien d'autre de l'appli
du PC n'est joignable depuis un autre appareil. `--sans-telephone` coupe la réception.
"""
from __future__ import annotations

import datetime as dt
import json
import os
import re
import secrets
import shutil
import socket
import threading
import urllib.parse
from html import escape
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = 8766
MAX_RELEVE = 80_000_000
CODE_FILE = "telephone.json"
PAQUET = "telephone-paquet.json"     # dernier paquet préparé, dans le dossier de la forêt (à côté de la fiche)
KINDS = ("placettes", "flora", "soil", "photos", "journal", "marks")   # lot G143 : carnet et martelages du téléphone
RELEVE_ID = re.compile(r"^\d{4}-\d{2}-\d{2}-[a-z0-9]{4,20}$")      # le même que saisie.RELEVE_ID
BULKY = ("img", "imgs", "file", "files")     # images et noms de fichiers : hors comparaison « même contenu »


def _more(r: dict) -> str:
    """Fin de phrase pour les observations et martelages repris (rien quand il n'y en a pas)."""
    return "".join(f", {r[k]} {w}" for k, w in (("journal", "observation(s)"), ("marks", "martelage(s)")) if r.get(k))


def pairing(data_root: str) -> dict:
    """Code d'appairage du PC (créé une fois, gardé dans data/telephone.json)."""
    p = os.path.join(data_root, CODE_FILE)
    try:
        d = _read(p)
        if isinstance(d, dict) and isinstance(d.get("code"), str) and len(d["code"]) >= 16:
            return d
    except (OSError, ValueError):
        pass
    d = {"code": secrets.token_hex(12), "created": dt.datetime.now().isoformat(timespec="seconds")}
    os.makedirs(data_root, exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(d, fh, ensure_ascii=False, indent=1)
    return d


def local_addresses() -> list[str]:
    """Adresses IPv4 du PC sur le réseau local (aucun paquet n'est envoyé : la « connexion » UDP sert à choisir l'interface)."""
    out: list[str] = []
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("192.0.2.1", 9))          # adresse de documentation (RFC 5737) : rien ne part
        out.append(s.getsockname()[0])
        s.close()
    except OSError:
        pass
    try:
        for a in socket.gethostbyname_ex(socket.gethostname())[2]:
            if a not in out:
                out.append(a)
    except OSError:
        pass
    return [a for a in out if not a.startswith("127.") and not a.startswith("169.254.")]


def _read(path: str):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def _ids(rel: dict) -> set[str]:
    return {str(x.get("id")) for k in KINDS for x in (rel.get(k) or []) if isinstance(x, dict) and x.get("id")}


def store_synced(session, rel: dict) -> dict:
    """Relevé envoyé par le Wi-Fi. Le téléphone renvoie à chaque fois TOUT ce qu'il garde, sous un identifiant stable :
    le dossier `releves-terrain/<id>` est remplacé (l'ancien va dans `releves-terrain/.anciens/`, jamais effacé) ; les
    saisies déjà présentes dans un AUTRE relevé (par exemple importé avant par fichier) ne sont pas reprises deux fois."""
    base = os.path.join(os.path.dirname(os.path.abspath(session.form)), "releves-terrain")
    rid = str(rel.get("id", ""))
    # lot G169 : contrôlés AVANT de toucher au disque (l'identifiant sert de nom de dossier : « .. » désignait le dossier de la
    # forêt, que l'on essayait alors de déplacer ; une saisie mal formée était écartée sans rien dire)
    if not RELEVE_ID.match(rid):
        raise ValueError("identifiant de relevé illisible")
    if not all(isinstance(rel.get(k) or [], list) and all(isinstance(x, dict) for x in rel.get(k) or []) for k in KINDS):
        raise ValueError("relevé mal formé")
    others: set[str] = set()
    if os.path.isdir(base):
        for d in os.listdir(base):
            f = os.path.join(base, d, "releve.json")
            if d != rid and os.path.isfile(f):
                try:
                    others |= _ids(_read(f))
                except (OSError, ValueError):
                    pass
    kept = dict(rel)
    skipped = 0
    for k in KINDS:
        items = [x for x in (rel.get(k) or []) if isinstance(x, dict)]
        kept[k] = [x for x in items if str(x.get("id")) not in others]
        skipped += len(items) - len(kept[k])
    folder = os.path.join(base, rid)
    old = None
    if os.path.isdir(folder):
        try:
            prev = _read(os.path.join(folder, "releve.json"))
            # les images ne sont pas comparées une à une, mais leur nombre l'est : une photo ajoutée ou retirée refait le relevé
            lean = lambda x: dict({kk: vv for kk, vv in x.items() if kk not in BULKY},      # noqa: E731
                                  _images=len(x.get("imgs") or x.get("files") or []) if isinstance(x.get("imgs") or x.get("files") or [], list) else 0)
            same = all([lean(x) for x in prev.get(k) or []] == [lean(x) for x in kept[k]] for k in KINDS)
        except (OSError, ValueError):
            same = False
        if same:
            return {"already": True, "folder": folder, "skipped": skipped, **{k: len(kept[k]) for k in KINDS}}
        old = os.path.join(base, ".anciens", rid + "-" + dt.datetime.now().strftime("%Y%m%d-%H%M%S"))
        os.makedirs(os.path.dirname(old), exist_ok=True)
        shutil.move(folder, old)
    try:
        r = session.import_releve(kept)
    except Exception:
        if old and not os.path.exists(folder):
            shutil.move(old, folder)           # l'import a échoué : l'ancien relevé reprend sa place
        raise
    with open(os.path.join(folder, "recu-wifi.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump({"received": dt.datetime.now().isoformat(timespec="seconds"), "replaced": os.path.basename(old) if old else None,
                   "skipped_already_on_pc": skipped}, fh, ensure_ascii=False, indent=1)
    return dict(r, skipped=skipped, replaced=bool(old))


def received(session) -> list[dict]:
    """Relevés gardés sur le PC pour la forêt ouverte (le plus récent d'abord), avec leurs effectifs."""
    base = os.path.join(os.path.dirname(os.path.abspath(session.form)), "releves-terrain")
    out = []
    if not os.path.isdir(base):
        return out
    for d in os.listdir(base):
        f = os.path.join(base, d, "releve.json")
        if d.startswith(".") or not os.path.isfile(f):
            continue
        try:
            rel = _read(f)
        except (OSError, ValueError):
            continue
        wifi = os.path.join(base, d, "recu-wifi.json")
        w = _read(wifi) if os.path.isfile(wifi) else None
        # lot G82 : lignes de flore et de sol pas encore ajoutées à la fiche (repérées par « réf. téléphone <id> »)
        seen = "\n".join(str(r.get("obs") or "") for r in (getattr(session, "flora", None) or []) + (getattr(session, "soil", None) or []))
        todo = {k: sum(1 for x in (rel.get(k) or []) if isinstance(x, dict) and not (x.get("id") and f"réf. téléphone {x['id']}" in seen))
                for k in ("flora", "soil")}
        out.append({"id": d, "exported": rel.get("exported") or "", "received": (w or {}).get("received") or "", "wifi": bool(w),
                    "folder": os.path.join(base, d), **{k: len(rel.get(k) or []) for k in KINDS},
                    "pending_flora": todo["flora"], "pending_soil": todo["soil"]})
    return sorted(out, key=lambda x: x["received"] or x["exported"], reverse=True)


def read_received(session, rid: str) -> dict:
    for x in received(session):
        if x["id"] == rid:
            rel = _read(os.path.join(x["folder"], "releve.json"))
            return {"rel": rel, "res": {"folder": x["folder"], "placettes": x["placettes"], "photos": x["photos"]}}
    raise ValueError("relevé inconnu")


DRY_ALIAS = {"Douglas sec": "Douglas"}     # décision de Loumaye (29/12/2026) : « Douglas sec » n'est plus une essence, c'est du Douglas sec sur pied


def dry_alias(p: dict) -> dict:
    """Placette lue avec l'ancienne essence « Douglas sec » rangée dans le bois sec (« dead ») du Douglas. Le fichier du
    relevé n'est pas modifié : seule la lecture change. Sans cette essence, la placette est rendue telle quelle."""
    counts = p.get("counts")
    if not isinstance(counts, dict) or not any(k in counts for k in DRY_ALIAS):
        return p
    dead = {e: dict(m) for e, m in p["dead"].items() if isinstance(m, dict)} if isinstance(p.get("dead"), dict) else {}
    for old, sp in DRY_ALIAS.items():
        m = counts.get(old)
        for c, n in (m.items() if isinstance(m, dict) else []):
            prev = dead.setdefault(sp, {}).get(c)
            both = isinstance(n, (int, float)) and not isinstance(n, bool) and isinstance(prev, (int, float)) and not isinstance(prev, bool)
            dead[sp][c] = prev + n if both else n if prev is None else prev
    return dict(p, counts={e: m for e, m in counts.items() if e not in DRY_ALIAS}, dead=dead)


def plots(session) -> dict:
    """Placettes relevées au téléphone et gardées sur le PC (tous relevés, Wi-Fi ou fichier), telles que saisies : aucun
    calcul. Une même placette (même référence téléphone) présente dans deux relevés n'est montrée qu'une fois, depuis le
    plus récent."""
    out, seen = [], set()
    for x in received(session):
        try:
            rel = _read(os.path.join(x["folder"], "releve.json"))
        except (OSError, ValueError):
            continue
        for p in rel.get("placettes") or []:
            if not isinstance(p, dict) or (p.get("id") and p["id"] in seen):
                continue
            seen.add(p.get("id"))
            out.append(dict(dry_alias(p), releve=x["id"], via="Wi-Fi" if x["wifi"] else "fichier", recu=x["received"] or x["exported"]))
    out.sort(key=lambda p: (str(p.get("date") or ""), str(p.get("created") or "")), reverse=True)
    return {"plots": out, "releves": len(received(session))}


# ---------- dossier partagé (lot G70) : le téléphone enregistre son relevé dans OneDrive, le PC le reprend seul ----------
DOSSIER = "Relevés PSG"
FAITS = "importés"
RELEVE_FORMAT = "psg-terrain-releve/1"


def default_folder() -> str | None:
    """Dossier « Relevés PSG » du OneDrive de ce PC (variable OneDrive de Windows, sinon ~/OneDrive), ou None."""
    for od in (os.environ.get("OneDrive"), os.environ.get("OneDriveConsumer"), os.path.join(os.path.expanduser("~"), "OneDrive")):
        if od and os.path.isdir(od):
            return os.path.join(od, DOSSIER)
    return None


def _stored_exported(session, rid: str) -> str:
    f = os.path.join(os.path.dirname(os.path.abspath(session.form)), "releves-terrain", rid, "releve.json")
    try:
        return str(_read(f).get("exported") or "")
    except (OSError, ValueError):
        return ""


def scan_folder(main_httpd, folder: str, also: tuple[str, ...] = ()) -> list[dict]:
    """Relevés déposés dans le dossier partagé : ceux de la forêt ouverte sont repris comme un envoi Wi-Fi (même identifiant :
    le PC garde la copie la plus récente, sans doublon), puis rangés dans « importés » (jamais effacés). Un relevé d'une autre
    forêt attend qu'elle soit ouverte ; un fichier illisible est laissé en place et signalé une fois."""
    out: list[dict] = []
    if not folder or not os.path.isdir(folder):
        return out
    done = os.path.join(folder, FAITS)
    seen = main_httpd.__dict__.setdefault("folder_seen", set())
    files = [(folder, n) for n in sorted(os.listdir(folder))]
    for extra in also:       # lot G70b : relevé enregistré par erreur à côté du dossier (racine du OneDrive) : « releve-*.json » seulement
        if extra and os.path.isdir(extra):
            files += [(extra, n) for n in sorted(os.listdir(extra)) if n.lower().startswith("releve-")]
    for where, name in files:
        path = os.path.join(where, name)
        if not name.lower().endswith(".json") or not os.path.isfile(path):
            continue
        try:
            rel = _read(path)
            ok = isinstance(rel, dict) and rel.get("format") == RELEVE_FORMAT and rel.get("id")
        except (OSError, ValueError):
            ok = False
        if not ok:
            if name not in seen:
                seen.add(name)
                out.append({"file": name, "status": "illisible", "text": "fichier qui n'est pas un relevé de l'appli terrain : laissé en place"})
            continue
        with main_httpd.lock:
            se = main_httpd.session
            prop = se.recon["property"]["name"]
            if rel.get("property") != prop:
                if name not in seen:
                    seen.add(name)
                    out.append({"file": name, "status": "attente", "text": f"relevé de « {rel.get('property')} » : repris quand cette forêt sera ouverte"})
                continue
            rid = str(rel["id"])
            if str(rel.get("exported") or "") < _stored_exported(se, rid):
                r = {"older": True}
            else:
                try:
                    r = store_synced(se, rel)
                except Exception as e:  # noqa: BLE001 — signalé à l'écran, le fichier reste en place pour un nouvel essai
                    if name not in seen:
                        seen.add(name)
                        out.append({"file": name, "status": "erreur", "text": str(e)})
                    continue
                if not r.get("already"):
                    main_httpd.inbox_seq = getattr(main_httpd, "inbox_seq", 0) + 1
        os.makedirs(done, exist_ok=True)
        target = os.path.join(done, name)
        if os.path.exists(target):
            target = os.path.join(done, dt.datetime.now().strftime("%Y%m%d-%H%M%S-") + name)
        shutil.move(path, target)
        seen.discard(name)
        out.append({"file": name, "status": "importé", "text": "copie plus ancienne que celle du PC, rangée sans être reprise" if r.get("older") else
                    "déjà à jour sur le PC" if r.get("already") else
                    f"{r['placettes']} placette(s), {r['flora']} espèce(s), {r['soil']} sondage(s), {r['photos']} photo(s){_more(r)} repris"})
    return out


def start_watch(main_httpd, folder: str, every: float = 20.0) -> None:
    """Surveille le dossier partagé toutes les `every` secondes (fil de fond) ; journal des 20 derniers événements."""
    import time
    main_httpd.folder = folder
    main_httpd.folder_log = []
    os.makedirs(folder, exist_ok=True)

    def loop() -> None:
        while True:
            try:
                ev = scan_folder(main_httpd, folder, (os.path.dirname(folder),))
            except Exception as e:  # noqa: BLE001 — la surveillance ne s'arrête jamais sur une erreur
                ev = [{"file": "", "status": "erreur", "text": f"{type(e).__name__} : {e}"}]
            for x in ev:
                main_httpd.folder_log.insert(0, dict(x, at=dt.datetime.now().isoformat(timespec="seconds")))
            del main_httpd.folder_log[20:]
            time.sleep(every)
    threading.Thread(target=loop, daemon=True).start()


RETOUR_OK = ("https://", "http://127.0.0.1:", "http://localhost:")    # adresses de retour admises (l'appli terrain)


def retour_ok(retour: str) -> bool:
    return isinstance(retour, str) and retour.startswith(RETOUR_OK) and not any(c in retour for c in "\"'<> \n\r\\")


def back_page(retour: str, frag: dict, title: str, text: str) -> bytes:
    """Page affichée un instant sur le téléphone après un envoi, qui le renvoie vers l'appli avec le résultat."""
    href = retour.split("#")[0] + "#" + urllib.parse.urlencode(frag) if retour_ok(retour) else ""
    link = f'<p><a href="{escape(href)}" style="font-size:20px">Revenir à l\'appli</a></p><script>setTimeout(function(){{location.replace({json.dumps(href)});}},1200);</script>' if href else ""
    return (f'<!doctype html><html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<title>{escape(title)}</title><style>body{{font:17px system-ui,sans-serif;margin:24px;color:#1d2b1f}}</style></head>'
            f'<body><h2>{escape(title)}</h2><p>{escape(text)}</p>{link}</body></html>').encode("utf-8")


def _form(raw: bytes) -> dict:
    try:
        q = urllib.parse.parse_qs(raw.decode("utf-8"), keep_blank_values=True)
    except UnicodeDecodeError:
        q = {}
    return {k: v[0] for k, v in q.items()}


class RelaisHandler(BaseHTTPRequestHandler):
    server_version = "PSG-telephone"
    sys_version = ""

    def log_message(self, fmt: str, *args) -> None:
        pass

    def _send(self, code: int, body: bytes, form_to: str = "'none'") -> None:
        self.send_response(code)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("Content-Security-Policy", "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; "
                         f"base-uri 'none'; form-action {form_to}; frame-ancestors 'none'")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:  # noqa: N802
        self._send(404, back_page("", {}, "Appli PSG", "Cette adresse sert à l'appli terrain du téléphone (boutons « Envoyer au PC » "
                                  "et « Forêt ouverte sur le PC ») ; rien à voir ici."))

    def do_POST(self) -> None:  # noqa: N802
        path = self.path.split("?")[0]
        try:
            n = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            n = -1
        if path not in ("/recevoir", "/envoyer-foret") or not 0 <= n <= MAX_RELEVE:
            self.close_connection = True
            self._send(404 if path not in ("/recevoir", "/envoyer-foret") else 413, back_page("", {}, "Refusé", "Demande refusée."))
            return
        f = _form(self.rfile.read(n))
        retour = f.get("retour", "")

        def refuse(motif: str, code: int) -> None:
            self._send(code, back_page(retour, {"refus": motif}, "Refusé par le PC", motif))

        if not secrets.compare_digest(f.get("code", ""), self.server.code):
            refuse("code d'appairage faux : refaites « Relier au PC » sur le téléphone", 403)
            return
        if path == "/recevoir":
            self._recevoir(f, retour, refuse)
        else:
            self._envoyer(f, retour, refuse)

    def _recevoir(self, f: dict, retour: str, refuse) -> None:
        """Relevé envoyé par l'appli terrain : gardé, puis le téléphone revient à l'appli avec le résultat."""
        try:
            rel = json.loads(f.get("releve", ""))
        except ValueError:
            refuse("relevé illisible", 400)
            return
        with self.server.main.lock:
            se = self.server.main.session
            prop = se.recon["property"]["name"]
            if not isinstance(rel, dict) or rel.get("property") != prop:
                refuse(f"le PC a ouvert « {prop} » : ouvrez cette forêt sur le PC puis renvoyez", 409)
                return
            try:
                r = store_synced(se, rel)
            except Exception as e:  # noqa: BLE001 — le téléphone reçoit le motif tel quel
                refuse(str(e), 400)
                return
            self.server.main.inbox_seq = getattr(self.server.main, "inbox_seq", 0) + 1
        frag = {"recu": f.get("foret", ""), "p": r["placettes"], "fl": r["flora"], "so": r["soil"], "ph": r["photos"],
                "s": r.get("skipped", 0), "deja": 1 if r.get("already") else 0, "jo": r.get("journal", 0), "mk": r.get("marks", 0)}
        text = ("Le PC avait déjà tout : rien de nouveau." if r.get("already") else
                f"{r['placettes']} placette(s), {r['flora']} espèce(s), {r['soil']} sondage(s), {r['photos']} photo(s){_more(r)} gardés sur le PC.")
        self._send(200, back_page(retour, frag, "Relevé reçu par le PC", text))

    def _envoyer(self, f: dict, retour: str, refuse) -> None:
        """Dernier paquet préparé pour le téléphone, renvoyé aussitôt vers l'appli (reçu par son service worker)."""
        if not retour_ok(retour):
            refuse("adresse de l'appli refusée", 400)
            return
        want = f.get("attendu", "")
        with self.server.main.lock:
            se = self.server.main.session
            prop = se.recon["property"]["name"]
            if want and want != prop:
                refuse(f"le PC a ouvert « {prop} » : ouvrez « {want} » sur le PC puis recommencez", 409)
                return
            p = os.path.join(os.path.dirname(os.path.abspath(se.form)), PAQUET)
            if not os.path.isfile(p):
                refuse("aucune forêt préparée : sur le PC, écran Terrain, « Préparer le téléphone »", 404)
                return
            with open(p, encoding="utf-8") as fh:
                pk = fh.read()
        action = urllib.parse.urljoin(retour.split("#")[0], "recevoir-paquet")
        page = (f'<!doctype html><html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
                f'<title>Forêt envoyée</title><style>body{{font:17px system-ui,sans-serif;margin:24px;color:#1d2b1f}}textarea{{display:none}}</style></head>'
                f'<body><h2>{escape(prop)}</h2><p>Envoi de la forêt à l\'appli du téléphone…</p>'
                f'<form id="f" method="POST" enctype="multipart/form-data" action="{escape(action)}">'
                f'<input type="hidden" name="attendu" value="{escape(want)}"><textarea name="paquet">{escape(pk)}</textarea>'
                f'<button type="submit" style="font-size:20px">Continuer</button></form>'
                f'<script>document.getElementById("f").submit();</script></body></html>')
        origin = "{0}://{1}".format(*urllib.parse.urlsplit(action)[:2])
        self._send(200, page.encode("utf-8"), form_to=origin)


def start(main_httpd, data_root: str, port: int = PORT):
    """Démarre la réception sur le réseau local, à côté du serveur principal (qui reste limité au PC)."""
    httpd = ThreadingHTTPServer(("0.0.0.0", port), RelaisHandler)
    httpd.daemon_threads = True
    httpd.main, httpd.code = main_httpd, pairing(data_root)["code"]
    main_httpd.relais = {"port": httpd.server_address[1], "code": httpd.code}
    threading.Thread(target=httpd.serve_forever, daemon=True).start()
    return httpd
