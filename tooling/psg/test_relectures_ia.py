"""Lot G157 : relectures IA à l'aveugle du relevé du guide, montrées dans l'écran de relecture. Ce sont d'autres lectures IA,
pas des vérifications : elles ne cochent rien, ne comptent pas dans les éléments relus, et ne sont montrées que si elles
portent sur le relevé et la clé tels qu'ils sont aujourd'hui. Un fichier de relectures abîmé ne ferme jamais l'écran."""
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
import types
import unittest

import saisie

FORME = "Le fichier des relectures IA n'a pas la forme attendue : rien n'en est montré."
ILLISIBLE = "Le fichier des relectures IA est illisible : rien n'en est montré."
AUTRE = "Le relevé ou la clé ont changé depuis les relectures IA : elles ne sont pas montrées."


def sha(path: str) -> str:
    with open(path, "rb") as fh:
        return hashlib.sha256(fh.read()).hexdigest()


def load(path: str):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def dump(obj, path: str) -> None:
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(obj, fh, ensure_ascii=False, indent=1)


def write(path: str, raw: str) -> None:
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(raw)


def page_text() -> str:
    with open(saisie.PAGE, encoding="utf-8") as fh:
        return fh.read()


def sent(obj) -> dict:
    """La réponse telle que le serveur l'envoie (Handler._json) : ce qui ne s'encode pas ferait une erreur 500."""
    return json.loads(json.dumps(obj, ensure_ascii=False).encode("utf-8").decode("utf-8"))


class Base(unittest.TestCase):
    def _sv(self, tmp, key=True):
        """Un relevé d'essai : deux groupes, une question de la clé des niveaux trophiques et, si demandé, une clé des stations."""
        gp = os.path.join(tmp, "g-groupes-indicateurs.json")
        dump({"file": os.path.join(tmp, "absent.pdf"),
              "groups": [{"label": "Groupe un", "printed_page": 43, "description": "espèces d'essai", "other": ["Alisier terminal"], "latin_as_printed": ["Sorbus torminalis"]},
                         {"label": "Groupe deux", "printed_page": 44, "other": ["Lierre"]}],
              "trophic_key": {"steps": [{"id": "Q1", "text": "au moins une", "yes": "R_A", "no": "Q2"}], "results": {"R_A": "ACIDE"}, "groups": {}}}, gp)
        kp = gp.replace("-groupes-indicateurs.json", "-cle-stations.json")
        if key:
            dump({"entry": "S1", "steps": [{"id": "S1", "series": "Série 1 (p. 49)", "text": "roche à moins de 60 cm", "yes": "T1", "no": "NONE"}],
                  "types": {"T1": {"code": "1140", "page": "p. 129"}}, "lists": {}}, kp)
        se = types.SimpleNamespace(form=os.path.join(tmp, "fiche_v1.xlsx"), build_args={"--groupes-indicateurs": gp}, units=[{"code": "1-T1"}], flora=[], flore=None)
        return types.SimpleNamespace(session=se), gp, kp

    def _side(self, gp, kp, **over):
        """Le fichier des relectures IA, à côté du relevé, avec les empreintes du relevé et de la clé du moment."""
        d = {"schema": "psg-relectures-ia@2", "of": os.path.basename(gp), "of_sha256": sha(gp), "key_sha256": sha(kp) if os.path.exists(kp) else None,
             "verified_by_user": False, "read_at": "2026-12-30", "outside_items": "Hors des éléments : rien d'autre.",
             "items": {"GR1": {"verdict": "differ", "points": [{"where": "ligne 1, nom français", "first": "Alisier terminal", "book": "Alisier torminal", "nature": "faute", "note": "Les relectures lisent « torminal »."}],
                               "checks": [{"kind": "confirme", "text": "Une fiche est lue elle aussi avec ce mot."}]},
                       "GR2": {"verdict": "same"},
                       "CK_S1": {"verdict": "same", "checks": [{"kind": "doute", "text": "« 60 cm » : chiffre peu net."}, {"kind": "livre", "text": "La clé renvoie à une photo."}]},
                       "XX9": {"verdict": "differ", "points": [{"where": "x", "first": "a", "book": "b", "nature": "faute", "note": ""}]}}}
        d.update(over)
        p = gp.replace(".json", ".relectures-ia.json")
        dump(d, p)
        return p


