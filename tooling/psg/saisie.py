"""Écrans de saisie du PSG (lot G9a) : serveur local, bibliothèque standard seulement.

Le serveur écoute uniquement sur 127.0.0.1. Il lit la fiche de saisie (psg_form.py), affiche les itinéraires, les coupes et
les travaux, relance à chaque modification les contrôles du brouillon (build_psg_docx.srgs_checks, mêmes règles validées)
et enregistre une NOUVELLE version de la fiche : jamais d'écrasement. Les réponses des rubriques et les stations sont
recopiées telles quelles (leur saisie à l'écran est un lot ultérieur), comme la feuille « Vérification guide ». Les
observations de terrain (feuilles « Flore » et « Sol », lot G12) se saisissent à l'écran ; leurs lignes illisibles (unité
inconnue, date, nombre) sont signalées avec les mêmes contrôles que le brouillon.

Usage (racine du dépôt) :
    python tooling/psg/saisie.py --config data/combes/psg-2026-12-10/saisie.json
Configuration (JSON, chemins relatifs à la racine du dépôt) :
    {"form": "…/Fiche_saisie_….xlsx", "manifest": "…/manifest.json",
     "build": {"--reconstruction": "…", "--inventory": "…", "--regles-srgs": "…", …}}
« build » reprend les options de build_psg_docx.py ; --reconstruction et --regles-srgs sont obligatoires (contrôles).
"""
from __future__ import annotations

import argparse
import json
import os
import re
import secrets
import subprocess
import sys
import tempfile
from http.server import BaseHTTPRequestHandler, HTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import propositions as pr  # noqa: E402
import psg_form as f  # noqa: E402
from build_psg_docx import RUBRICS, SOIL_NUMERIC, fr, srgs_checks, validate_flora, validate_programme, validate_soil  # noqa: E402

IT_FIELDS = [x for _, _, x in f.IT_COLS if x not in ("unit", "stand", "area")]
CUT_FIELDS = [x for _, _, x in f.CUT_COLS]
WORK_FIELDS = [x for _, _, x in f.WORK_COLS]
FL_FIELDS = [x for _, _, x in f.FL_COLS]
SO_FIELDS = [x for _, _, x in f.SO_COLS]
VERSION_RE = re.compile(r"^(.*_v)(\d+)\.xlsx$", re.I)
ROW_RE = re.compile(r"^(Coupes|Travaux) (\d+)$")
MAX_BODY = 5_000_000
PAGE = os.path.join(HERE, "saisie.html")


class InputError(Exception):
    """Erreur à montrer telle quelle à l'utilisateur."""


def latest_version(path: str) -> str:
    """Dernière version existante d'une fiche « …_vN.xlsx » (même préfixe, même dossier ; « fiche.xlsx » compte comme la
    version 1 de « fiche_vN.xlsx ») ; le chemin donné s'il n'y en a pas de plus récente."""
    d, name = os.path.split(path)
    m = VERSION_RE.match(name)
    prefix, best_n = (m.group(1), int(m.group(2))) if m else (name[:-5] + "_v", 1)
    best = path
    for n in os.listdir(d or "."):
        mm = VERSION_RE.match(n)
        if mm and mm.group(1).lower() == prefix.lower() and int(mm.group(2)) > best_n:
            best_n, best = int(mm.group(2)), os.path.join(d, n)
    return best


def next_version(path: str) -> str:
    """Premier nom « …_vN.xlsx » libre après la fiche donnée (« fiche.xlsx » donne « fiche_v2.xlsx » ou la suivante libre)."""
    d, name = os.path.split(path)
    m = VERSION_RE.match(name)
    stem, n = (m.group(1), int(m.group(2)) + 1) if m else (name[:-5] + "_v", 2)
    while os.path.exists(os.path.join(d, f"{stem}{n}.xlsx")):
        n += 1
    return os.path.join(d, f"{stem}{n}.xlsx")


def _clean(rec: dict, fields: list[str]) -> dict[str, str]:
    out = {}
    for x in fields:
        v = rec.get(x, "")
        if not isinstance(v, (str, int, float)) or isinstance(v, bool):
            raise InputError(f"valeur illisible pour « {x} »")
        out[x] = str(v).strip()
    return out


