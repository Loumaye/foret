# 5D-D2c — Lot G2 : fichiers de restitution des volumes pour Excel en français

Date : 2026-12-08. Branche : `feat/d2c-fichiers-excel` (au-dessus du lot H `a988afd`). Décisions appliquées : **décision
de François du 2026-12-07** : restitution par fichiers CSV et texte lisibles dans Excel en français, sans écran ni API ;
D2C-D8 (agrégats incomplets) ; D2C-D9 (trois décimales) ; D2C-D10 (m³ ≠ stère) ; R-04 ; Q-T6. R-08 reste **ouverte**.
Mode autonome. Statut : voir `STATUS.md`.

## 1. Objet et périmètre

Livré :

- **Module pur** `@foret/cubage` `excel-export.ts`. Il ne calcule rien : il met en forme les résultats déjà produits par
  les moteurs (inventaire, cubage, restitution G1, volumes par UG F2). `campaignExcelFiles` rend cinq fichiers, dans un
  ordre fixe :

  | Fichier | Contenu |
  |---|---|
  | `lisez-moi.txt` | lecture des fichiers, limites (total partiel, pas d'hectare si partiel, inconnu ≠ 0, surface validée, R-08), statut de référence ou de simulation, avertissements, correspondances non établies |
  | `synthese.csv` | total, essences, classes : restitution (COMPLET ou PARTIEL), volume, volume à l'hectare, effectifs, limites |
  | `ug.csv` | unités de gestion : volume à l'hectare, volume total (seulement sur surface validée), remarques ; placettes sans UG |
  | `arbres.csv` | arbre, placette, essence, diamètre, hauteur, volume, statut, motif, origine, méthode, définition du volume |
  | `methodes.csv` | méthodes utilisées : code, version, nom, famille, définition exacte du volume, cycle de vie, niveau et statut scientifiques, droits, diffusion, source, empreinte |

- **Format** : UTF-8 avec BOM (Excel lit alors bien les accents) ; fins de ligne CRLF ; séparateur « ; » ; virgule
  décimale ; volumes à trois décimales exactement, sans séparateur de milliers (une espace dans un nombre empêche Excel de
  le lire comme un nombre). Les mesures (diamètre, hauteur) sont restituées telles que relevées.
- **Valeur inconnue** : jamais écrite comme un nombre. La cellule de valeur reste vide, le statut indique « NON ÉVALUABLE » et
  le motif suit.
- **Protection** : une cellule de texte qui commence par = + - ou @ reçoit une apostrophe, pour qu'Excel ne l'exécute
  pas comme une formule. Une cellule qui contient « ; » ou un guillemet est mise entre guillemets.
- **Droits** : aucune valeur de barème n'est écrite, seulement les volumes calculés et la description des méthodes. Un
  barème tiré d'un ouvrage protégé reste à usage interne (Q-T6).
- **Orchestrateur** `run-cubage-campaign.ts` : écrit désormais aussi ces fichiers dans `--out/excel/` à chaque exécution.
  Il reste en lecture seule et ne fait aucun calcul supplémentaire.

## 2. Fichiers

| Fichier | Rôle |
|---|---|
| `packages/cubage/src/excel-export.ts` (+ `index.ts`) | mise en forme pure |
| `packages/cubage/test/lotg2.test.ts` | LG2-01 → LG2-06 |
| `tooling/inventory/run-cubage-campaign.ts` | écriture de `--out/excel/` |
| `tooling/inventory/cubage-campaign-e2e.sh` | CC-11, CC-12 ajoutés (12 contrôles) |
| `tooling/inventory/selftest-lotg2-engine-mutations.sh` | 9 mutations du module |
| `docker/runner/run-db-tests.sh` | auto-contrôle G2 ajouté |

## 3. Tests

- **Unitaires LG2** :
  - cellules : virgule décimale, trois décimales, pas de séparateur de milliers, texte entre guillemets, formule
    neutralisée ;
  - campagne complète : cinq fichiers, BOM, CRLF, ligne de total ;
  - campagne partielle : cellule vide et motif pour l'arbre hors domaine, total PARTIEL, aucune valeur à l'hectare ;
  - UG : total seulement sur surface validée ;
  - méthodes et lisez-moi : version, définition, droits, empreinte, limites ;
  - relecture comme Excel : chaque cellule de volume est un nombre français ou vide.
- **Bout en bout** : CC-11, les fichiers produits par l'orchestrateur sur la base jetable (« Total;COMPLET;3,000 » et
  20,000 m³/ha) ; CC-12, sans estimateur, la cellule à l'hectare est vide, NON ÉVALUABLE, avec son motif.

## 4. Limites et questions ouvertes

- **Stères** : la conversion (lot G1, coefficient choisi par le gestionnaire) n'est pas encore restituée dans les fichiers
  ni enregistrée en base. L'orchestrateur n'enregistre aucun résultat (lecture seule) : un enregistrement suppose de
  décider où le rattacher (exécution de calcul enregistrée). C'est proposé comme suite (G2b), pas fait.
- Pas de fichier .xlsx : le CSV et le texte suffisent à la décision du 2026-12-07 ; aucune dépendance ajoutée.
- Les essences sont restituées par leur code stable (`quercus_petraea`) ; le nom français viendra avec le référentiel
  affiché dans un lot ultérieur.
- R-08 (nature du volume) reste ouverte : chaque fichier renvoie à la définition exacte de la méthode.

## 5. Résultats

Contrôles locaux : `evidence/local-5d-d2c-lotg2-docker-2026-12-08/` (PAS la validation Docker de François).
run-4d : ordre des migrations OK (53) ; base **2006/2006** ; auto-contrôle G2 **9/9** ; orchestrateur de bout en bout
**12/12** (CC-11, CC-12 compris) ; tous les auto-contrôles antérieurs PASS ; **Combes 26/26**. run-5b 290/290 (BLOCKED 2
préexistants) ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **457/457**. Validation Docker
de François : **exécutée le 2026-12-08, 4/4 PASS** (`evidence/docker-5d-d2c-lotsf-h-g2-2026-12-08/`).
