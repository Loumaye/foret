# 5D-A2 ter — Inventaire documentaire des guides CNPF, lot 1 : cèdre, chêne rouge, châtaignier

Date : 2026-12-09. **Statut : commité (`5869dcd`) ; contrôles locaux PASS dans le conteneur (run-5da, run-5b, run-4d, voir `evidence/local-5da-a2ter-lot1-2026-12-09/`) ; **validé sous Docker par François le 2026-12-09** (run-5da PASS, run-5b 290/290, voir `evidence/docker-5da-a2ter-lot1-2026-12-09/`).**

## 1. Décision et point de départ

- Suite de l'étape B du cadrage 5D-A1 bis : après le hêtre (5D-A2 bis, validé sous Docker le 2026-12-09), François
  a demandé le 2026-12-09 d'inventorier les 15 autres guides CNPF, **guide par guide, une campagne Docker par lot**.
- Découpage proposé par l'assistant (réversible) : lot 1 = cèdre (5 p.), chêne rouge (10 p.), châtaignier (16 p.) ;
  lot 2 = feuillus précieux, pin sylvestre, pins noirs ; lot 3 = les neuf guides courts restants.
- Fichiers : les trois lots `fr-cnpf-cedre-2020`, `fr-cnpf-chene-rouge-2020`, `fr-cnpf-chataignier-2020`, verrouillés
  et validés sous Docker le 2026-12-08 (5D-A1 bis, étape A).
- Méthode : **celle de 5D-A2 et du hêtre, sans rien de nouveau** : relevés par itinéraire, page, ligne et colonne,
  extrait exact ≤ 300 caractères vérifié dans son cadre, classe, valeurs écrites, dimensions, pictogramme, formulation
  de force telle qu'écrite, répétitions, ambiguïtés. Contrôles D01–D12 inchangés, dont la couverture mot à mot (D11).

## 2. Choix de conduite (pris par l'assistant, réversibles, signalés ici)

1. **Un fichier d'inventaire par guide** (`sources/corpus/inventory/fr-cnpf-<essence>-2020.inventory.json`), codes
   document `CE` (cèdre), `CR` (chêne rouge), `CA` (châtaignier). Vocabulaire hérité de l'inventaire 5D-A2, jamais
   redéfini. Les inventaires 5D-A2 et hêtre ne sont pas modifiés.
2. **Ambiguïtés** : celles déjà décrites gardent leur code (DA-01, DA-02, DA-07 à DA-11, DA-15) ; les nouvelles
   continuent la numérotation à partir de **DA-35**.
3. **Châtaignier hybride** : la fiche « I1 » du sigle « CAH » (p. 3-4) est relevée sous la clé `I1H` pour ne pas se
   confondre avec la fiche I1 du châtaignier ; le code écrit sur la page (« I1 ») est déclaré par page
   (`page_variants`). Aucun cultivar ni nom scientifique n'est écrit : le taxon reste « Châtaignier hybride ».
4. **Outillage** : `run-5da.sh` contrôle désormais **tous** les inventaires de guides présents (boucle sur
   `fr-cnpf-*-2020.inventory.json`, un journal par guide) au lieu du seul hêtre ; A09 porte sur tous ces inventaires.
   Le rendu des documents de revue écrit des fins de ligne LF même sous Windows (commit `19f5e15`, branche
   `fix/inventaire-rendu-lf`, inclus dans ce lot). Aucun contrôle D01–D12 n'est modifié.

## 3. Interdits rappelés

Aucune règle, aucun seuil, aucune recommandation transcrits en base ; rien d'ACTIVE ni de validé ; aucune conversion
(stères, t/ha, circonférence → diamètre…) ; aucun territoire rattaché au COG ; aucun itinéraire rattaché aux Combes ;
aucune ambiguïté résolue ; « valeurs » garde le statut ouvert de DA-02 ; aucune validation sylvicole simulée. Les
extraits restent privés (dépôt non public), comme les PDF (`data/`, hors Git).

