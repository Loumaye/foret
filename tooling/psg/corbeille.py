"""Corbeille de l'application (lot PSG-G80) : « Supprimer » un PSG, un dossier CBPS ou un dossier RTG le déplace dans
data/corbeille/ ; rien n'est effacé, et « Restaurer » le remet à sa place.

Chaque élément de la corbeille est un dossier `AAAAMMJJ-HHMMSS-<type>-<nom>/` qui contient :
- `contenu/` : le dossier déplacé tel quel ;
- `corbeille.json` : type (psg, cbps, rtg), nom affiché, chemin d'origine (relatif à la racine du dépôt) et, pour un PSG,
  la ligne de data/psg-liste.json à remettre.

Vider la corbeille reste un geste manuel (supprimer le dossier data/corbeille/… dans l'explorateur).
"""
from __future__ import annotations

import datetime as dt
import json
import os
import re
import shutil

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ID_RE = re.compile(r"\d{8}-\d{6}-(psg|cbps|rtg)-[a-z0-9-]{1,60}")


class CorbeilleError(Exception):
    pass


def folder(data_root: str) -> str:
    return os.path.join(data_root, "corbeille")


def _slug(s: str) -> str:
    import unicodedata
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "-", s).strip("-")[:40] or "element"


def _inside(path: str, parent: str) -> bool:
    path, parent = os.path.normcase(os.path.abspath(path)), os.path.normcase(os.path.abspath(parent))
    return os.path.commonpath([path, parent]) == parent and path != parent


def _rel(path: str) -> str:
    return os.path.relpath(os.path.abspath(path), ROOT).replace("\\", "/")


def put(data_root: str, src: str, kind: str, name: str, list_entry: dict | None = None, now: dt.datetime | None = None) -> str:
    """Déplace `src` (un dossier sous data/, hors de la corbeille) dans la corbeille ; renvoie l'identifiant de l'élément."""
    if kind not in ("psg", "cbps", "rtg"):
        raise CorbeilleError("type inconnu")
    if not os.path.isdir(src) or not _inside(src, data_root) or _inside(src, folder(data_root)):
        raise CorbeilleError("dossier introuvable ou hors des données de l'application")
    stamp = (now or dt.datetime.now()).strftime("%Y%m%d-%H%M%S")
    ident = f"{stamp}-{kind}-{_slug(name)}"
    k = 1
    while os.path.exists(os.path.join(folder(data_root), ident)):
        k += 1
        ident = f"{stamp}-{kind}-{_slug(name)[:36]}-{k}"
    dest = os.path.join(folder(data_root), ident)
    os.makedirs(dest)
    try:
        shutil.move(src, os.path.join(dest, "contenu"))
    except OSError as e:
        if not os.listdir(dest):
            os.rmdir(dest)
        raise CorbeilleError(f"déplacement impossible ({e.strerror or e}) : un fichier du dossier est-il ouvert, dans Word par exemple ?")
    meta = {"schema": "corbeille@1", "kind": kind, "name": name, "origin": _rel(src), "deleted": (now or dt.datetime.now()).isoformat(timespec="seconds"),
            "list_entry": list_entry}
    with open(os.path.join(dest, "corbeille.json"), "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
    return ident


def listing(data_root: str) -> list[dict]:
    out = []
    base = folder(data_root)
    for ident in sorted(os.listdir(base), reverse=True) if os.path.isdir(base) else []:
        p = os.path.join(base, ident, "corbeille.json")
        if not ID_RE.fullmatch(ident) or not os.path.isfile(p):
            continue
        try:
            with open(p, encoding="utf-8") as f:
                m = json.load(f)
        except (OSError, ValueError):
            continue
        out.append({"id": ident, "kind": m.get("kind"), "name": m.get("name", ident), "deleted": m.get("deleted", ""), "origin": m.get("origin", "")})
    return out


def restore(data_root: str, ident: str, list_file: str | None = None) -> dict:
    """Remet l'élément à son emplacement d'origine (refusé si quelque chose l'occupe) ; un PSG reprend sa ligne dans la liste."""
    if not ID_RE.fullmatch(ident or ""):
        raise CorbeilleError("élément de corbeille inconnu")
    item = os.path.join(folder(data_root), ident)
    try:
        with open(os.path.join(item, "corbeille.json"), encoding="utf-8") as f:
            m = json.load(f)
    except (OSError, ValueError):
        raise CorbeilleError("élément de corbeille illisible") from None
    dest = os.path.normpath(os.path.join(ROOT, m["origin"]))
    if not _inside(dest, data_root) or _inside(dest, folder(data_root)):
        raise CorbeilleError("emplacement d'origine hors des données de l'application")
    if os.path.exists(dest):
        raise CorbeilleError(f"{m['origin']} existe déjà : restauration refusée pour ne rien écraser")
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    try:
        shutil.move(os.path.join(item, "contenu"), dest)
    except OSError as e:
        raise CorbeilleError(f"restauration impossible ({e.strerror or e})") from None
    if m.get("kind") == "psg" and m.get("list_entry") and list_file:
        lst = []
        if os.path.exists(list_file):
            with open(list_file, encoding="utf-8") as f:
                lst = json.load(f)
        if not any(x.get("config") == m["list_entry"].get("config") for x in lst):
            lst.append(m["list_entry"])
            with open(list_file, "w", encoding="utf-8") as f:
                json.dump(lst, f, ensure_ascii=False, indent=1)
    shutil.rmtree(item)                            # ne reste que corbeille.json : l'élément est rendu
    return {"kind": m.get("kind"), "name": m.get("name"), "origin": m["origin"]}
