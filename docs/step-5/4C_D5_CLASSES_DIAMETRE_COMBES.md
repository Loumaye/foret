# Lot 4C-D5 — classes de diamètre des Combes : surface terrière et diamètres (2026-12-10)

Statut : **VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10)** : `run-combes-e2e` de l'utilisateur sur `5e0b779` (34/34) et `run-db-tests` sur `d3374f0` (2049/2049, CC01 à CC12) ; preuves `evidence/docker-postgis-4cd5-e2e-2026-12-10/` et `evidence/docker-postgis-4cd5-4cd6-db-2026-12-10/`.

## 1. Décision D4 de l'utilisateur (2026-12-10)

Messages de l'utilisateur dans le fil du projet :

- 12:52 UTC : « la classe 10cm vas de 7.5 a 12.5 la 15cm vas de 12.5 a 17.5 » ;
- 12:54 UTC, en réponse à deux questions (même règle pour toutes les classes des deux grilles ? diamètre représentatif
  = centre de classe ?) : « 1 oui apres On peut aller jusqu'aux classes 100, 110, 120 exceptionnellement. et 2 oui ».

Transcription (rien d'autre n'est supposé) :

| Élément | Valeur |
|---|---|
| Bornes | chaque classe va du libellé − 2,5 cm au libellé + 2,5 cm, pour toutes les classes des deux grilles imprimées (10 → 90 et 5 → 85) |
| Dernière classe imprimée | fermée comme les autres (des classes 100, 110, 120 existent exceptionnellement ; aucune n'est imprimée sur ces fiches) |
| Diamètre représentatif | centre de la classe (le libellé) |
| Hauteur de mesure | non précisée : laissée vide |
| Inclusion des bornes | non précisée ; sans effet sur le calcul (seul le diamètre représentatif est utilisé) |

En base : conventions `COMBES_CLASSES_10@1` (grille `COMBES_GRID_10`) et `COMBES_CLASSES_5@1` (grille `COMBES_GRID_5`),
`class_midpoint`, 17 classes chacune, activées par le compte humain pilote avec la note de validation citant D4
(`tooling/inventory/combes-referentials.sql`).

## 2. Moteur 4c.4 : une convention par grille

La strate « Futaie adulte de chêne » mêle des fiches des deux grilles. Le moteur 4c.3 n'acceptait qu'une convention par
calcul (les placettes de l'autre grille étaient `CONVENTION_SCHEME_MISMATCH`). Le moteur 4c.4 :

- accepte une convention, ou une liste (une par grille ; deux conventions pour une même grille, un doublon ou une
  convention absente sont refusés) ;
- applique à chaque placette la convention de SA grille ; une placette dont la grille n'a pas de convention demandée reste
  `CONVENTION_SCHEME_MISMATCH` ;
- forme canonique : une convention → sa clé (forme historique inchangée, mêmes empreintes) ; plusieurs → liste triée.

Les classes ne sont toujours jamais additionnées entre grilles (N/ha par classe inchangé). G/ha additionne des surfaces
terrières (m²), ce qui ne dépend pas de la grille.

Tests : IE31b (deux grilles, valeurs calculées à la main), IE31c (convention d'une seule grille), IE31d (refus), IE31e
(une convention en liste = forme historique), IE41 (15 variantes d'empreinte), IE45 (empreinte figée, moteur 4c.4).

## 3. Base : migration 0044

`inv.computation_run.dbh_class_convention_ids uuid[]` (la colonne historique `dbh_class_convention_id` est conservée) :
une seule forme par exécution ; chaque convention de même portée et ACTIVE ; jamais deux pour une grille ; la liste est
exactement celle du ProvenanceSnapshot ; G/ha, Dg, part en G calculés exigent une convention (colonne ou liste).
Tests : `packages/db/test/step4c_d5_conventions_per_scheme.test.sql` (CC01 à CC12). Les auto-contrôles par mutations
des lots précédents excluent 0044 de leur état préalable (comme chaque nouvelle migration).

## 4. Chaîne Combes

- `run-inventory-calculation.ts --conventions COMBES_CLASSES_10@1,COMBES_CLASSES_5@1` (sans l'argument : aucune convention).
- Contrôles indépendants (Python) : K16 à K19, K17b, K31 ; concordance CC20 : 2 conventions attendues (D4).
- Rapport : § 6 bis (G/ha, Dg, Dm par strate).

Résultats (politique strict, rapport Σ/Σ ± erreur-type ; Dg et Dm par le rapport) :

| Strate | G/ha (m²) | Dg (cm) | Dm (cm) |
|---|---|---|---|
| Aulnaie | 13,04 ± 3,57 | 23,4 | 20,8 |
| Futaie adulte de chêne | 24,98 ± 1,35 | 29,7 | 26,5 |
| Futaie douglas adulte | 43,20 ± 2,19 | 40,5 | 39,3 |
| Haut-perchis de robinier | 10,94 ± 2,09 | 9,9 | 9,0 |
| Jeune futaie de chêne | 15,39 | 18,9 | 17,3 |
| Jeune futaie de chêne chetif | 29,62 ± 2,94 | 26,1 | 24,0 |
| Jeune futaie de frêne | 21,76 | 21,7 | 20,7 |
| Jeune futaie douglas | 28,12 ± 3,05 | 19,2 | 17,2 |
| Taillis feuillus | 8,64 ± 3,81 | 18,4 | 17,6 |

## 5. Contrôles locaux (PAS une validation Docker)

Preuves : `docs/step-5/evidence/local-4cd5-2026-12-10/`. Tests unitaires 503/503 ; tests de base 2049 PASS, 0 FAIL
(dont CC01 à CC12) ; chaîne Combes : concordance 23/23, contrôles 4C 37/37 ; référence dorée régénérée volontairement
(34/34). Non exécutés localement : typecheck (TypeScript absent du conteneur hors ligne), vérification spatiale et
auto-contrôles par mutations (`run-db-tests`).

## 6. Limites

- Le centre de classe est une approximation déclarée par l'utilisateur ; aucun diamètre n'est mesuré arbre par arbre.
- Hdom et volume restent non calculables (aucune hauteur, aucun tarif actif).
- Composition par essence canonique toujours non calculable (aucune interprétation de libellé confirmée).
