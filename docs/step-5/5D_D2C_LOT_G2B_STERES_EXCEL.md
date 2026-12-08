# 5D-D2c — Lot G2b : stères dans les fichiers pour Excel

Date : 2026-12-08. Branche : `feat/d2c-martelage-steres` (après le lot M1 sur la même branche).
Décisions appliquées : **D2C-D10** (m³ de bois plein et stère distincts ; conversion facultative avec un coefficient choisi,
adapté au contexte, justifié et conservé), **R-10** (stère : référentiel propre, migration 0039 ; conversion du lot G1
`convertToStacked`) et **§ 4 quinquies du registre** (François, 2026-12-08 : stères ajoutés aux fichiers Excel). Statut : voir
`STATUS.md`.

## 1. Objet et périmètre

- `@foret/cubage` `excel-export.ts` : champ facultatif `stackedCoefficient` (coefficient du lot G1 : valeur, **sens**
  explicite, source, contexte, justification, auteur, date).
  - **Absent** : fichiers du lot G2 **inchangés** (aucune colonne, aucun fichier en plus). Aucun coefficient par défaut.
  - **Présent** : `synthese.csv` reçoit « Volume empilé (st) ; Statut en stères ; Motif en stères » (conversion du volume
    total de chaque groupe) ; `ug.csv` reçoit « Volume total empilé (st) ; … » (conversion du total de l'UG) ; un fichier
    `conversion-steres.csv` restitue le coefficient en entier ; le lisez-moi le décrit et rappelle que le stère n'est pas un
    m³ (les deux ne s'additionnent pas). Les colonnes en m³ ne changent pas.
  - Total **partiel** en m³ → conversion « PARTIEL » ; volume non évaluable → stères NON ÉVALUABLES avec le motif ;
    coefficient incomplet → NON ÉVALUABLE avec les champs manquants. Jamais 0, jamais de stère à l'hectare.
- Orchestrateur `run-cubage-campaign.ts` : option `--stere-coefficient <fichier>` (CSV d'Excel en français, en-tête
  `valeur;sens;source;contexte;justification;choisi_par;choisi_le`, une seule ligne, sens `STERE_PER_M3` ou `M3_PER_STERE`).
  Fichier fautif (en-tête, valeur, sens inconnu, champ vide) : **refus avant tout calcul**.

Le coefficient n'est **pas enregistré en base** dans ce lot : il est fourni à chaque exécution et restitué avec les
résultats (conservé avec le résultat, D2C-D10). L'enregistrer en base est une suite possible.

## 2. Fichiers

| Fichier | Rôle |
|---|---|
| `packages/cubage/src/excel-export.ts` | colonnes en stères, fichier `conversion-steres.csv`, lisez-moi |
| `tooling/inventory/run-cubage-campaign.ts` | option `--stere-coefficient` |
| `packages/cubage/test/lotg2b.test.ts` | LG2B-01 → LG2B-06 |
| `tooling/inventory/selftest-lotg2b-engine-mutations.sh` | 8 mutations |
| `tooling/inventory/cubage-campaign-e2e.sh` | CC-13, CC-14 ajoutés |
| `docker/runner/run-db-tests.sh` | auto-contrôle ajouté |

## 3. Tests

- **LG2B** : sans coefficient, fichiers et largeur des lignes inchangés ; 2,600 m³ × 1,5 = 3,900 st, UG convertie ou non
  évaluable selon la surface validée ; sens inverse (÷ 0,65 = 4,000 st) ; total partiel restitué partiel ; coefficient
  incomplet ; coefficient restitué en entier.
- **Mutations U01 → U08** : partiel présenté complet, sens ignoré, coefficient par défaut, inconnu compté 0, champs manquants
  masqués, fichier du coefficient supprimé, avertissement du lisez-moi supprimé, m³ remplacés par des stères.
- **Bout en bout** : CC-13 (orchestrateur réel, coefficient fictif 1,5 st/m³ : 3,000 m³ → 4,500 st, six fichiers) ; CC-14
  (coefficient sans source : refus, aucun fichier).

## 4. Limites

- Coefficient non enregistré en base (fourni à chaque exécution). Aucune valeur de coefficient n'est fournie par
  l'application : seuls des coefficients FICTIFS servent aux tests.
- R-08 reste ouverte.

## 5. Résultats

Contrôles locaux : `evidence/local-5d-d2c-lotsm1-g2b-docker-2026-12-08/` (PAS la validation Docker de François).
Résultats (2026-12-08) : run-4d base 2006/2006, G2b auto-contrôle **8/8** mutations détectées, orchestrateur de bout en bout
**14/14** (CC-13 : coefficient fictif 1,5 st/m³ → 4,500 st et 6 fichiers ; CC-14 : coefficient sans source refusé avant tout
calcul), G2 9/9, Combes **26/26** ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ;
unitaires 475/475. Docker de l'utilisateur : **non exécuté** à la date du commit.

Docker (utilisateur) : **campagne de François le 2026-12-08, 4/4 PASS** (`evidence/docker-5d-d2c-lotsm1-g2b-2026-12-08/`) ;
validation pour le périmètre technique testé seulement.
