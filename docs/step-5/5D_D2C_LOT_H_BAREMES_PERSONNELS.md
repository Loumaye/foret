# 5D-D2c — Lot H : barèmes personnels du gestionnaire (saisie depuis Excel, origine déclarée)

Date : 2026-12-08. Branche : `feat/d2c-baremes-personnels` (au-dessus du lot F2 `2b6fa01`). Décisions appliquées : Q-T4
(barème du gestionnaire : vérification visible, jamais une validation scientifique), Q-T6 (droits : acheter un ouvrage
n'autorise pas à le diffuser), **réponse de François du 2026-12-07** (il utilise des tarifs « diamètre seul » et
« diamètre + hauteur »), **décision du 2026-12-07** (droits d'un ouvrage qu'il possède : usage interne, non diffusable),
G2 (fichiers pour Excel en français : « ; » et virgule décimale). R-08 reste **ouverte**. Mode autonome. Statut : voir
`STATUS.md`.

## 1. Objet et périmètre

Le plan prévoit la saisie, par le gestionnaire, de ses propres barèmes. Livré :

- **Module pur** `@foret/cubage` `manager-tariff.ts` :
  - `parseTariffCsv` lit un fichier CSV tel qu'Excel en français l'enregistre : séparateur « ; », virgule décimale,
    en-têtes `d_min;d_max;volume` (une entrée) ou `d_min;d_max;h_min;h_max;volume` (deux entrées) ; tout nombre
    accompagné d'une unité ou d'un texte est refusé ;
  - `buildManagerTariff` contrôle la table et construit une version de méthode **BROUILLON**. Classes sans
    chevauchement ni trou, bornes cohérentes, grille complète pour deux entrées, volumes positifs ou nuls, aucune
    cellule en double. La convention d'inclusion des bornes est **déclarée** par le gestionnaire (aucune par défaut).
    La hauteur d'un barème à deux entrées est aussi déclarée : totale, ou de découpe avec son critère écrit. Rien n'est
    complété, interpolé ni corrigé : chaque refus est motivé ;
  - droits et statut selon l'origine déclarée :

    | Origine | Famille | Droits | Diffusion | Statut scientifique |
    |---|---|---|---|---|
    | mesures du gestionnaire | `LOCAL_TARIFF` | données propres | non diffusable | fourni par le gestionnaire |
    | ouvrage protégé acquis | `VOLUME_TABLE` | usage interne accordé | non diffusable | transcrit, à relire |
    | source publique | `VOLUME_TABLE` | **inconnus** (inutilisable tant qu'ils ne sont pas établis) | non diffusable | transcrit, à relire |

  - `toVolumeMethodRow` : ligne `ref.volume_method_version` d'organisation, inverse exact de la correspondance de F2
    (`mapMethod`) ; aucun statut écrit (la base pose BROUILLON).
- **Migration 0042** `ref.volume_method_origin` : déclaration d'origine d'une version d'organisation (origine, source
  écrite, déclarant et date posés par la base), une seule par version, immuable, auditée, RLS forcée, écriture réservée
  aux gestionnaires. Cohérence imposée avec les droits (ouvrage protégé ⇒ usage interne et non diffusable ; mesures propres
  ⇒ données propres). Un déclencheur **ajouté** sur `ref.volume_method_version` empêche ensuite de modifier les droits
  d'une version BROUILLON en contradiction avec son origine. Aucune fonction, contrainte ni déclencheur existant n'est
  modifié ; aucune fonction SECURITY DEFINER.