## 4. Résultat

| Guide | Pages | Itinéraires | Relevés | Valeurs chiffrées | Contrôles D01–D12 (local, mots extraits) |
| --- | ---: | --- | ---: | ---: | --- |
| Cèdre de l'Atlas (`CE`) | 5 | I1, I2, I12 | 125 | 89 | 12/12 PASS |
| Chêne rouge d'Amérique (`CR`) | 10 | I1, I2, I9, I10, I12 | 203 | 138 | 12/12 PASS |
| Châtaignier (`CA`) | 16 | I1, I1H, I2, I3, I5, I6, I7, I12 | 390 | 257 | 12/12 PASS |
| **Total** | **31** | **16** | **718** | **484** | |

Documents de revue générés (ne pas modifier à la main) : `5D_A2TER_CEDRE_SYNTHESE.md`, `5D_A2TER_CEDRE_REGISTRE.md`,
`5D_A2TER_CHENE_ROUGE_SYNTHESE.md`, `5D_A2TER_CHENE_ROUGE_REGISTRE.md`, `5D_A2TER_CHATAIGNIER_SYNTHESE.md`,
`5D_A2TER_CHATAIGNIER_REGISTRE.md`. Aides de saisie (mots extraits, scripts, images de pages) conservées hors Git
dans `data/travail/g/`.

## 5. Ambiguïtés nouvelles (aucune n'est résolue)

| Code | Guide | Objet |
| --- | --- | --- |
| DA-35 | CE | Contextes A / B définis par la seule « station moyenne » / « station productive », sans critère mesurable |
| DA-36 | CE | I1, contexte A : âge de fin d'Installation 25-35 ans (p. 1) / 30-35 ans (p. 2) |
| DA-37 | CR | Perches « inférieur à 17,5 cm » (p. 3) / « compris entre 7,5 et 17,5 cm » (p. 5-6) |
| DA-38 | CA | Châtaignier hybride : bornes d'âge des phases 0-2 / 12-15 ans (p. 3) contre 10-15 / 20-30 / 30 ans et + (p. 4) |
| DA-39 | CA | Deux définitions des catégories de grosseur dans le même guide : PB 17,5-27,5 / BM 27,5-47,5 / GB 47,5-67,5 cm (p. 5) ; PB 12,5-27,5 / BM 27,5-37,5 / GB > 37,5 cm (p. 7 et 13) |
| DA-40 | CA | Taillis simple : contextes A / B définis par « milieux pauvres » / « milieux riches », sans critère mesurable |
| DA-41 | CA | Taillis simple, contexte B : hauteur en Récolte 14-22 m (p. 9) / 14-20 m (p. 10) |

Autres particularités notées sans ambiguïté créée : « Castenea sativa » (p. 1) au lieu de « Castanea sativa » ;
ligne « Gestion recomandée » (p. 14) ; plusieurs repères du châtaignier en **circonférence** (accroissements en cm/an,
circonférence d'exploitabilité de l'hybride), jamais convertis en diamètre ; pictogrammes doubles ou placés entre
deux paragraphes signalés « lecture incertaine » dans la note du relevé (DA-01).

## 6. Critères d'acceptation

- `inventory_5da.py check` sur chacun des trois guides : D01–D12 PASS dans le conteneur (poppler du runner) ;
- inventaires 5D-A2 (12/12, auto-contrôle 24/24) et hêtre (12/12) inchangés ;
- non-régression : run-5c (empreintes figées 12/12), 5D-A1 10/10, run-5b 290/290, Combes 26/26, garde dendro ;
- Docker de François PASS (run-5da puis run-5b) avant toute fusion sur `main`.

## 7. Suite

Relecture par François des synthèses et des ambiguïtés DA-35 à DA-41 ; aucune proposition de schéma (5D-A3) avant
cette relecture. Lot 2 (feuillus précieux, pin sylvestre, pins noirs) après la campagne Docker du lot 1.