class LectureTests(Base):
    def test_absent_rien_n_est_montre(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv, gp, kp = self._sv(tmp)
            r = saisie.relecture_get(sv)
            self.assertEqual(r["second"], {"available": False, "reason": ""})      # pas de fichier : ni message, ni compte
            self.assertEqual([x["id"] for x in r["items"]], ["GR1", "GR2", "TK_Q1", "CK_S1"])
            self.assertNotIn("second", saisie.relecture_get(sv, second=False))      # l'état de la flore ne les demande pas

    def test_montre_element_par_element(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv, gp, kp = self._sv(tmp)
            self._side(gp, kp)
            s2 = sent(saisie.relecture_get(sv))["second"]
            self.assertTrue(s2["available"])
            self.assertEqual(sorted(s2["items"]), ["CK_S1", "GR1", "GR2"])           # l'identifiant inconnu (XX9) n'est pas repris
            self.assertEqual(s2["items"]["GR1"]["verdict"], "differ")
            self.assertEqual(s2["items"]["GR1"]["points"][0], {"where": "ligne 1, nom français", "first": "Alisier terminal", "book": "Alisier torminal",
                                                               "nature": "faute", "note": "Les relectures lisent « torminal »."})
            self.assertEqual(s2["items"]["GR1"]["checks"], [{"kind": "confirme", "text": "Une fiche est lue elle aussi avec ce mot."}])
            self.assertEqual(s2["items"]["GR2"], {"verdict": "same", "points": [], "checks": []})
            self.assertEqual([c["kind"] for c in s2["items"]["CK_S1"]["checks"]], ["doute", "livre"])
            # TK_Q1 n'est pas dans le fichier : il n'est pas donné pour comparé
            self.assertEqual(s2["counts"], {"total": 4, "read": 3, "same": 2, "differ": 1, "unclear": 0, "faute": 1, "doute": 1, "livre": 1, "corrige": 0})
            self.assertEqual((s2["read_at"], s2["outside"]), ("2026-12-30", "Hors des éléments : rien d'autre."))

    def test_sans_ecart_seulement_si_le_fichier_le_dit(self) -> None:
        """« Sans écart » demande que le fichier le dise et ne donne aucun point. Ce qui n'est pas compris est dit tel, jamais pris pour un accord."""
        with tempfile.TemporaryDirectory() as tmp:
            sv, gp, kp = self._sv(tmp)
            self._side(gp, kp, read_at="30 décembre", items={
                # « differ » dont aucun point n'est lisible (nature inconnue, point vide, texte, nature d'un autre type)
                "GR1": {"verdict": "differ", "points": [{"where": "x", "first": "a", "book": "b", "nature": "vérifié par l'IA"}, {"nature": "faute"}, "texte", {"where": "y", "first": "a", "book": "b", "nature": ["faute"]}]},
                # « same » qui porte pourtant un point : c'est le point qui compte
                "GR2": {"verdict": "same", "points": [{"where": "titre", "first": "Groupe deux", "book": "Groupe 2", "nature": "tournure", "note": 7}],
                        "checks": [{"kind": "validé", "text": "x"}, {"kind": "doute", "text": "   "}, {"kind": "doute", "text": "peu net"}, 3]},
                "TK_Q1": "x", "CK_S1": {"points": 7, "checks": 7}})
            s2 = sent(saisie.relecture_get(sv))["second"]
            self.assertEqual(s2["items"]["GR1"], {"verdict": "unclear", "points": [], "checks": []})
            self.assertEqual(s2["items"]["GR2"]["verdict"], "differ")
            self.assertEqual(s2["items"]["GR2"]["points"], [{"where": "titre", "first": "Groupe deux", "book": "Groupe 2", "nature": "tournure", "note": ""}])
            self.assertEqual(s2["items"]["GR2"]["checks"], [{"kind": "doute", "text": "peu net"}])
            self.assertNotIn("TK_Q1", s2["items"])                                   # un élément qui n'est pas un objet n'est pas repris
            self.assertEqual(s2["items"]["CK_S1"], {"verdict": "unclear", "points": [], "checks": []})   # ni verdict, ni liste : pas un accord
            self.assertEqual(s2["counts"], {"total": 4, "read": 3, "same": 0, "differ": 1, "unclear": 2, "faute": 0, "doute": 1, "livre": 0, "corrige": 0})
            self._side(gp, kp, items={"GR1": {"verdict": "same", "checks": [{"kind": "corrige", "text": "Le relevé d'origine écrivait « a »."}]}})
            self.assertEqual(saisie.relecture_get(sv)["second"]["counts"]["corrige"], 1)   # une faute corrigée par l'assistant se compte à part
            self.assertEqual(s2["read_at"], "")                                      # une date qui n'en est pas une n'est pas affichée
            for verdict, shown in (("same", "same"), ("differ", "unclear"), ("SAME", "unclear"), (None, "unclear"), (True, "unclear")):
                self._side(gp, kp, items={"GR1": {"verdict": verdict}, "GR2": {"verdict": verdict, "points": []}})
                it = saisie.relecture_get(sv)["second"]["items"]
                self.assertEqual((it["GR1"]["verdict"], it["GR2"]["verdict"]), (shown, shown), verdict)
            for day, shown in (("2026-99-99", ""), ("٢٠٢٦-١٢-٣٠", ""), ("2026-12-31", "2026-12-31"), (20261230, "")):
                self._side(gp, kp, read_at=day)
                self.assertEqual(saisie.relecture_get(sv)["second"]["read_at"], shown, day)

    def test_textes_trop_longs_coupes_et_signales(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv, gp, kp = self._sv(tmp)
            self._side(gp, kp, outside_items="o" * 5000, items={"GR1": {
                "points": [{"where": "w" * 500, "first": "a" * 5000, "book": "b" * 5000, "nature": "ajout", "note": "n" * 5000}] * 50,
                "checks": [{"kind": "livre", "text": "t" * 5000}] * 50}})
            s2 = sent(saisie.relecture_get(sv))["second"]
            it = s2["items"]["GR1"]
            p, c = it["points"][0], it["checks"][0]
            self.assertEqual((len(it["points"]), len(it["checks"])), (20, 20))
            self.assertEqual((len(p["where"]), len(p["first"]), len(p["book"]), len(p["note"]), len(c["text"]), len(s2["outside"])), (80, 700, 700, 700, 900, 600))
            for cut in (p["where"], p["first"], p["book"], p["note"], c["text"], s2["outside"]):
                self.assertTrue(cut.endswith("…"))                                  # la coupe se voit
            self._side(gp, kp, items={"GR1": {"verdict": "differ", "points": [{"where": "w" * 80, "first": "a" * 700, "book": "b", "nature": "ajout", "note": "court"}]}})
            p = saisie.relecture_get(sv)["second"]["items"]["GR1"]["points"][0]
            self.assertEqual((p["where"], p["first"], p["note"]), ("w" * 80, "a" * 700, "court"))   # à la limite : rien n'est coupé

    def test_perime_ou_inattendu_rien_n_est_montre(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv, gp, kp = self._sv(tmp)
            side = self._side(gp, kp)
            self.assertTrue(saisie.relecture_get(sv)["second"]["available"])
            # le relevé change après les relectures
            g = load(gp); g["groups"][0]["other"] = ["Alisier torminal"]; dump(g, gp)
            self.assertEqual(saisie.relecture_get(sv)["second"], {"available": False, "reason": AUTRE})
            self._side(gp, kp)                                                      # refait sur le relevé du moment
            self.assertTrue(saisie.relecture_get(sv)["second"]["available"])
            # la clé change après les relectures
            k = load(kp); k["steps"][0]["text"] = "roche à moins de 80 cm"; dump(k, kp)
            self.assertEqual(saisie.relecture_get(sv)["second"], {"available": False, "reason": AUTRE})
            for over in ({"key_sha256": "0" * 64}, {"key_sha256": None}, {"of_sha256": None}, {"of_sha256": sha(gp).upper()}, {"of_sha256": [sha(gp)]}):
                self._side(gp, kp, **over)
                self.assertEqual(saisie.relecture_get(sv)["second"], {"available": False, "reason": AUTRE}, over)
            # formes inattendues : jamais montrées, et l'écran de relecture s'ouvre quand même
            for over in ({"schema": "psg-deuxieme-lecture-ia@1"}, {"verified_by_user": True}, {"verified_by_user": None}, {"verified_by_user": 0},
                         {"verified_by_user": "false"}, {"items": []}, {"items": None}):
                self._side(gp, kp, **over)
                r = saisie.relecture_get(sv)
                self.assertEqual(r["second"], {"available": False, "reason": FORME}, over)
                self.assertEqual(len(r["items"]), 4)
            for raw, why in (("[1, 2]", FORME), ("null", FORME), ("{pas du json", ILLISIBLE), ("", ILLISIBLE), ("\ufeff{}", ILLISIBLE)):
                write(side, raw)
                r = saisie.relecture_get(sv)
                self.assertEqual(r["second"], {"available": False, "reason": why}, raw)
                self.assertEqual(len(r["items"]), 4)
            for reason in (saisie.RLX2_UNREADABLE, saisie.RLX2_SHAPE, saisie.RLX2_STALE):
                self.assertNotIn("—", reason)
            self.assertEqual((saisie.RLX2_UNREADABLE, saisie.RLX2_SHAPE, saisie.RLX2_STALE), (ILLISIBLE, FORME, AUTRE))

    def test_cle_des_stations_absente_ou_disparue(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv, gp, kp = self._sv(tmp, key=False)
            self._side(gp, kp)                                                      # relectures faites sans clé, et pas de clé aujourd'hui
            s2 = saisie.relecture_get(sv)["second"]
            self.assertTrue(s2["available"])
            self.assertEqual(sorted(s2["items"]), ["GR1", "GR2"])                    # CK_S1 n'existe pas sans la clé
            self.assertEqual(s2["counts"]["total"], 3)
            self._side(gp, kp, key_sha256="0" * 64)                                 # relectures faites avec une clé qui n'est plus là
            self.assertEqual(saisie.relecture_get(sv)["second"], {"available": False, "reason": AUTRE})
        with tempfile.TemporaryDirectory() as tmp:
            sv, gp, kp = self._sv(tmp)
            self._side(gp, kp)
            os.replace(kp, kp + ".ailleurs")                                        # la clé disparaît après les relectures
            r = saisie.relecture_get(sv)
            self.assertEqual(r["second"], {"available": False, "reason": AUTRE})
            self.assertEqual([x["id"] for x in r["items"]], ["GR1", "GR2", "TK_Q1"])

    def test_fichier_abime_ou_hostile_l_ecran_s_ouvre(self) -> None:
        """Rien de ce que contient le fichier voisin ne doit donner une erreur 500 ni fermer l'écran de relecture ou l'état de la flore."""
        with tempfile.TemporaryDirectory() as tmp:
            sv, gp, kp = self._sv(tmp)
            side = self._side(gp, kp)
            # un demi-caractère isolé, écrit en échappement JSON, dans chaque texte repris : la réponse doit rester envoyable
            d = load(side)
            d["outside_items"] = "dehors @@ud800"
            d["items"]["GR1"] = {"verdict": "differ", "points": [{"where": "w@@udfff", "first": "a@@ud800", "book": "<b>b</b>@@ud83d", "nature": "faute", "note": "n@@ude00 <script>x</script>"}],
                                 "checks": [{"kind": "doute", "text": "t@@ud800 <img src=x onerror=alert(1)>"}]}
            write(side, json.dumps(d, ensure_ascii=False).replace("@@", "\\"))
            self.assertEqual(open(side, encoding="utf-8").read().count("\\ud800"), 3)
            self.assertEqual(load(side)["outside_items"], "dehors \ud800")          # le fichier porte bien un demi-caractère isolé
            s2 = sent(saisie.relecture_get(sv))["second"]
            self.assertTrue(s2["available"])
            p = s2["items"]["GR1"]["points"][0]
            self.assertEqual((p["where"], p["first"], p["book"], p["note"]), ("w", "a", "<b>b</b>", "n <script>x</script>"))   # balises gardées comme du texte
            self.assertEqual((s2["items"]["GR1"]["checks"][0]["text"], s2["outside"]), ("t <img src=x onerror=alert(1)>", "dehors"))
            # un JSON très imbriqué : ni la relecture ni l'état de la flore ne tombent
            write(side, '{"schema": "psg-relectures-ia@2", "x": ' + "[" * 200000 + "]" * 200000 + "}")
            r = sent(saisie.relecture_get(sv))
            self.assertEqual((r["second"], len(r["items"])), ({"available": False, "reason": ILLISIBLE}, 4))
            self.assertEqual(saisie.flore_etat_get(sv, {})["review"]["total"], 4)
            src = saisie._rlx_sources(sv)                                            # et la lecture elle-même le dit illisible, sans s'en remettre au filet
            self.assertEqual(saisie._rlx_second(src, saisie._rlx_items(src)), {"available": False, "reason": ILLISIBLE})
            # un fichier voisin qui ne s'ouvre pas (c'est un dossier)
            os.remove(side)
            os.mkdir(side)
            self.assertEqual(saisie.relecture_get(sv)["second"], {"available": False, "reason": ILLISIBLE})
            os.rmdir(side)
            # une panne imprévue dans la lecture des relectures ne ferme pas l'écran
            real, seen = saisie._rlx_second, []

            def boom(*a):
                seen.append(1)
                raise RuntimeError("imprévu")
            try:
                saisie._rlx_second = boom
                r = saisie.relecture_get(sv)
                self.assertEqual(seen, [1])
                self.assertEqual(saisie.flore_etat_get(sv, {})["review"]["total"], 4)
                self.assertEqual(seen, [1])                                          # l'état de la flore ne lit pas les relectures IA
            finally:
                saisie._rlx_second = real
            self.assertEqual((r["second"], len(r["items"])), ({"available": False, "reason": ILLISIBLE}, 4))

    def test_nom_du_fichier_voisin(self) -> None:
        """Seule la fin du nom change : un dossier dont le nom contient « .json » ne détourne pas la recherche."""
        with tempfile.TemporaryDirectory() as tmp:
            sub = os.path.join(tmp, "guides.json.d")
            os.mkdir(sub)
            sv, gp, kp = self._sv(sub)
            d = {"schema": "psg-relectures-ia@2", "of_sha256": sha(gp), "key_sha256": sha(kp), "verified_by_user": False, "items": {"GR2": {"verdict": "same"}}}
            dump(d, gp[:-len(".json")] + ".relectures-ia.json")
            s2 = saisie.relecture_get(sv)["second"]
            self.assertEqual((s2["available"], s2["counts"]["same"]), (True, 1))


class JamaisUneCocheTests(Base):
    def test_les_relectures_ia_ne_cochent_rien(self) -> None:
        import flore_etat
        with tempfile.TemporaryDirectory() as tmp:
            sv, gp, kp = self._sv(tmp)
            side = self._side(gp, kp)
            before = (sha(side), sha(gp), sha(kp), sorted(os.listdir(tmp)))
            r = saisie.relecture_get(sv)
            self.assertEqual(r["reviews"], {})                                       # aucune coche n'est née des relectures IA
            self.assertFalse(os.path.exists(gp.replace(".json", ".relecture.json")))  # lire n'écrit rien
            rv = flore_etat.review_state(r)
            self.assertEqual((rv["total"], rv["ok"], rv["todo"]), (4, 0, 4))         # l'état de la flore ne compte que les coches du rédacteur
            st = saisie.flore_etat_get(sv, {})
            self.assertEqual((st["review"]["total"], st["review"]["ok"], st["review"]["todo"]), (4, 0, 4))
            self.assertNotIn("relectures IA", json.dumps(st, ensure_ascii=False))    # et n'en dit rien
            self.assertEqual((sha(side), sha(gp), sha(kp), sorted(os.listdir(tmp))), before)
            # la coche du rédacteur reste la seule chose enregistrée, et le fichier des relectures IA n'est pas touché
            out = saisie.relecture_save(sv, {"reviews": {"GR1": {"status": "corriger", "note": "torminal"}}})
            self.assertEqual(sorted(out["reviews"]), ["GR1"])
            saved = load(gp.replace(".json", ".relecture.json"))
            self.assertEqual(sorted(saved), ["of", "reviews", "schema"])
            self.assertEqual(sorted(saved["reviews"]), ["GR1"])
            self.assertEqual((sha(side), sha(gp), sha(kp)), before[:3])
            r = saisie.relecture_get(sv)
            self.assertEqual((sorted(r["reviews"]), r["second"]["items"]["GR2"]["verdict"]), (["GR1"], "same"))
            for bad in ({"reviews": {"GR1": {"status": "same"}}}, {"reviews": {"GR1": {"status": "differ"}}}, {"second": {"items": {}}}):
                with self.assertRaises(saisie.InputError):
                    saisie.relecture_save(sv, bad)                                   # un verdict de relecture IA n'est pas un état de relecture


# Un faux document, juste assez pour faire tourner h(), rlxOpen, rlxSecond et rlxSave de la page sous node.
NODE_HARNESS = r"""
import fs from "node:fs";
const html = fs.readFileSync(process.argv[2], "utf8");
const cut = (a, b) => { const i = html.indexOf(a), j = html.indexOf(b, i); if (i < 0 || j < 0) throw new Error("extrait introuvable : " + a); return html.slice(i, j); };
const src = cut("function h(tag, attrs, ...kids) {", "async function renewToken()") + cut("let RLX = null, RLX_P = 0", "function renderStn()") + cut("const frDate = ", "const phPl");
class Node {}
class El extends Node { constructor(t) { super(); this.tag = t; this.kids = []; this.attrs = {}; this.className = ""; this.on = {}; }
  append(k) { this.kids.push(k); } setAttribute(k, v) { this.attrs[k] = v; } addEventListener(k, f) { this.on[k] = f; }
  replaceChildren(...k) { this.kids = k; } remove() { removed++; } appendChild(k) { this.kids.push(k); return k; }
  set innerHTML(v) { raw++; } set outerHTML(v) { raw++; } insertAdjacentHTML() { raw++; }
  get text() { return this.kids.map((k) => k.text).join(""); } }
class Txt extends Node { constructor(s) { super(); this.s = s; } get text() { return this.s; } }
let removed = 0, raw = 0; const calls = [], said = [], timers = [];
const body = new El("body");
const document = { createElement: (t) => new El(t), createTextNode: (s) => new Txt(s), body };
const $ = (sel) => sel === "#rlx" ? body.kids.find((k) => k.attrs.id === "rlx") || null : null;
let apiImpl = async () => ({ data: "data:x" });
const api = (path, b) => { calls.push([path, b === undefined ? null : JSON.parse(JSON.stringify(b))]); return apiImpl(path, b); };
const P = new Function("Node", "document", "$", "api", "say", "setTimeout", "clearTimeout", "renderStn", "renderFlo",
  src + "\nreturn { rlxOpen, rlxSecond, rlxSave, set: (v) => { RLX = v; }, get: () => RLX };")(Node, document, $, api, (m, k) => said.push([m, k]), (f) => { timers.push(f); return timers.length; }, () => {}, () => {}, () => {});
const find = (e, f, out = []) => { if (e instanceof El) { if (f(e)) out.push(e); e.kids.forEach((k) => find(k, f, out)); } return out; };
const ov = () => $("#rlx");
const blocks = () => find(ov(), (e) => e.className.startsWith("rlx-2"));
const top = () => find(ov(), (e) => e.className === "rlx-top")[0].kids[0].kids.map((k) => k.text);
const tabs = () => find(ov(), (e) => e.tag === "nav")[0].kids.map((b) => b.kids.map((k) => k.text).join(" | "));
const notes = () => find(ov(), (e) => e.className === "rlx-note" || e.className === "note").map((e) => e.text);
const mini = (second) => { const r = { available: true, pdf: "g.pdf", sha_ok: true, notes: [], reviews: {},
  items: [{ id: "GR1", page: 46, printed: 43, kind: "Groupe", title: "Un", lines: ["a"] }, { id: "GR2", page: 46, printed: 43, kind: "Groupe", title: "Deux", lines: ["b"] },
          { id: "GR3", page: 46, printed: 43, kind: "Groupe", title: "Trois", lines: ["c"] }, { id: "GR4", page: 46, printed: 43, kind: "Groupe", title: "Quatre", lines: ["d"] },
          { id: "CK_S1", page: 53, printed: 50, kind: "Clé", title: "S1", lines: ["e"] }, { id: "CK_S2", page: 53, printed: 50, kind: "Clé", title: "S2", lines: ["f"] }] };
  if (second !== undefined) r.second = second; return r; };
const full = () => ({ available: true, reason: "", read_at: "2026-12-30", outside: "Notes à côté des types : mêmes mots.",
  counts: { total: 6, read: 5, same: 2, differ: 2, unclear: 1, faute: 1, doute: 1, livre: 1, corrige: 1 },
  items: { GR1: { verdict: "differ", points: [{ where: "<b>l.1</b>", first: "<img src=x onerror=alert(1)>", book: "\"><script>alert(2)</script>", nature: "faute", note: "<i>n</i>" },
                                              { where: "", first: "a", book: "", nature: "tournure", note: "" }, { where: "", first: "", book: "b", nature: "ajout", note: "" }],
                  checks: [{ kind: "confirme", text: "<script>x</script>" }] },
           GR2: { verdict: "same", points: [], checks: [{ kind: "corrige", text: "corrigé" }] }, GR3: { verdict: "unclear", points: [], checks: [] },
           CK_S1: { verdict: "same", points: [], checks: [{ kind: "doute", text: "chiffre peu net" }, { kind: "livre", text: "photo" }] },
           CK_S2: { verdict: "differ", points: [{ where: "texte", first: "x", book: "y", nature: "tournure", note: "" }], checks: [] } } });
const out = {};
const run = async (name, f) => { try { out[name] = await f(); } catch (e) { out[name] = { exception: e.constructor.name + " : " + e.message }; } };

await run("plein", async () => { P.set(mini(full())); await P.rlxOpen(46); const b = blocks();
  const r = { top: top(), tabs: tabs(), classes: b.map((e) => e.className), texts: b.map((e) => e.text), notes: notes(),
    tags: [...new Set(b.flatMap((e) => find(e, () => true).map((x) => x.tag)))].sort(), listeners: b.flatMap((e) => find(e, (x) => Object.keys(x.on).length)).length,
    articles: find(ov(), (e) => e.tag === "article").map((e) => e.className) };
  await P.rlxOpen(53); r.classes53 = blocks().map((e) => e.className); r.notes53 = notes(); r.calls = [...new Set(calls.map((c) => c[0]))];
  r.reviews = Object.values(P.get().reviews).filter((x) => x.status).length; r.raw = raw; return r; });
await run("coche", async () => { calls.length = 0; timers.length = 0; P.set(mini(full())); await P.rlxOpen(46);
  apiImpl = async (p, b) => p === "/api/relecture" ? { reviews: b.reviews } : { data: "data:x" };
  find(ov(), (e) => e.tag === "button" && e.className.startsWith("ok"))[0].on.click(); for (const t of timers.splice(0)) await t();
  const posts = calls.filter((c) => c[0] === "/api/relecture" && c[1]).map((c) => c[1]);
  const r = { posts, top: top()[1], articles: find(ov(), (e) => e.tag === "article").map((e) => e.className), said: said.slice() };
  apiImpl = async () => ({ data: "data:x" }); return r; });
for (const [name, second] of [["serveur_ancien", undefined], ["absent", { available: false, reason: "" }], ["perime", { available: false, reason: "RAISON" }],
                              ["sans_items", { available: true }], ["items_vides", { available: true, items: { GR1: {}, GR2: { verdict: "same" } }, counts: {} }]])
  await run(name, async () => { P.set(mini(second)); await P.rlxOpen(46); return { top: top(), tabs: tabs(), blocks: blocks().map((e) => e.text), notes: notes() }; });
console.log(JSON.stringify(out));
"""

CADRE = "Relectures IA à l'aveugle, non vérifiées"
NOTE_IA = ("Les relectures IA à l'aveugle sont d'autres lectures IA du même livre, faites sans voir le relevé. L'assistant les a ensuite comparées au relevé : "
           "les mots entre parenthèses et les remarques sont son avis. Rien de cela n'est une vérification : rien n'est coché et rien ne compte dans les éléments relus. "
           "Seules vos coches comptent.")
SANS_ECART = "Ces relectures lisent les mêmes mots que le relevé (majuscules et ponctuation mises à part)."
PAS_LU = "L'application ne sait pas lire ce que ces relectures disent de cet élément."
HORS = "Les relectures IA n'ont pas porté sur cet élément."


class PageTests(unittest.TestCase):
    def test_textes_et_gardes_de_la_page(self) -> None:
        page = page_text()
        for v in ("lot G157 : relectures IA à l'aveugle", "function rlxSecond(x)", 'const RLX2_T = "' + CADRE + '";', NOTE_IA, SANS_ECART, PAS_LU, HORS,
                  "écart avec le livre d'après ces relectures :", "Elles ne cochent rien.", "rlxSecond(x),", ".rlx-2.faute {", ".rlx-2.voir {"):
            self.assertIn(v, page)
        # tout ce que le lot ajoute à la page : pas de coche, pas d'enregistrement, pas de HTML fabriqué, pas de tiret cadratin
        body = page[page.index("// lot G157 : relectures IA à l'aveugle"):page.index("async function rlxOpen(page)")]
        for forbidden in ("status", "rlxSave", "api(", "RLX.reviews", "onclick", "innerHTML", "—", "vivant", "mort"):
            self.assertNotIn(forbidden, body)
        opened = page[page.index("async function rlxOpen(page)"):page.index("function renderStn()")]
        self.assertNotIn("—", opened)
        self.assertNotIn("innerHTML", opened)
        # le compte « éléments relus » de l'en-tête et des onglets ne vient que des coches du rédacteur
        self.assertIn('const st = (i) => (RLX.reviews[i.id] || {}).status || "";', page)
        self.assertIn("const all = RLX.items.length, done = RLX.items.filter((x) => st(x)).length;", page)
        # natures et genres de remarque : les mêmes des deux côtés ; une relecture IA ne « confirme » pas et ne « vérifie » pas
        for name, values in (("RLX2_NAT", saisie.RLX2_NATURES), ("RLX2_CHK", saisie.RLX2_CHECKS)):
            m = re.search(r"const " + name + r" = \{(.*?)\};", page)
            self.assertEqual(tuple(re.findall(r"(\w+): \"", m.group(1))), values)
            labels = " ".join(re.findall(r": \"([^\"]*)\"", m.group(1))).lower()
            for word in ("confirm", "vérifi", "certain", "sûr"):
                self.assertNotIn(word, labels)
        # la feuille de style : les règles du lot sont avant le repère des écrans refaits
        self.assertLess(page.index(".rlx-2 {"), page.index("lot G155 (30/12), 1re partie"))

    def _node(self) -> dict:
        node = shutil.which("node")
        if not node:
            self.skipTest("node absent : le code de la page n'est pas exécuté ici")
        with tempfile.TemporaryDirectory() as tmp:
            js = os.path.join(tmp, "page.mjs")
            write(js, NODE_HARNESS)
            run = subprocess.run([node, js, saisie.PAGE], capture_output=True, text=True, encoding="utf-8", timeout=120)
        self.assertEqual(run.returncode, 0, run.stderr[-2000:])
        return json.loads(run.stdout)

    def test_la_page_executee(self) -> None:
        """rlxOpen, rlxSecond et rlxSave exécutés sous node avec un faux document : ce qui s'affiche, et surtout ce qui ne se coche pas."""
        out = self._node()
        for name, r in out.items():
            self.assertNotIn("exception", r, name)
        r = out["plein"]
        # en-tête : la ligne des coches ne compte que celles du rédacteur ; la suivante dit ce que lisent les relectures IA
        self.assertTrue(r["top"][1].startswith("0 élément relu sur 6"), r["top"][1])
        self.assertEqual(r["top"][2], "Relectures IA à l'aveugle du 30/12/2026, non vérifiées : 2 éléments sans écart de mots, 2 avec au moins un écart, dont 1 avec une faute du relevé. "
                         "À regarder aussi : 1 élément avec un caractère peu net, 1 avec une remarque sur le livre, 1 où l'assistant a corrigé une faute du relevé. 1 élément que l'application ne sait pas lire. "
                         "1 élément hors de ces relectures. Elles ne cochent rien.")
        # onglets : les coches d'abord (0/4), puis le nombre d'écarts de la page (3 pour le seul GR1) et les éléments à regarder
        self.assertEqual(r["tabs"], ["p. 43 | 0/4 | IA : 3 écarts | IA : 1 à regarder", "p. 50 | 0/2 | IA : 1 écart | IA : 1 à regarder"])
        self.assertEqual(r["classes"], ["rlx-2 faute", "rlx-2 voir", "rlx-2 diff", "rlx-2"])
        self.assertEqual(r["classes53"], ["rlx-2 voir", "rlx-2 diff"])
        self.assertEqual(r["texts"][0], CADRE + "3 écarts avec le livre d'après ces relectures :"
                         "<b>l.1</b> : le relevé écrit « <img src=x onerror=alert(1)> », le livre « \"><script>alert(2)</script> » (faute du relevé). <i>n</i>"
                         "le relevé écrit « a » (tournure réécrite par le relevé)le livre écrit « b » (mot ajouté par le relevé)"
                         "Retrouvé ailleurs dans le livre. <script>x</script>")
        self.assertEqual(r["texts"][1:], [CADRE + SANS_ECART + "Faute corrigée par l'assistant dans cette copie du relevé. corrigé", CADRE + PAS_LU, CADRE + HORS])
        # les textes du fichier restent du texte : aucune balise fabriquée, aucun bouton, aucun écouteur dans les blocs IA
        self.assertEqual(r["tags"], ["b", "div", "em", "li", "small", "span", "ul"])
        self.assertEqual((r["listeners"], r["raw"]), (0, 0))
        # rien n'est coché, rien n'est envoyé : seule l'image de la page est demandée
        self.assertEqual((r["reviews"], r["calls"]), (0, ["/api/relecture/page"]))
        self.assertEqual([a.strip() for a in r["articles"]], ["rlx-it"] * 4)                    # aucune carte verte d'après l'IA
        self.assertEqual((len(r["notes"]), r["notes"][-1]), (2, NOTE_IA))
        self.assertEqual((len(r["notes53"]), r["notes53"][-2:]), (3, [NOTE_IA, "Notes à côté des types : mêmes mots."]))
        # une coche du rédacteur : seul l'élément cliqué est coché, et seules les coches partent au serveur
        c = out["coche"]
        self.assertEqual(len(c["posts"]), 1)
        self.assertEqual(list(c["posts"][0]), ["reviews"])
        self.assertEqual({k: v["status"] for k, v in c["posts"][0]["reviews"].items() if v["status"]}, {"GR1": "ok"})
        self.assertTrue(c["top"].startswith("1 élément relu sur 6"), c["top"])
        self.assertEqual([a.strip() for a in c["articles"]], ["rlx-it ok", "rlx-it", "rlx-it", "rlx-it"])
        self.assertEqual(c["said"], [])
        # sans relectures (serveur plus ancien, fichier absent, fichier périmé) : l'écran s'ouvre comme avant
        for name in ("serveur_ancien", "absent", "perime"):
            r = out[name]
            self.assertEqual((len(r["top"]), r["tabs"], r["blocks"]), (2, ["p. 43 | 0/4", "p. 50 | 0/2"], []), name)
            self.assertTrue(r["top"][1].startswith("0 élément relu sur 6"), name)
        self.assertEqual((len(out["absent"]["notes"]), len(out["serveur_ancien"]["notes"])), (1, 1))
        self.assertEqual((len(out["perime"]["notes"]), out["perime"]["notes"].count("RAISON")), (2, 1))   # la raison est dite, une fois
        # une réponse incomplète ne fait pas tomber l'écran, et ne donne jamais un accord
        self.assertEqual(out["sans_items"]["blocks"], [CADRE + HORS] * 4)
        self.assertEqual(out["items_vides"]["blocks"][:2], [CADRE + PAS_LU, CADRE + SANS_ECART])
        for name in ("sans_items", "items_vides"):
            for word in ("NaN", "undefined", "null"):
                self.assertNotIn(word, " ".join(out[name]["top"]), name)


if __name__ == "__main__":
    unittest.main()
