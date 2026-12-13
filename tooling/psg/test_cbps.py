"""Lot G78 : dossier d'adhésion au CBPS de Bourgogne-Franche-Comté et tableau des parcelles pour un RTG."""
import json
import os
import tempfile
import unittest
import zipfile

import cbps

# règles réduites, de la forme du relevé hors Git (data/reglementaire-lecture-ia/cbps-bfc-2026.json)
REF = {"schema": "cbps-reference@1", "citation": "CBPS BFC 2026", "form_citation": "formulaire",
       "stand_types": [{"id": "FI", "label": "Futaie irrégulière", "fiches": ["3.1", "1.3"]},
                       {"id": "FR", "label": "Futaie régulière", "fiches": ["1.1", "1.2", "1.3"]}],
       "fiches": [{"code": "3.1", "title": "Futaie irrégulière", "page": 8, "rules": ["Rotation de 5 à 12 ans", "25 %"],
                   "max_rate": {"futaie": 25}},
                  {"code": "1.1", "title": "FR naturelle", "page": 6, "rules": ["r1", "r2"],
                   "max_rate": {"amelioration_feuillus": 30, "premiere_intervention": 45}},
                  {"code": "1.2", "title": "FR plantation", "page": 6, "rules": ["r"]},
                  {"code": "1.3", "title": "Conversion FI", "page": 8, "rules": ["r"], "max_rate": {"futaie": 25}}],
       "objectives": ["Production de bois", "Chasse", "Autre"],
       "cuts": ["Coupe rase (et coupe par bandes)", "Coupe définitive", "Coupe jardinatoire (de futaie irrégulière)",
                "Coupe d'amélioration = éclaircie"],
       "works": ["Reboisement = plantation", "Dégagement de semis", "Élagage"],
       "clear_cut": {"max_ha_any": 10, "max_ha_slope_over_30": 2, "max_ha_slope_10_30": 4, "page": 13},
       "diversification": {"min_share": 0.3, "from_ha": 4, "page": 12},
       "limits": [["limite", 12]], "pieces": ["plan de localisation"], "form_notes": ["n1", "n2", "n3", "n4", "n5"],
       "rtg": {"citation": "CNPF BFC", "text": ["RTG"], "coops": ["CFBL", "COFORET"], "annex_example": "exemple"}}


def dossier(**kw):
    d = cbps.blank("Bois test", year=2027)
    d["parcels"] = [{"commune": "Granges", "dept": "71", "section": "A", "numero": "677", "surface_ha": "2,6", "stand_type": "FI",
                     "fiche": "3.1", "natura2000": False}]
    d.update(kw)
    return d


def levels(items):
    return [(x["level"], x["text"]) for x in items]


