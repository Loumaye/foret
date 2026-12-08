# 5D-D2c — Lot M3 : martelage pratique (modèles d'échelle, notes depuis Excel)

Date : 2026-12-08. Branche : `feat/d2c-martelage-pratique` (au-dessus du lot M2).
Décisions appliquées : **§ 4 quinquies du registre** (`5D_D2C_DECISIONS_METIER.md`, François, 2026-12-08) : qualité selon l'échelle
que **chaque gestionnaire déclare**, jamais interprétée ; et précision de François du 2026-12-08 (13 h 11) sur les modèles d'échelle :
« un mix de mon idée et de la tienne » : l'échelle reste celle du gestionnaire, des **modèles facultatifs** tirés des normes servent
de point de départ (recherches : `5D_D2C_RECHERCHES_DOCUMENTAIRES_2026-12-08.md`, § 1). Restitution en fichiers pour Excel en
français (décision du 2026-12-07 : ni écran ni API). Suite des lots M1 et M2 (`5D_D2C_LOT_M2_MARTELAGE_EN_BASE.md`), dont la
saisie se faisait par SQL. Statut : voir `STATUS.md`.

## 1. Objet et périmètre

Aucune migration ; tout passe par les tables du lot M2 (0043) et ses contrôles en base.

- **Modèles d'échelle facultatifs** (`@foret/cubage` `grading.ts`, `QUALITY_SCALE_TEMPLATES`) :
  - `NF_EN_1316_1` : feuillus (chêne, hêtre), classes A, B, C, D, libellés « Classe X (NF EN 1316-1) » ;
  - `NF_EN_1927` : résineux (épicéas et sapins ; pins ; mélèzes et Douglas), classes A à D, libellés « Classe X (NF EN 1927) » ;
  - seuls les **codes** de classe et la **référence** de la norme sont donnés : les critères de chaque classe sont dans la norme
    (texte payant) et ne sont **jamais recopiés** ; mise en garde : la norme classe des bois ronds **abattus**, sur pied la note
    reste l'estimation du gestionnaire ;
  - un modèle n'est **jamais appliqué** : l'outil `quality-scale-template.ts` écrit le fichier d'échelle (`code;libelle`) que le
    gestionnaire ouvre dans Excel, complète (BC, E…), réordonne ou renomme, puis déclare.
