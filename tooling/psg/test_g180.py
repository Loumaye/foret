"""Lot G180 : essai de bout en bout du RTG et du CBPS sur une copie jetable (01/01/2027), défauts corrigés."""
import os
import tempfile
import unittest
import zipfile

import cbps
from test_cbps import REF, dossier

HERE = os.path.dirname(os.path.abspath(__file__))
FORM = os.path.join(HERE, "..", "..", "data", "corpus", "fr-bfc-cbps-2026", "cbps_formulaire_2023-04.pdf")


def docx_text(path: str) -> str:
    return zipfile.ZipFile(path).read("word/document.xml").decode("utf-8")


class NaturaTests(unittest.TestCase):
    """Un site Natura 2000 trouvé par le PSG (enjeux.json) coche la case de la parcelle : sans charte ou contrat Natura 2000,
    l'adhésion au CBPS ne vaut pas garantie de gestion durable (CBPS BFC 2026, page 2)."""

    def recon(self):
        return {"cadastral": [{"section": "A", "number": "677", "forest_parcels": "1"}], "units": []}

    def test_case_cochee(self) -> None:
        d = dossier()
        d["parcels"][0]["insee"] = "71225"
        enjeux = {"zones": [{"kind": "natura-habitat", "parcels": ["71225-0A-0677"]},
                            {"kind": "znieff1", "parcels": ["71225-0A-0999"]}]}
        got = cbps.from_psg(d, self.recon(), [], {}, REF, enjeux)
        self.assertTrue(d["parcels"][0]["natura2000"])
        self.assertEqual(got["natura"], 1)
        self.assertTrue(any("Natura 2000" in x["text"] for x in cbps.check(d, REF)))

    def test_rien_sans_site(self) -> None:
        d = dossier()
        d["parcels"][0]["insee"] = "71225"
        got = cbps.from_psg(d, self.recon(), [], {}, REF, {"zones": [{"kind": "znieff2", "parcels": ["71225-0A-0677"]}]})
        self.assertFalse(d["parcels"][0]["natura2000"])
        self.assertEqual(got["natura"], 0)
        d["parcels"][0]["natura2000"] = True                  # une case cochée à la main n'est jamais décochée
        cbps.from_psg(d, self.recon(), [], {}, REF, None)
        self.assertTrue(d["parcels"][0]["natura2000"])

    def test_code(self) -> None:
        self.assertEqual(cbps.parcel_code({"insee": "71225", "section": "a", "numero": "82"}), "71225-0A-0082")
        self.assertEqual(cbps.parcel_code({"insee": "71225", "section": "AB", "numero": "1234"}), "71225-AB-1234")
        self.assertEqual(cbps.parcel_code({"section": "A", "numero": "82"}), "")


class RtgTests(unittest.TestCase):
    def rtg(self):
        d = dossier(kind="rtg", rtg_org="COFORET")
        d["parcels"][0].update(surface_ha="0,4", option_rtg="option 1")
        return d

    def test_pas_de_note_du_formulaire_cbps(self) -> None:
        texts = [x["text"] for x in cbps.check(self.rtg(), REF)]
        self.assertFalse(any("note 2 du formulaire" in t for t in texts), texts)
        d = dossier()
        d["parcels"][0]["surface_ha"] = "0,4"
        self.assertTrue(any("note 2 du formulaire" in x["text"] for x in cbps.check(d, REF)))

    def test_word_sans_pieces_inventees(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out = os.path.join(tmp, "rtg.docx")
            cbps.build_docx(self.rtg(), REF, out)
            xml = docx_text(out)
        self.assertNotIn("matrice cadastrale", xml)
        self.assertIn("celles que demande la coopérative ou l'expert", xml)
        self.assertIn("ne contrôle pas le respect du RTG", xml)
        self.assertNotIn("règles écrites du CBPS", xml)


class CbpsWordTests(unittest.TestCase):
    def test_assiette_comme_la_parcelle(self) -> None:
        d = dossier(programme=[{"kind": "coupe", "year": "2028", "parcel": "A 677", "nature": "Coupe d'amélioration = éclaircie",
                                "assiette_ha": "2,5966", "rate": "20"},
                               {"kind": "travaux", "year": "2029", "parcel": "A 677", "nature": "Élagage", "assiette_ha": "2,5966"}])
        d["parcels"][0]["surface_ha"] = "2,598"
        with tempfile.TemporaryDirectory() as tmp:
            out = os.path.join(tmp, "c.docx")
            cbps.build_docx(d, REF, out)
            xml = docx_text(out)
        self.assertEqual(xml.count("2,5966"), 2)              # et non « 2,60 », plus que la parcelle de 2,598 ha
        self.assertNotIn(">2,60<", xml)


class FormTests(unittest.TestCase):
    def test_libelle_du_type(self) -> None:
        try:
            import pymupdf
        except ImportError:
            self.skipTest("pymupdf absent")
        if not os.path.isfile(FORM):
            self.skipTest("formulaire du CNPF absent (data/ hors Git)")
        with tempfile.TemporaryDirectory() as tmp:
            out = os.path.join(tmp, "f.pdf")
            cbps.fill_form(dossier(), FORM, out)
            txt = pymupdf.open(out)[0].get_text()
        self.assertIn("Futaie irrégulière, fiche 3.1", txt)
        self.assertNotIn("FI fiche", txt)


if __name__ == "__main__":
    unittest.main()