def _tuple_item(t: tuple, source: str) -> dict:
    where = str(t[0])
    m = ROW_RE.match(where)
    item = {"source": source, "text": t[1]}
    item.update({"row": where} if m else {"unit": where})
    if len(t) > 2:
        item.update({"rule": t[2], "page": t[3]})
    return item


class Session:
    """Données d'une forêt : configuration, fiche courante, contrôles."""

    def __init__(self, form: str, manifest: str, build: dict[str, str]):
        for k in ("--reconstruction", "--regles-srgs"):
            if not build.get(k):
                raise SystemExit(f"configuration : « build » doit donner {k}")
        self.build_args = build
        self.recon = json.load(open(build["--reconstruction"], encoding="utf-8"))
        self.rules = pr.load_rules(build["--regles-srgs"])
        self.man = json.load(open(manifest, encoding="utf-8"))
        prop = self.recon["property"]
        self.start, self.end = int(prop["psg_start"][:4]), int(prop["psg_end"][:4])
        self.units = self.recon["units"]
        self.codes = [u["code"] for u in self.units]
        self.produced: set[str] = set()
        self.load(latest_version(form))

    def load(self, form: str) -> None:
        self.form = form
        self.answers = f.read_answers(form)
        self.stations = f.read_stations(form) or {}
        it = f.read_itineraries(form) or {}
        known = {c.upper(): c for c in self.codes}
        self.itins = {c: {x: "" for x in IT_FIELDS} for c in self.codes}
        for k, rec in it.items():
            c = known.get(k.strip().upper())
            if c is None:
                raise SystemExit(f"fiche {os.path.basename(form)} : unité « {k} » de la feuille Itinéraires inconnue")
            self.itins[c] = _clean(rec, IT_FIELDS)
        prog = f.read_programme(form) or []
        self.cuts = [_clean(r, CUT_FIELDS) for r in prog if r.get("cut") or r.get("cut_ha")]
        self.works = [_clean(r, WORK_FIELDS) for r in prog if r.get("work") or r.get("work_ha")]
        self.flora = [_clean(r, FL_FIELDS) for r in (f.read_flora(form) or [])]
        self.soil = [_clean(r, SO_FIELDS) for r in (f.read_soil(form) or [])]
        self.gcheck = f.read_guide_check(form)

    # --- lecture -------------------------------------------------------------------------------------------------------
    def state(self) -> dict:
        m = self.rules.get("matrix") or {}
        parcels = [{"code": p["code"], "area": p["area_declared_ha"]} for p in self.recon.get("forest_parcels", [])]
        return {
            "property": self.recon["property"]["name"], "period": [self.start, self.end], "form": os.path.basename(self.form),
            "folder": os.path.dirname(os.path.abspath(self.form)), "can_build": bool(self.build_args.get("--inventory")),
            "units": [{"code": u["code"], "fp": u.get("fp") or "", "stand": u.get("stand_type_label") or "",
                       "area": u["area_declared_ha"], "area_fr": fr(u["area_declared_ha"], 2)} for u in self.units],
            "parcels": parcels,
            "itineraries": self.itins, "cuts": self.cuts, "works": self.works, "flora": self.flora, "soil": self.soil,
            "lists": {"cut": f.CUT_TYPES, "work": f.WORK_TYPES, "classe": f.IT_CLASSES, "itineraire": f.IT_ITINERARIES,
                      "groupe": f.IT_GROUPS, "traitement": pr.TRAITEMENT, "layer": f.FL_LAYERS, "abundance": f.FL_ABUNDANCE,
                      "topo": f.SO_TOPO, "aspect": f.SO_ASPECT, "stop": f.SO_STOP, "stones": f.SO_STONES, "hcl": f.SO_HCL},
            "cols": {"flora": [[h, x] for h, _, x in f.FL_COLS], "soil": [[h, x] for h, _, x in f.SO_COLS]},
            "guide_check": bool(self.gcheck),
            "matrix": m.get("itineraries", {}) if m.get("status") == "validated" else {},
            "checks": self.check(self.itins, self.cuts, self.works, self.flora, self.soil),
        }

    def parse(self, body: dict) -> tuple[dict, list, list, list | None, list | None]:
        if not isinstance(body, dict):
            raise InputError("requête illisible")
        it_in, cuts_in, works_in = body.get("itineraries", {}), body.get("cuts", []), body.get("works", [])
        if not isinstance(it_in, dict) or not isinstance(cuts_in, list) or not isinstance(works_in, list):
            raise InputError("requête illisible")
        unknown = sorted(set(it_in) - set(self.codes))
        if unknown:
            raise InputError(f"unité inconnue dans les itinéraires : {', '.join(unknown)}")
        itins = {c: _clean(it_in.get(c) or {}, IT_FIELDS) for c in self.codes}
        cuts = [_clean(r, CUT_FIELDS) for r in cuts_in if isinstance(r, dict)]
        works = [_clean(r, WORK_FIELDS) for r in works_in if isinstance(r, dict)]
        if len(cuts) != len(cuts_in) or len(works) != len(works_in):
            raise InputError("ligne de programme illisible")
        obs = []
        for key, fields in (("flora", FL_FIELDS), ("soil", SO_FIELDS)):
            raw = body.get(key)
            if raw is None:
                obs.append(None)               # non transmis : la fiche garde ses lignes
                continue
            if not isinstance(raw, list) or not all(isinstance(r, dict) for r in raw):
                raise InputError("observations de terrain illisibles")
            obs.append([_clean(r, fields) for r in raw])
        return itins, cuts, works, obs[0], obs[1]

    # --- contrôles -----------------------------------------------------------------------------------------------------
    def check(self, itins: dict, cuts: list, works: list, flora: list | None = None, soil: list | None = None) -> dict:
        """Mêmes calculs que le brouillon. Les lignes sont numérotées comme à l'écran (« Coupes 3 », « Travaux 12 ») ;
        une ligne entièrement vide est ignorée, comme dans la fiche."""
        rows = [dict(r, row=f"Coupes {i}") for i, r in enumerate(cuts, 1) if any(r.values())]
        rows += [dict(r, row=f"Travaux {i}") for i, r in enumerate(works, 1) if any(r.values())]
        ok, bad = validate_programme(rows, self.recon, self.start, self.end)
        plan = {c: v for c, v in itins.items() if any(v.get(x) for x in IT_FIELDS)}
        k = srgs_checks(self.rules, plan, self.units, ok, self.start, self.end)
        res, wk = k["res"], k["wk"]
        alerts = ([_tuple_item(t, "itinéraires") for t in res["alerts"]] + [_tuple_item(t, "coupes saisies") for t in k["checks"]]
                  + [_tuple_item(t, "rotations") for t in k["cov"]] + [_tuple_item(t, "travaux") for t in wk["alerts"]])
        cut_rows = [r for r in ok if r["cut"]]
        props = []
        for p in res["proposals"]:
            lo, hi = p["window"]
            parcel = k["parcel_of"].get(p["unit"])
            hit = [r["row"] for r in cut_rows if r["unit"] in (p["unit"], parcel) and min(lo, p["year"]) <= r["year"] <= max(hi, p["year"])]
            props.append({x: p[x] for x in ("unit", "year", "window", "late", "overdue", "nature", "rate_max_pct", "rate_strict",
                                             "rule", "page", "itineraire", "last_max")} | {"covered_by": hit})
        fl = [dict(r, row=f"Flore {i}") for i, r in enumerate(self.flora if flora is None else flora, 1) if any(r.values())]
        so = [dict(r, row=f"Sol {i}") for i, r in enumerate(self.soil if soil is None else soil, 1) if any(r.values())]
        bad += validate_flora(fl, self.units)[1] + validate_soil(so, self.units, SOIL_NUMERIC)[1]
        return {
            "rules_validated": res["n_rules_validated"], "rules": len(self.rules.get("rules", [])),
            "invalid": [{"row": r, "text": why} for r, why in bad],
            "alerts": alerts,
            "non_evaluable": [{"unit": u, "text": t} for u, t in res["non_evaluable"] + wk["non_evaluable"]],
            "choices": [{"unit": u, "text": t} for u, t in res["choices"]],
            "notes": [_tuple_item(t, "itinéraires") for t in res["notes"]],
            "proposals": props,
            "coverage": [{"unit": u, "itineraire": v[0], "years": v[1], "constat": v[2]} for u, v in k["cov_sum"].items()],
            "visits": wk["visits"],
            "counts": {"cuts": sum(1 for r in ok if r["cut"]), "works": sum(1 for r in ok if r["work"])},
        }

    # --- enregistrement ------------------------------------------------------------------------------------------------
    def save(self, itins: dict, cuts: list, works: list, flora: list | None = None, soil: list | None = None) -> dict:
        questions = self.man["questions"]
        lost = sorted(k for k, v in self.answers.items() if v and k not in questions)
        if lost:
            raise InputError(f"la fiche contient des réponses que le manifeste ne connaît pas ({', '.join(lost)}) : enregistrement refusé")
        titles = {i: t for i, _, t in RUBRICS}
        titles["COUV"] = "Page de couverture"
        rows = [(k, titles.get(q["rubric"], q["rubric"]), q["question"], self.answers.get(k, "")) for k, q in questions.items()]
        mu = {u["code"]: u for u in self.man["units_list"]}
        st_rows = [{"unit": c, "stand": mu.get(c, {}).get("stand", ""), "area": mu.get(c, {}).get("area", ""),
                    **{x: self.stations.get(c, {}).get(x, "") for x in ("station", "objective", "obs")}} for c in mu]
        it_rows = [{"unit": c, "stand": mu.get(c, {}).get("stand", ""), "area": mu.get(c, {}).get("area", ""),
                    **itins.get(c, {x: "" for x in IT_FIELDS})} for c in mu]
        missing = sorted(c for c, v in itins.items() if c not in mu and any(v.values()))
        if missing:
            raise InputError(f"unités absentes du manifeste : {', '.join(missing)}")
        keep_c = [r for r in cuts if any(r.values())]
        keep_w = [r for r in works if any(r.values())]
        empty = [f"Coupes {i}" for i, r in enumerate(cuts, 1) if any(r.values()) and not (r["cut"] or r["cut_ha"])]
        empty += [f"Travaux {i}" for i, r in enumerate(works, 1) if any(r.values()) and not (r["work"] or r["work_ha"])]
        if empty:   # la fiche ne garderait pas ces lignes : on le dit au lieu de les perdre
            raise InputError(f"nature ou surface à remplir (ou ligne à supprimer) avant d'enregistrer : {', '.join(empty)}")
        keep_f = [r for r in (self.flora if flora is None else flora) if any(r.values())]
        keep_s = [r for r in (self.soil if soil is None else soil) if any(r.values())]
        gc = {"intro": self.gcheck["intro"], "rows": self.gcheck["table"]} if self.gcheck else None
        out = next_version(self.form)
        fd, tmp = tempfile.mkstemp(suffix=".xlsx", dir=os.path.dirname(os.path.abspath(out)))
        os.close(fd)
        try:
            f.write_form(tmp, rows, f"PSG — {self.man['property']} ({self.man['period']}) — fiche de saisie",
                         programme=keep_c + keep_w, stations=st_rows,
                         station_numbers=self.man.get("station_guide", {}).get("units"), itineraries=it_rows,
                         flora=keep_f, soil=keep_s, unit_codes=list(mu), guide_check=gc)
            self._verify(tmp, itins, keep_c, keep_w, keep_f, keep_s)
            if os.path.exists(out):
                raise InputError(f"{os.path.basename(out)} existe déjà : enregistrement refusé")
            os.rename(tmp, out)
        finally:
            if os.path.exists(tmp):
                os.remove(tmp)            # fichier temporaire de cet enregistrement seulement
        prev = self.form
        self.load(out)
        return {"form": os.path.basename(out), "previous": os.path.basename(prev), "cuts": len(keep_c), "works": len(keep_w),
                "flora": len(keep_f), "soil": len(keep_s)}

    def _verify(self, path: str, itins: dict, cuts: list, works: list, flora: list | None = None, soil: list | None = None) -> None:
        def filled(d: dict) -> dict:
            return {k: v for k, v in d.items() if v}

        def no_row(d: dict) -> dict:
            return {c: {x: y for x, y in v.items() if x != "row"} for c, v in d.items()}
        if filled(f.read_answers(path)) != filled(self.answers) or no_row(f.read_stations(path) or {}) != no_row(self.stations):
            raise InputError("relecture : réponses ou stations différentes après écriture")
        it = f.read_itineraries(path) or {}
        want = {c: v for c, v in itins.items() if any(v.values())}
        if {c: {x: it[c].get(x, "") for x in IT_FIELDS} for c in it} != want:
            raise InputError("relecture : itinéraires différents après écriture")
        prog = f.read_programme(path) or []
        got_c = [{x: r.get(x, "") for x in CUT_FIELDS} for r in prog if r["row"].startswith("Coupes ")]
        got_w = [{x: r.get(x, "") for x in WORK_FIELDS} for r in prog if r["row"].startswith("Travaux ")]
        if got_c != cuts or got_w != works:
            raise InputError("relecture : coupes ou travaux différents après écriture")
        got_f = [{x: r.get(x, "") for x in FL_FIELDS} for r in (f.read_flora(path) or [])]
        got_s = [{x: r.get(x, "") for x in SO_FIELDS} for r in (f.read_soil(path) or [])]
        if got_f != (flora or []) or got_s != (soil or []):
            raise InputError("relecture : observations de terrain différentes après écriture")
        gc = f.read_guide_check(path)
        if (gc or {}).get("table") != (self.gcheck or {}).get("table") or (gc or {}).get("sha256") != (self.gcheck or {}).get("sha256"):
            raise InputError("relecture : feuille « Vérification guide » différente après écriture")

    # --- brouillon -----------------------------------------------------------------------------------------------------
    def draft_paths(self) -> tuple[str, str]:
        stem = self.form[:-5]
        return stem + "_brouillon.docx", stem + "_manifest.json"

    def build(self) -> dict:
        if not self.build_args.get("--inventory"):
            raise InputError("configuration : « build » ne donne pas --inventory : brouillon impossible")
        out, man = self.draft_paths()
        if os.path.exists(out):
            self.produced.add(os.path.abspath(out))
            return {"already": True, "docx": os.path.basename(out), "folder": os.path.dirname(os.path.abspath(out))}
        args = [x for k, v in self.build_args.items() for x in (k, v)]
        env = dict(os.environ, PYTHONIOENCODING="utf-8")
        p = subprocess.run([sys.executable, "-W", "ignore", os.path.join(HERE, "build_psg_docx.py"), *args, "--answers", self.form,
                            "--out", out, "--manifest", man], capture_output=True, text=True, encoding="utf-8", env=env, timeout=900)
        if p.returncode != 0:
            raise InputError("échec de la production du brouillon :\n" + (p.stderr or p.stdout)[-3000:])
        q = subprocess.run([sys.executable, "-W", "ignore", os.path.join(HERE, "test_build_psg_docx.py"), out, man],
                           capture_output=True, text=True, encoding="utf-8", env=env, timeout=600)
        self.produced.add(os.path.abspath(out))
        mf = json.load(open(man, encoding="utf-8"))
        return {"already": False, "docx": os.path.basename(out), "folder": os.path.dirname(os.path.abspath(out)),
                "check": (q.stdout or q.stderr).strip()[-2000:], "check_ok": q.returncode == 0,
                "counts": mf.get("counts"), "propositions": mf.get("propositions")}

    def open_draft(self) -> dict:
        out = os.path.abspath(self.draft_paths()[0])
        if out not in self.produced or not os.path.exists(out):
            raise InputError("aucun brouillon produit pour cette version")
        if not hasattr(os, "startfile"):
            raise InputError(f"ouverture automatique impossible sur ce système ; fichier : {out}")
        os.startfile(out)  # noqa: S606 — fichier produit par ce serveur
        return {"opened": os.path.basename(out)}


