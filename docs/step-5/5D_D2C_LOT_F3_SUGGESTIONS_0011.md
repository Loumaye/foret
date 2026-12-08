# 5D-D2c — Lot F3 : groupes d'affectation 0011 présentés comme suggestions à côté du rattachement 0040

Date : 2026-12-08. Branche : `feat/d2c-suggestions-0011` (au-dessus de `e59b881`, lots M1, G2b et image Docker).
Décision appliquée : **§ 4 quinquies du registre** (`5D_D2C_DECISIONS_METIER.md`, François, 2026-12-08) : « le lien 0040 fait
référence ; les groupes confirmés de 0011 sont présentés comme suggestions et toute divergence avec 0040 est signalée ; aucune
affectation n'est créée ni modifiée automatiquement ». Constat d'origine : `5D_D2C_LOT_F_LIAISON_BASE_MOTEUR.md` § 7.3.
R-08 reste **ouverte**. Statut : voir `STATUS.md`.

## 1. Objet et périmètre

- **Export** (`tooling/inventory/export-cubage-campaign.sql`, lecture seule, chemin applicatif `foret_app`, RLS) : nouvelle clé
  `unit_suggestions` : groupes `inv.assignment_group` **en vigueur** (non remplacés) portant sur une **placette** de la campagne,
  au niveau `management_unit` ou `management_unit_version`, avec leurs cibles (`inv.assignment_target`) et le rattachement 0040 en
  vigueur de la même placette (version d'UG, UG, libellé). Les autres niveaux (parcelle cadastrale, parcelle forestière,
  peuplement déclaré) ne sont pas exportés.
- **Module pur** `@foret/cubage` `unit-suggestions.ts` (`compareUnitSuggestions`) :
  - seuls les groupes **confirmés** (décision humaine) deviennent des suggestions ; candidats, ambigus (une ligne par groupe) et
    inconnus sont **écartés avec motif** (`NOT_CONFIRMED:<statut>`), jamais présentés ;
  - cible incohérente avec le niveau : écartée (`TARGET_INCONSISTENT_WITH_LEVEL`) ;
  - comparaison au rattachement 0040 : **CONCORDANTE** (même UG, ou même version au niveau version) ; **DIVERGENTE** avec le
    détail `OTHER_UNIT`, `SAME_UNIT_OTHER_VERSION` ou `OTHER_VERSION` ; **SANS RATTACHEMENT 0040** ;
  - ordre stable (placette, groupe) ; aucune base, aucun volume, aucun lien créé.
- **Orchestrateur** `run-cubage-campaign.ts` : comparaison restituée dans le rapport (`unitSuggestions` du JSON ; lignes
  « Suggestions d'UG … » du texte). Les volumes (par arbre, synthèse, UG) restent calculés **uniquement** avec le rattachement
  0040 : les suggestions ne changent aucun chiffre.
- **Fichiers pour Excel** (`excel-export.ts`) : s'il y a au moins une suggestion, fichier `suggestions-ug.csv` (placette, groupe,
  niveau, objet, UG suggérée, rattachement 0040, constat, détail, date et note de la décision) et paragraphe du lisez-moi
  rappelant que seul le rattachement 0040 sert aux volumes. Aucune suggestion : fichiers **inchangés**.

## 2. Fichiers

| Fichier | Rôle |
|---|---|
| `packages/cubage/src/unit-suggestions.ts` | module pur de comparaison |
| `packages/cubage/src/excel-export.ts` | fichier `suggestions-ug.csv` et lisez-moi |
| `packages/cubage/src/campaign-input.ts` | type de la nouvelle clé d'export (facultative) |
| `packages/cubage/src/index.ts` | export du module |
| `tooling/inventory/export-cubage-campaign.sql` | clé `unit_suggestions` |
| `tooling/inventory/run-cubage-campaign.ts` | restitution dans le rapport et les fichiers |
| `packages/cubage/test/lotf3.test.ts` | LF3-01 → LF3-07 |
| `tooling/inventory/selftest-lotf3-engine-mutations.sh` | W01 → W12 |
| `tooling/inventory/cubage-campaign-e2e.sh` | CC-15 → CC-18 (base jetable) |

Aucune migration ; aucune table existante modifiée.

## 3. Tests

- **LF3-01** niveau UG : concordante, divergente (`OTHER_UNIT`), sans rattachement.
- **LF3-02** niveau version : concordante, `SAME_UNIT_OTHER_VERSION`, `OTHER_VERSION`.
- **LF3-03** candidate, ambiguë (dédoublonnée), inconnue : écartées.
- **LF3-04** autre niveau ou cible incohérente : écartés.
- **LF3-05** ordre stable.
- **LF3-06** aucune suggestion : fichiers Excel identiques au lot G2.
- **LF3-07** `suggestions-ug.csv`, formule neutralisée, lisez-moi, volumes inchangés.
- **Mutations W01 → W12** : suggestion d'un groupe non confirmé, UG non comparée, absence de lien vue comme concordance,
  version comparée par l'UG, détail perdu, cible incohérente gardée, doublon d'un groupe ambigu, ordre, libellé du constat,
  fichier produit sans suggestion, formule non neutralisée, rappel « 0040 fait référence » retiré.
- **Bout en bout CC-15 → CC-18** (groupes FICTIFS saisis par `foret_app`) : P1 concordante, P2 divergente (autre UG), P3
  divergente (autre version) ; candidate écartée ; niveau parcelle non exporté ; volumes par UG et synthèse identiques à
  l'exécution sans suggestion ; `suggestions-ug.csv` ; lecture seule (groupes, cibles, hypothèses closes, rattachements 0040,
  journal d'audit inchangés).

## 4. Limites

- Groupes portant sur une **strate** ou une **visite** (0020) : non repris dans ce lot (seulement les groupes d'une placette).
- Aucune aide à la décision : la suggestion n'est jamais transformée en rattachement ; corriger une divergence reste une décision
  0040 du gestionnaire.
- R-08 reste ouverte.

## 5. Résultats

Contrôles locaux : `evidence/local-5d-d2c-lotsf3-m2-docker-2026-12-08/` (PAS la validation Docker de François).
Contrôles dans le conteneur avant commit (2026-12-08, PAS Docker de François) : tsc 0 erreur ; unitaires **482/482** ;
pureté et garde dendro sans violation ; F3 auto-contrôle **12/12** mutations détectées ; orchestrateur de bout en bout **18/18**
(CC-15 → CC-18) ; non-régression M1 12/12, G2b 8/8, G2 9/9, H2 9/9, fiche de martelage 8/8. Campagne locale complète commune
avec le lot M2 (2026-12-08) : run-4d base **2037/2037**, Combes **26/26**, harnais 4/4 ; run-5b 290/290, 13/13 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **484/484** ; F3 12/12 ; orchestrateur 18/18. Docker de l'utilisateur : **non exécuté** à la date du commit.

Docker (utilisateur) : **campagne de François le 2026-12-08, 4/4 PASS** (`evidence/docker-5d-d2c-lotsf3-m2-2026-12-08/`) ;
validation pour le périmètre technique testé seulement.
