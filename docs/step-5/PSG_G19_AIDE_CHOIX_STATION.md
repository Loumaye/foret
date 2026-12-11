# PSG-G19 — Aide au choix de la station dans le « Relevé de terrain » (2026-12-11, soirée)

Demande de François (« oui on utilise ces données pour aider à choisir la station »), maquette montrée sur une copie de la
fiche puis acceptée (« vasy »). Exécution **locale**, PAS une validation Docker. L'application ne propose aucune station :
c'est François qui choisit. Le module flore reste loin d'être terminé.

## 1. Ce que montre l'écran (carte « Aide au choix de la station », sous les espèces notées)

- **Groupes indicateurs** (4e de couverture du guide de l'Autunois et du Pays d'Uchon, lecture IA non vérifiée) : pour
  chacun des 11 groupes, nombre d'espèces notées sur le nombre du groupe, noms et abondances ; en gras, les espèces que
  le guide dit les plus caractéristiques. Aucun seuil (le guide n'en donne pas), aucun score.
- **Questions de la clé** pour l'unité (pré-diagnostic à distance G13, lecture IA non vérifiée) : chaque espèce citée dans
  une question est marquée en vert si elle est notée à la date du relevé, avec son abondance. Rapprochement prudent :
  nom de la liste de référence ou de la liste à cocher, le plus long l'emporte, et seulement en début de question ou
  après une ponctuation, « et », « ou », « avec » (« oxalide petite oseille » ne donne pas la petite oseille). Un nom
  écrit autrement que dans la liste (oxalide, parisette, leucobryum) n'est pas marqué.
- **Station retenue** : liste des unités du guide chargé (Morvan 2015, par analogie ; DC3-01 ouvert), avec les unités
  probables et possibles du pré-diagnostic. Même champ que la rubrique 5.5 de l'écran Rubriques (feuille Stations).
- L'ancienne carte « À observer pour la clé du guide » est remplacée par cette carte (mêmes questions, toutes cette fois,
  y compris celles de sol).

## 2. Code

- `tooling/psg/saisie.py` : `state()["flore"]["prediag"]` = par unité, unités possibles, probables, priorité et
  observations du pré-diagnostic, telles qu'écrites.
- `tooling/psg/saisie.html` : fonctions `relNoted`, `relNameIndex`, `relNamesIn`, `stationAid`.
- `tooling/psg/test_saisie.py` : contrôle des données `prediag`.

## 3. Vérifications (locales)

- Tests `tooling/psg` : 104/104.
- Essai sur copie (unité 2-T3, relevé fictif de 8 espèces, rien enregistré) : 3/8 au groupe « stations acides », 2/6 au
  groupe « peu acides » ; questions de la clé marquées comme attendu ; aucune erreur de console.

## 4. Reste ouvert

- Choix du guide applicable aux Combes (DC3-01) ; relecture des groupes de l'Autunois et du guide du Morvan.
- Relevés réels au printemps ; choix des stations par François.

Preuves : [evidence/local-psg-g19-2026-12-11/](evidence/local-psg-g19-2026-12-11/README.md).