class ChecksG78(unittest.TestCase):
    def test_complete_dossier_has_no_blocker(self):
        d = dossier(programme=[{"kind": "coupe", "year": "2028", "parcel": "A 677", "nature": "Coupe jardinatoire (de futaie irrégulière)",
                                "assiette_ha": "2,6", "rate": "20"}])
        c = cbps.counts(cbps.check(d, REF))
        self.assertEqual(c["bloquant"], 0)
        self.assertEqual(c["a_verifier"], 0)

    def test_rate_above_written_cap_and_year_outside_engagement(self):
        d = dossier(programme=[{"kind": "coupe", "year": "2040", "parcel": "A 677", "nature": "Coupe jardinatoire (de futaie irrégulière)",
                                "assiette_ha": "1", "rate": "30"}])
        t = levels(cbps.check(d, REF))
        self.assertTrue(any(lv == "bloquant" and "2040 hors des 10 ans" in x for lv, x in t))
        self.assertTrue(any(lv == "a_verifier" and "fiche 3.1 (25 %)" in x for lv, x in t))

    def test_clear_cut_limits_and_reconstitution(self):
        d = dossier(parcels=[{"commune": "G", "section": "B", "numero": "1", "surface_ha": "12", "stand_type": "FR", "fiche": "1.2"}],
                    programme=[{"kind": "coupe", "year": "2028", "parcel": "B 1", "nature": "Coupe rase (et coupe par bandes)", "assiette_ha": "11"},
                               {"kind": "coupe", "year": "2029", "parcel": "B 1", "nature": "Coupe rase (et coupe par bandes)", "assiette_ha": "3"}])
        t = levels(cbps.check(d, REF))
        self.assertTrue(any(lv == "bloquant" and "plafond de 10 ha" in x for lv, x in t))
        self.assertTrue(any(lv == "a_verifier" and "pente à vérifier" in x for lv, x in t))
        self.assertTrue(any("sans travaux de reconstitution" in x for _, x in t))
        d["programme"].append({"kind": "travaux", "year": "2031", "parcel": "B 1", "nature": "Reboisement = plantation", "assiette_ha": "3"})
        t = levels(cbps.check(d, REF))
        self.assertEqual(sum("sans travaux de reconstitution" in x for _, x in t), 0)     # 2031 : dans les 5 ans des deux coupes
        self.assertTrue(any("diversification" in x for _, x in t))

    def test_missing_fiche_natura_and_wood_objective(self):
        d = dossier(objectives=["Chasse"])
        d["parcels"][0].update(fiche="", natura2000=True)
        t = levels(cbps.check(d, REF))
        self.assertTrue(any(lv == "bloquant" and "fiche du CBPS à choisir" in x for lv, x in t))
        self.assertTrue(any("charte Natura 2000" in x for _, x in t))
        self.assertTrue(any("Production de bois" in x for _, x in t))
        d["parcels"][0]["fiche"] = "1.1"
        self.assertTrue(any("n'est pas parmi celles" in x for _, x in levels(cbps.check(d, REF))))

    def test_without_reference_not_evaluable(self):
        self.assertIn("non évaluables", cbps.check(dossier(), None)[0]["text"])

    def test_rtg_needs_option_and_org(self):
        d = dossier(kind="rtg")
        t = levels(cbps.check(d, REF))
        self.assertTrue(any("option sylvicole du RTG" in x for _, x in t))
        self.assertTrue(any("CFBL, COFORET" in x for _, x in t))
        self.assertFalse(any("fiche du CBPS" in x for _, x in t))


class StorageAndWordG78(unittest.TestCase):
    def test_versions_and_word(self):
        with tempfile.TemporaryDirectory() as tmp:
            d = dossier()
            ident = cbps.create(tmp, d)
            self.assertEqual(ident, "bois-test")
            d["notes"] = "deuxième"
            self.assertEqual(cbps.save(tmp, ident, d), 2)
            self.assertTrue(os.path.isfile(os.path.join(tmp, "cbps", ident, "dossier_v1.json")))
            self.assertEqual(cbps.load(tmp, ident)[0]["notes"], "deuxième")
            self.assertEqual(cbps.listing(tmp)[0]["area"], 2.6)
            self.assertEqual(cbps.create(tmp, d), "bois-test-2")
            r = cbps.word(tmp, ident, REF)
            xml = zipfile.ZipFile(r["out"]).read("word/document.xml").decode("utf-8")
            for s in ("Demande d'adhésion au Code des bonnes pratiques sylvicoles", "3° Parcelles cadastrales concernées",
                      "Futaie irrégulière ; fiche 3.1", "☒ Production de bois", "NOTES POUR LE RÉDACTEUR"):
                self.assertIn(s, xml)
            d["kind"] = "rtg"
            ident2 = cbps.create(tmp, dict(d, name="Bois rtg"))
            xml = zipfile.ZipFile(cbps.word(tmp, ident2, REF)["out"]).read("word/document.xml").decode("utf-8")
            self.assertIn("Option sylvicole du RTG", xml)
            with self.assertRaises(cbps.DossierError):
                cbps.load(tmp, "../x")

    def test_parcels_from_psg_reconstruction(self):
        rec = {"cadastral": [{"commune_name": "Granges", "insee_code": "71225", "section": "A", "number": "677",
                              "area_cadastral_m2": 26000, "area_wooded_declared_ha": 2.5}],
               "units": [{"cadastral": "A 677, A 682", "stand_type_label": "futaie irrégulière de chênes"}]}
        p = cbps.parcels_from_recon(rec)[0]
        self.assertEqual((p["commune"], p["dept"], p["section"], p["numero"], p["surface_ha"]), ("Granges", "71", "A", "677", "2,5"))
        self.assertEqual(p["commentaire"], "futaie irrégulière de chênes")

    def test_validate_rejects_bad_rows(self):
        with self.assertRaises(cbps.DossierError):
            cbps.validate(dossier(programme=[{"kind": "autre"}]))
        with self.assertRaises(cbps.DossierError):
            cbps.validate(dict(dossier(), name=" "))


if __name__ == "__main__":
    unittest.main()