class Handler(BaseHTTPRequestHandler):
    server_version = "PSG-saisie"
    sys_version = ""

    def log_message(self, fmt: str, *args) -> None:  # journal discret : méthode et chemin seulement
        sys.stderr.write(f"{self.command} {self.path.split('?')[0]} {args[1] if len(args) > 1 else ''}\n")

    def _send(self, code: int, body: bytes, ctype: str) -> None:
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        if ctype.startswith("text/html"):
            self.send_header("Content-Security-Policy", "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; "
                             "connect-src 'self'; img-src 'self' data:; base-uri 'none'; form-action 'none'; frame-ancestors 'none'")
        self.end_headers()
        self.wfile.write(body)

    def _json(self, code: int, obj: dict) -> None:
        self._send(code, json.dumps(obj, ensure_ascii=False).encode("utf-8"), "application/json; charset=utf-8")

    def _allowed(self, api: bool) -> bool:
        port = self.server.server_address[1]
        if self.headers.get("Host", "") not in (f"127.0.0.1:{port}", f"localhost:{port}"):
            self._json(403, {"error": "hôte refusé"})
            return False
        if api and not secrets.compare_digest(self.headers.get("X-Saisie-Jeton", ""), self.server.token):
            self._json(403, {"error": "jeton absent ou faux : rechargez la page"})
            return False
        return True

    def do_GET(self) -> None:  # noqa: N802
        path = self.path.split("?")[0]
        if path == "/":
            if self._allowed(False):
                page = open(PAGE, encoding="utf-8").read().replace("__JETON__", self.server.token)
                self._send(200, page.encode("utf-8"), "text/html; charset=utf-8")
        elif path == "/api/state":
            if self._allowed(True):
                self._run(lambda: self.server.session.state())
        else:
            self._json(404, {"error": "introuvable"})

    def do_POST(self) -> None:  # noqa: N802
        path = self.path.split("?")[0]
        routes = {"/api/check": lambda b: self.server.session.check(*self.server.session.parse(b)),
                  "/api/save": lambda b: self.server.session.save(*self.server.session.parse(b)),
                  "/api/build": lambda b: self.server.session.build(),
                  "/api/open": lambda b: self.server.session.open_draft()}
        try:
            n = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            n = -1
        if not 0 <= n <= MAX_BODY:
            self.close_connection = True
            self._json(413, {"error": "requête trop grosse"})
            return
        raw = self.rfile.read(n)          # corps lu avant toute réponse : un refus ne coupe pas la connexion sous Windows
        if path not in routes:
            self._json(404, {"error": "introuvable"})
            return
        if not self._allowed(True):
            return
        if not self.headers.get("Content-Type", "").startswith("application/json"):
            self._json(415, {"error": "JSON attendu"})
            return
        try:
            body = json.loads(raw.decode("utf-8") or "{}")
        except (UnicodeDecodeError, json.JSONDecodeError):
            self._json(400, {"error": "JSON illisible"})
            return
        self._run(lambda: routes[path](body))

    def _run(self, fn) -> None:
        try:
            self._json(200, fn())
        except InputError as e:
            self._json(400, {"error": str(e)})
        except SystemExit as e:                       # erreurs de lecture de la fiche (psg_form)
            self._json(400, {"error": str(e)})
        except Exception as e:  # noqa: BLE001 — le serveur reste debout et dit ce qui a échoué
            self._json(500, {"error": f"erreur interne : {type(e).__name__} : {e}"})


