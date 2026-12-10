# Preuves locales PSG-G8l (2026-12-10) — exécution locale, PAS une validation Docker

Réponses du propriétaire du 2026-12-10 à 22:44 (heure de Paris) aux sept questions posées à 22:39.

## Règles (`tooling/psg/regles_srgs_bfc_2023.json`, script `rules.py` hors dépôt, contrôlé)

- Question 6, première partie : « nn je suis pas daccord » (il y a des cas où il vaut mieux replanter en laissant environ
  10 m²/ha en léger couvert). Les points 1 et 2 du document de relecture sont refusés : SRGS-G02 reprend exactement son état
  validé du 20:17 (fiches 1.2, 4.4, 5.2 et 6.1, note d'origine ; version du commit dd29d20). Le seuil de 10 m²/ha reste celui
  du SRGS (p. 65 et 74) ; le message de l'application garde l'exception du SRGS « sauf cas particulier argumenté ». La lecture
  précédente (« ok dans l'ensemble » = oui aux trois points, G8k) est remplacée : entrée ajoutée à `corrections`.
- Question 6, deuxième partie : « oui » (moindre intervention à argumenter) : confirmé, rien à changer.
- Question 5 : « ok je valide » : ajouté aux `validation_ref` des 18 règles et des renvois.

## Moteur

Tiges d'avenir : « au moins 30 » (ou « ≥ 30 ») accepté (`at_least`) : borne au moins égale au minimum = conforme ; borne sous
le minimum = NON_EVALUABLE « à préciser » ; pour la fiche 5.2, borne au moins égale au maximum = alerte.

## Fiche v10 (hors git, `data/combes/psg-2026-12-10/fiche_v10.py`, sha256 du fichier produit 715b4da07a40…)

- Question 2 (« au moins 30/ha ») : tiges d'avenir « au moins 30 » pour 1-T3, 2-T3, 7-T3, 9-T3, 1-T11, 8-T11, 2-T12, 8-T12, 9-T12.
- Question 3 (« je replante après », pas forcément en robinier pur) : 5-T8, 6-T8, 8-T8, 5-T9 en fiche 1.2 au lieu de 1.1.
- Question 4 (libre évolution, parcelles très pentues sans valorisation possible) : 10A, 10B, 10C-T13 en fiche 7.0 ; réponses
  5.1-1, 5.4-1 et 5.4-2 mises à jour ; 5.4-1 signale à vérifier que le SRGS réserve la libre évolution aux peuplements d'une
  certaine maturité et range les parcelles non exploitables dans le cas « attente » (fiche 7.0, p. 96-97), même plafond.
- Questions 1 (« à peu près ça ») et 7 (« oui », 7-T1) : fiches v9 et v8 confirmées, rien à changer.

## Résultats

- `unit-tests.txt` : 39/39 (PG38 mis à jour, PG39 nouveau).
- `combes-v9-*` : brouillon v9 identique avant et après la remise de SRGS-G02 (aucune unité des Combes concernée).
- `combes-v10-*` : brouillon conforme ; propositions 58 ; non évaluables 17 → 8 ; alertes 1 → 4 (10A, 10B, 10C en 7.0 :
  « possible, à argumenter ») ; moindre intervention 2,44 ha, 9,5 % (limite 10 %) ; plus aucun itinéraire à choisir.
