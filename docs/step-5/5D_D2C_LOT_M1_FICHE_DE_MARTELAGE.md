# 5D-D2c — Lot M1 : fiche de martelage avec l'échelle de qualité du gestionnaire

Date : 2026-12-08. Branche : `feat/d2c-martelage-steres` (au-dessus de `9f633f7`, lot H2 validé sous Docker ; lot G2b commité ensuite sur la même branche).
Décision appliquée : **§ 4 quinquies du registre** (`5D_D2C_DECISIONS_METIER.md`, François, 2026-12-08) : fiche de martelage
(essence, diamètre à 1,30 m, hauteur si mesurée ; nombre et volume par essence × classe ; méthode choisie ; fichier Excel) ;
qualité par arbre selon l'échelle que CHAQUE gestionnaire déclare (François : A, B, BC, C, D, E), jamais interprétée par
l'application. Vente ou suivi : **non tranché**. R-08 reste **ouverte**. Statut : voir `STATUS.md`.

## 1. Objet et périmètre

- **Module pur** `@foret/cubage` `marking.ts` (`buildMarkingSheet`) :
  - **échelle de qualité déclarée** : nom, codes et libellés, dans l'ordre du gestionnaire ; échelle vide, code vide ou entouré
    d'espaces, code en double ou code réservé (« non notée ») refusés ;
  - la qualité n'est **jamais interprétée** : aucun effet sur le volume, aucun prix, aucune équivalence entre échelles, aucun
    tri autre que l'ordre déclaré ; une note vide est restituée « non notée » ;
  - une note **absente de l'échelle** (y compris une différence de casse : « a » n'est pas « A ») n'est jamais rapprochée :
    l'arbre est écarté avec son motif, ses valeurs sont restituées ;
  - arbre en double, sans essence, sans diamètre, hauteur invalide ou hors des classes déclarées : écarté avec son motif ;
  - **classes de diamètre déclarées** (bornes et convention), aucune largeur par défaut ;
  - synthèse : nombre d'arbres et volume par essence × classe × qualité, par essence × qualité, par essence, par qualité et au
    total ;
  - **volume** : celui de la méthode choisie, fourni par le moteur de cubage ; total complet seulement si tous les arbres de
    la case sont cubés, sinon **PARTIEL** avec le nombre d'arbres non cubés ; aucun arbre cubé : NON ÉVALUABLE. Jamais
    « volume commercial ».
- **Outil** `tooling/inventory/build-marking-sheet.ts` (fichiers seulement, aucune base) : arbres martelés
  (`arbre;essence;d;h;qualite`) et échelle (`code;libelle`) enregistrés par Excel en français → `lisez-moi.txt`,
  `martelage.csv`, `martelage-arbres.csv`.

**Limite de ce lot : l'outil ne cube pas encore.** Sans la base, aucune méthode qualifiée n'est disponible (une méthode
BROUILLON n'est jamais utilisée, lot C) : les volumes sont restitués NON ÉVALUABLES, jamais 0. Le module, lui, sait déjà
additionner les volumes du moteur. Suite proposée (lot M2) : enregistrer l'échelle et le martelage en base, puis cuber les
arbres martelés par la méthode choisie (profil d'écorce et territoire déclarés, comme pour une campagne).

## 2. Fichiers

| Fichier | Rôle |
|---|---|
| `packages/cubage/src/marking.ts` (+ `index.ts`) | échelle déclarée, synthèse, fichiers Excel |
| `packages/cubage/src/tariff-builder.ts` | `checkClasses` exporté (contrôle des classes partagé), sans changement de comportement |
| `tooling/inventory/build-marking-sheet.ts` | outil en ligne de commande (fichiers seulement) |
| `packages/cubage/test/lotm1.test.ts` | LM1-01 → LM1-06 |
| `tooling/inventory/selftest-lotm1-engine-mutations.sh` | 12 mutations du module |
| `tooling/inventory/marking-sheet-e2e.sh` | MS-01 → MS-08 |
| `docker/runner/run-db-tests.sh` | auto-contrôle et bout en bout ajoutés |

## 3. Tests

- **Unitaires LM1** : synthèse par essence × classe × qualité et ordre déclaré, borne basse incluse ; autre échelle (ordre
  3-1-2) respectée, volumes identiques avec ou sans note ; notes hors échelle et arbres fautifs écartés ; volume inconnu
  jamais 0 (PARTIEL, NON ÉVALUABLE) ; échelles et classes fautives refusées ; fichiers Excel en français, libellés déclarés,
  formule neutralisée, aucun « commercial ».
- **Mutations V01 → V12** : note hors échelle acceptée, casse ignorée, partiel présenté complet, inconnu compté 0, échelle
  triée, double compté, borne haute incluse, code en double accepté, convention par défaut, essence absente acceptée, libellé
  remplacé par le code, code réservé accepté.
- **Bout en bout MS** : fichiers Excel → fiche ; note hors échelle écartée ; lisez-moi ; aucun « commercial » ; échelle en
  double, en-tête inattendu, convention absente : refus.

## 4. Limites

- Aucun cubage dans l'outil (lot M2 proposé). Vente ou suivi non tranché ; R-08 ouverte.
- Codes d'essence pris tels que saisis (aucun contrôle contre le référentiel des essences dans ce lot).

## 5. Résultats

Contrôles locaux : `evidence/local-5d-d2c-lotsm1-g2b-docker-2026-12-08/` (PAS la validation Docker de François).
Résultats (2026-12-08) : run-4d base 2006/2006, M1 auto-contrôle **12/12** mutations détectées, fiche de martelage de bout en
bout **8/8**, Combes **26/26**, harnais 4/4 ; run-5b 290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ;
unitaires 475/475. Docker de l'utilisateur : **non exécuté** à la date du commit.

Docker (utilisateur) : **campagne de François le 2026-12-08, 4/4 PASS** (`evidence/docker-5d-d2c-lotsm1-g2b-2026-12-08/`) ;
validation pour le périmètre technique testé seulement.