- **Déclaration de l'échelle depuis Excel** (`declare-quality-scale.ts`) : fichier `code;libelle` dans l'ordre du gestionnaire ;
  mêmes refus que la base (échelle vide, code vide, entouré d'espaces, en double, « non notée » réservé quelle que soit la casse,
  libellé vide, colonnes) ; une échelle déjà en vigueur n'est remplacée qu'avec `--replace` (les notes déjà données restent
  rattachées à l'ancienne, jamais converties) ; `--template` ajoute au motif la référence du modèle utilisé ; `--dry-run`.
- **Feuille de notation** (`grading-sheet.ts --action sheet`, lecture seule) : `identifiant;placette;arbre;essence;diametre_cm;note;
  remarque`, un arbre par ligne (révisions actives, comme l'orchestrateur) ; note et remarque préremplies **seulement** si la note a
  été donnée selon l'échelle **en vigueur**.
- **Import des notes** (`grading-sheet.ts --action import`) : **tout ou rien**. Arbre inconnu ou en double, code absent de l'échelle
  en vigueur (à la casse près : « bc » n'est jamais rapproché de « BC »), remarque sans note, en-tête ou colonnes faux : fichier
  **refusé**, rien n'est écrit. Case de note vide : **aucun changement** (aucune note n'est jamais effacée) ; note et remarque
  identiques : non réécrites ; note ou remarque différente : nouvelle note qui **remplace** la note en vigueur (l'ancienne est
  conservée, auteur et date posés par la base). Écriture dans une transaction par le chemin applicatif (foret_app, RLS) ;
  `--dry-run`.
- Les cellules d'Excel entre guillemets (« ; » ou guillemets dans un libellé) sont lues ; l'apostrophe de protection devant
  `= + - @` posée par les exports est retirée (inverse exact), rien d'autre n'est retouché.

## 2. Fichiers

| Fichier | Rôle |
|---|---|
| `packages/cubage/src/grading.ts` | modèles, lecture CSV, échelle depuis Excel, feuille de notation, plan d'import |
| `packages/cubage/test/lotm3.test.ts` | LM3-01 → LM3-10 |
| `tooling/inventory/selftest-lotm3-engine-mutations.sh` | Y01 → Y16 |
| `tooling/inventory/quality-scale-template.ts` | liste des modèles, fichier d'échelle d'un modèle |
| `tooling/inventory/declare-quality-scale.ts` | déclaration de l'échelle d'une campagne |
| `tooling/inventory/export-grading-sheet.sql` | lecture de la campagne, de l'échelle en vigueur, des arbres et de leurs notes |
| `tooling/inventory/grading-sheet.ts` | feuille de notation et import des notes |
| `tooling/inventory/marking-grades-e2e.sh` | MG-01 → MG-12 (base jetable) |

## 3. Contrôles

- **Unitaires LM3** : modèles (codes A à D, libellés sans critère, mise en garde) ; fichier du modèle relu à l'identique ; modèle
  complété (ordre conservé) ; refus de l'échelle ; guillemets et apostrophe de protection ; feuille (ordre, préremplissage selon
  l'échelle en vigueur seulement) ; plan d'import (nouvelle, identique, remarque modifiée, ancienne échelle) ; case vide ; tout ou
  rien ; aller-retour sans modification.
- **Mutations Y01 → Y16**.
- **Bout en bout MG** : modèles et fichier ; déclaration à blanc puis réelle (ordre, motif avec la référence, auteur) ; refus sans
  `--replace` et fichier fautif ; feuille en lecture seule ; import à blanc puis réel (4 notes, case vide) ; réimport sans écriture ;
  note modifiée qui remplace ; fichier fautif refusé en entier ; fiche de martelage avec les notes importées (A 2 arbres 1,300 m³ ;
  C 0,900 ; E 0,400 ; non notée 0,400, méthode FICTIVE v = d²/1000) ; échelle remplacée (feuille vide, renotation qui remplace) ;
  autre organisation : campagne invisible pour les trois outils.

## 4. Limites

- Les critères des normes ne sont pas fournis (texte payant) ; un modèle n'est qu'une liste de codes avec sa référence.
- Pas d'import des arbres eux-mêmes depuis Excel (les arbres viennent de l'inventaire) ; codes d'essence tels que confirmés.
- Vente ou suivi non tranché ; R-08 ouverte.

## 5. Résultats

Contrôles locaux : `evidence/local-5d-d2c-lotm3-docker-2026-12-08/` (PAS la validation Docker de François).

| Campagne | Résultat |
|---|---|
| Locale (assistant, conteneur du dépôt) | run-4d code 0 : base **2037/2037**, M3 auto-contrôle **16/16** mutations détectées, martelage pratique de bout en bout **12/12** (MG-01 → MG-12), M2 14/14, 3/3, 9/9, M1 12/12, 8/8, orchestrateur 18/18, garde dendro PASS (20/20), **Combes 26/26**, harnais 4/4 ; run-5b 290/290 (B16, B34 BLOCKED préexistants), 13/13 ; run-5c empreintes figées **12/12** ; run-5da PASS (10/10, 12/12, 23/23) ; tsc 0 erreur ; unitaires **494/494** |
| Docker de François | **exécuté le 2026-12-08, 4/4 PASS** (`evidence/docker-5d-d2c-lotm3-2026-12-08/`) : run-4d Combes 26/26, harnais 4/4, M3 16/16, bout en bout 12/12 ; run-5b 290/290, 13/13 ; run-5c empreintes figées 12/12 ; run-5da 10/10, 12/12, 23/23 ; validation pour le périmètre technique testé seulement |