- **Outil** `tooling/inventory/import-manager-tariff.ts` : lit le CSV et contrôle le barème par le module pur.
  Il écrit ensuite la version BROUILLON et son origine **dans une seule transaction**, par le chemin applicatif
  (`foret_app`, contexte de l'utilisateur, RLS). `--dry-run` contrôle sans rien écrire. `--checks` joint des valeurs de
  contrôle relues (CSV `d;h;volume;source`). Aucune activation, aucune qualification, aucun choix de méthode : ce sont des
  actes humains distincts, déjà en place depuis les lots précédents.

L'assistant ne transcrit **jamais** un barème protégé : l'outil est utilisé par le gestionnaire avec ses valeurs. Toutes
les tables des tests sont FICTIVES.

## 2. Fichiers

| Fichier | Rôle |
|---|---|
| `packages/db/migrations/0042_volume_method_origin.sql` | origine déclarée, cohérence des droits, déclencheur ajouté |
| `packages/cubage/src/manager-tariff.ts` (+ `index.ts`) | lecture CSV, contrôle, version BROUILLON, ligne de base |
| `tooling/inventory/import-manager-tariff.ts` | saisie explicite (transaction unique, `--dry-run`) |
| `packages/cubage/test/loth.test.ts` | LH-01 → LH-07 |
| `packages/db/test/step5d_d2c_loth_manager_tariff_origin.test.sql` | LHS (18 contrôles) |
| `packages/db/scripts/selftest-loth-mutations.sh` | 7 mutations de la base |
| `tooling/inventory/selftest-loth-engine-mutations.sh` | 12 mutations du module pur |
| `tooling/inventory/manager-tariff-import-e2e.sh` | saisie de bout en bout TI-01 → TI-10 (base jetable) |
| préalables des auto-contrôles d2b1, d2c, C, D, G1, F, F2 ; PE21 (53 migrations) ; `docker/runner/run-db-tests.sh` | mis à jour |

## 3. Tests

- **Unitaires LH** : table à une entrée lue depuis Excel (20 cm → 0,45 ; 22,5 cm → classe suivante, borne basse
  incluse) ; deux entrées (hauteur déclarée obligatoire ; cellule manquante refusée) ; classes fautives (chevauchement,
  trou, bornes, doublon, volume négatif) ; fichier fautif (en-tête, nombre avec unité, colonnes, vide) ; droits selon
  l'origine, toujours BROUILLON ; renseignements obligatoires et convention de bornes ; aller-retour base ↔ moteur (même
  empreinte de contenu).
- **SQL LHS** : migration appliquée, structure (RLS, déclencheurs, privilèges, aucune SECURITY DEFINER) ; trois origines
  acceptées ; ouvrage protégé diffusable, mesures propres sans « données propres », double déclaration, source vide :
  refusés ; déclaration immuable ; droits d'une version BROUILLON modifiés contre l'origine : refusés, autre modification
  admise ; lecteur seul refusé ; cloisonnement entre organisations.
- **Bout en bout TI** : `--dry-run` n'écrit rien ; écriture BROUILLON avec origine et déclarant ; relecture par la
  correspondance de F2 (même empreinte, valeurs, contrôles rejoués) ; ouvrage protégé ; table incomplète, lecteur seul,
  doublon de version, essence inconnue (transaction entière annulée), source absente : refusés sans écriture ; aucune
  activation, qualification ni choix créés ; écritures journalisées.

## 4. Limites et questions ouvertes

- **Saisie de formules** : non couverte par l'outil CSV (tables seulement). Une formule du gestionnaire reste possible par
  le catalogue existant (lot C) ; un outil dédié serait un lot ultérieur.
- **Pièce justificative** (facture, page de titre) : non reliée par 0042. Une clé nouvelle vers `core.attachment` aurait
  violé la garde historique D116-S03 / S1R-S03 (14 + 14 clés, aucune autre). Un premier contrôle local (avant la campagne
  conservée) l'a montré ; la colonne a été retirée. Le lien existant `core.attachment_link` serait la voie à étudier ; il est proposé, pas fait.
- **Brouillon déclaré** : une version qui porte une origine ne peut plus être supprimée (clé étrangère). C'est voulu pour
  la traçabilité ; une version erronée reste BROUILLON et n'est jamais activée.
- **Activation** : inchangée (lots C, E). Un barème de mesures propres demande ses contrôles et sa qualification humaine.
  Un barème d'ouvrage reste « transcrit, à relire » tant qu'une personne n'a pas vérifié la transcription.
- R-08 (nature du volume) reste ouverte.

## 5. Résultats

Contrôles locaux : `evidence/local-5d-d2c-loth-docker-2026-12-08/` (PAS la validation Docker de François).
run-4d : ordre des migrations OK (53) ; base **2006/2006** ; LHS **18/18** ; auto-contrôles lot H base **7/7** et
module pur **12/12** ; saisie de bout en bout **10/10** ; tous les auto-contrôles antérieurs PASS (F2 8/8 et 11/11, orchestrateur
10/10) ; PE21 (53) ; **Combes 26/26**. run-5b 290/290 (BLOCKED 2 préexistants) ; run-5c empreintes figées **12/12** ; run-5da
PASS ; tsc 0 erreur ; unitaires **451/451**. Validation Docker de François : **exécutée le 2026-12-08, 4/4 PASS** (`evidence/docker-5d-d2c-lotsf-h-g2-2026-12-08/`).