def make_server(session: Session, port: int = 8765) -> HTTPServer:
    httpd = HTTPServer(("127.0.0.1", port), Handler)
    httpd.session, httpd.token = session, secrets.token_urlsafe(24)
    return httpd


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--config", required=True, help="configuration de la forêt (JSON)")
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--no-browser", action="store_true", help="ne pas ouvrir le navigateur")
    a = ap.parse_args(argv)
    cfg = json.load(open(a.config, encoding="utf-8"))
    paths = [cfg.get("form", ""), cfg.get("manifest", "")] + list((cfg.get("build") or {}).values())
    absent = [p for p in paths if not p or not os.path.exists(p)]
    if absent:
        raise SystemExit("chemins introuvables (lancer depuis la racine du dépôt) : " + ", ".join(absent or ["form/manifest"]))
    session = Session(cfg["form"], cfg["manifest"], cfg.get("build") or {})
    try:
        httpd = make_server(session, a.port)
    except OSError:
        httpd = make_server(session, 0)              # port occupé : un port libre au hasard
    url = f"http://127.0.0.1:{httpd.server_address[1]}/"
    print(f"Fiche ouverte : {session.form}\nÉcrans de saisie : {url}  (Ctrl+C pour arrêter ; rien n'est accessible depuis un autre appareil)",
          flush=True)
    if not a.no_browser:
        import webbrowser
        webbrowser.open(url)
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        httpd.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
