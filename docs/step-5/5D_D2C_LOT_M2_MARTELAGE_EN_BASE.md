# 5D-D2c — Lot M2 : martelage en base, avec les volumes de la méthode choisie

Date : 2026-12-08. Branche : `feat/d2c-martelage-en-base` (au-dessus du lot F3).
Décision appliquée : **§ 4 quinquies du registre** (`5D_D2C_DECISIONS_METIER.md`, François, 2026-12-08) : fiche de martelage =
nombre d'arbres et volume par essence et par classe de diamètre, **avec la méthode de cubage choisie**, en fichier pour Excel ;
qualité selon l'échelle que **chaque gestionnaire déclare** (François : A, B, BC, C, D, E), **jamais interprétée**. Vente ou suivi :
**non tranché** ; le volume est celui de la méthode (R-08 **ouverte**), jamais appelé « volume commercial ». Suite du lot M1
(`5D_D2C_LOT_M1_FICHE_DE_MARTELAGE.md`), dont l'outil sans base restituait les volumes NON ÉVALUABLES. Statut : voir `STATUS.md`.

## 1. Objet et périmètre

- **Migration 0043** `quality_scale_tree_grade.sql` (aucune table existante modifiée) :
  - `inv.campaign_quality_scale` : échelle **déclarée par campagne** (nom, notes ordonnées `{code, libellé}`, motif ; auteur et date
    posés par la base). Échelle vide, code vide, entouré d'espaces, en double ou réservé (« non notée »), libellé vide, note qui
    n'est pas exactement `{code, libellé}` en texte : **refusés**. Une seule échelle en vigueur par campagne ; correction =
    nouvelle déclaration qui remplace ;
  - `inv.tree_quality_grade` : **note d'un arbre** (décision humaine) : arbre de la campagne, échelle **en vigueur**, code présent
    dans l'échelle **à la casse près** (« bc » n'est pas « BC ») ; une seule note en vigueur par arbre ; correction = nouvelle note
    qui remplace ;
  - quand l'échelle est remplacée, les notes déjà données restent rattachées à l'ancienne échelle : **jamais converties** ;
  - la colonne historique `quality_as_written` des arbres n'est **ni lue ni modifiée** ;
  - immuables, auditées, RLS forcée, garde de portée, aucune fonction SECURITY DEFINER.
- **Module pur** `marking.ts` (lot M1) : champ facultatif `qualityIssue` d'un arbre : si l'appelant le renseigne, l'arbre est
  **écarté avec ce motif** (utilisé pour `QUALITY_GRADED_UNDER_SUPERSEDED_SCALE`).
- **Outil** `tooling/inventory/run-marking-campaign.ts` (lecture seule, chemin applicatif `foret_app`, RLS) :
  - lit la campagne comme l'orchestrateur du lot F2 (`export-cubage-campaign.sql`) et l'échelle et les notes en vigueur
    (`export-marking-grades.sql`) ;
  - **cube** chaque arbre par la méthode choisie, avec les mêmes moteurs et les mêmes gardes que l'orchestrateur (méthode
    BROUILLON jamais utilisée ; méthode EXPÉRIMENTALE signalée « SIMULATION, pas un volume de référence ») ;
  - construit la fiche (`lisez-moi.txt`, `martelage.csv`, `martelage-arbres.csv`) avec les classes de diamètre et la convention de
    bornes **déclarées** à l'appel, et un rapport `marking-campaign-report.json` ;
  - sans échelle déclarée : **refus**, aucun fichier ; rien n'est écrit en base.

## 2. Fichiers

| Fichier | Rôle |
|---|---|
| `packages/db/migrations/0043_quality_scale_tree_grade.sql` | échelle et notes |
| `packages/db/test/step5d_d2c_lotm2_quality_grade.test.sql` | LM2S-00a → LM2S-08a |
| `packages/db/scripts/selftest-lotm2-mutations.sh` | M01 → M14 (base) |
| `packages/db/scripts/selftest-{d2b1,d2c,lotc,lotd,lotf,lotf2,lotg1,loth}-mutations.sh` | 0043 exclue de leur base « préalable » (comme 0042 l'avait été) |
| `packages/cubage/src/marking.ts` | champ `qualityIssue` |
| `packages/cubage/test/lotm2.test.ts` | LM2-01, LM2-02 |
| `tooling/inventory/selftest-lotm2-engine-mutations.sh` | X01 → X03 |
| `tooling/inventory/export-marking-grades.sql` | lecture de l'échelle et des notes |
| `tooling/inventory/run-marking-campaign.ts` | outil |
| `tooling/inventory/marking-campaign-e2e.sh` | MC-01 → MC-09 (base jetable) |

## 3. Contrôles

- **Base (LM2S)** : migration appliquée et 53 fichiers antérieurs inchangés ; RLS, déclencheurs, privilèges ; échelle enregistrée
  dans l'ordre ; refus (vide, espaces, doublon, réservé, libellé vide, champ en plus, code numérique, élément non objet, deuxième
  échelle, motif vide) ; note acceptée ; refus (casse, hors échelle, autre campagne, échelle d'une autre campagne, deuxième note) ;
  correction de note ; remplacement d'échelle sans conversion ; note selon l'échelle remplacée refusée ; immuabilité ; auteur ;
  cloisonnement ; arbres inchangés.
- **Mutations base M01 → M14** et **module X01 → X03**.
- **Bout en bout MC** : sans échelle → refus ; fiche avec volumes (méthode FICTIVE v = d²/1000 : total 3,000 m³ ; A 1,300 ; BC
  0,900 ; E 0,400 ; non notée 0,400) ; lisez-moi (méthode, SIMULATION, jamais « commercial ») ; après remplacement de l'échelle,
  notes anciennes écartées avec motif ; refus sans convention de bornes ; autre organisation : campagne invisible ; lecture seule.

## 4. Limites

- La saisie se fait encore par SQL (aucun écran ni API, conformément aux décisions) ; un import Excel des notes est une suite
  possible.
- Modèles d'échelle tirés des normes (NF EN 1316-1, NF EN 1927) : lot suivant, facultatif (décision du 2026-12-08).
- Codes d'essence pris tels que confirmés dans la campagne ; R-08 ouverte.

## 5. Résultats

Contrôles locaux : `evidence/local-5d-d2c-lotsf3-m2-docker-2026-12-08/` (PAS la validation Docker de François).
Résultats (2026-12-08) : run-4d base **2037/2037**, Combes **26/26**, harnais 4/4 ; run-5b 290/290, 13/13 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **484/484** ; LM2S **31/31** ; M2 base auto-contrôle **14/14** mutations détectées
(préalable sans 0043 PASS) ; module **3/3** ; fiche de martelage en base de bout en bout **9/9** (MC-01 → MC-09) ; non-régression
M1 12/12 et 8/8, F3 12/12, orchestrateur 18/18 ; pente PE21 passée à 54 migrations. Docker de l'utilisateur : **non exécuté** à la
date du commit.

Docker (utilisateur) : **campagne de François le 2026-12-08, 4/4 PASS** (`evidence/docker-5d-d2c-lotsf3-m2-2026-12-08/`) ;
validation pour le périmètre technique testé seulement.
