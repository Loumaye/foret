# 5D-N5 — Relevés visuels des fiches essences du Guide du sylviculteur en Morvan (nuit du 11/12/2026)

## Décision

Les Combes relèvent du guide des stations du Morvan (décision DC3-01). Le lot `fr-web-cnpf-essences-bfc-fiches` contient
les fiches essences du « Guide du sylviculteur en Morvan » (CRPF de Bourgogne), sans couche texte (scans). Seules les
fiches chêne sessile et chêne rouge avaient déjà un relevé (copies remises par l'utilisateur). Sept autres fiches sont
relevées ici, **par lecture visuelle de l'assistant** (`reading: VISUAL`, `text_layer: scan`) : la machine ne peut pas
vérifier la transcription ; elle reste à relire. **UNREVIEWED, activation NONE.** Aucune valeur n'est appliquée aux
Combes, aucune unité des Combes n'est rattachée à une unité stationnelle, et aucune espèce n'est déduite pour les
groupes d'essences des Combes.

## Relevés

| Fichier (`sources/corpus/inventory/`) | Fiche | Énoncés |
|---|---|---|
| `fr-web-bfc-aulne-glutineux-morvan.statements.json` | L'aulne glutineux | 15 |
| `fr-web-bfc-bouleau-morvan.statements.json` | Le bouleau | 13 |
| `fr-web-bfc-chataignier-morvan.statements.json` | Le châtaignier | 21 |
| `fr-web-bfc-erable-sycomore-morvan.statements.json` | L'érable sycomore | 9 |
| `fr-web-bfc-frene-commun-morvan.statements.json` | Le frêne commun | 9 |
| `fr-web-bfc-hetre-morvan.statements.json` | Le hêtre | 13 |
| `fr-web-bfc-saule-marsault-morvan.statements.json` | Le saule marsault (arbustes méconnus, 2008) | 4 |

Contenu : accroissements sur la circonférence et âges/diamètres de récolte, densités de plantation, nombres d'arbres
d'avenir, taux et rotations d'éclaircie, conditions de sol et de climat, et les unités stationnelles du guide simplifié
du Morvan citées pour chaque essence. Les tableaux « Exemple de conduite d'un peuplement » (bouleau, châtaignier) sont
relevés ligne par ligne, avec une ambiguïté qui rappelle qu'ils sont donnés comme exemple. Les conditions d'altitude
écrites (hêtre « supérieure à 500 m », érable « au-dessus de 600 m », châtaignier « inférieur à 700 m ») sont relevées
sans comparaison avec l'altitude des Combes. Les volumes de lots de vente sont relevés ; aucun prix (il n'y en a pas
dans ces fiches). La fiche frêne ne traite pas de la chalarose.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n5-2026-12-11/controles-locaux.txt`](evidence/local-5d-n5-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les sept relevés (49/49) ; auto-contrôle 18/18 sur chacun. B05 ne peut pas vérifier un extrait
VISUAL : seules la forme, la page déclarée et la cohérence des valeurs avec l'extrait sont contrôlées. Non exécuté
dans `run-5da` (N1-Q4).
