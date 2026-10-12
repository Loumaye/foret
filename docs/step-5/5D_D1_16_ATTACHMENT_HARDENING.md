# 5D-D1-16 — Durcissement des références vers `core.attachment`

Date : 2026-10-08. Migration : `packages/db/migrations/0025_attachment_fk_hardening.sql` (additive).

## 0. Statut

**5D-D1-16 — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

- Validation Docker exécutée par l'utilisateur sur son poste Windows le 2026-10-08 : `run-4d`, `run-5b`, `run-5c`,
  `run-5da`, tous `exit=0` (§ J). Journaux et manifeste : `docs/step-5/evidence/docker-5d-d1-16-2026-10-08/`.
- Statut précédent (même jour) : PARTIEL — validé localement (PostgreSQL 16.15 sans PostGIS), Docker en attente (§ I).
- Validation technique seulement : aucune validation juridique, pédologique ou humaine n'est simulée ni annoncée.
- Décision **D1-16** (ouverte depuis 5D-D1a) : **RÉSOLUE** pour le périmètre testé.
- Les limites du § K restent en vigueur, notamment la règle future de purge des exports et les droits de lecture des
  pièces confidentielles.

## A. Périmètre et interdits

| Interdit | Respect |
|---|---|
| Migrations 0001 → 0024 | inchangées (empreintes § M) |
| Données ou méthodes pédologiques | non touchées ; aucune méthode rendue exécutable |
| Statut scientifique de D-19, Bruand, RP 2008 | inchangé ; 5D-C2b2b reste EN COURS |
| Runner hors ligne | non traité ; une seule ligne ajoutée à `run-db-tests.sh` (appel de l'auto-contrôle, comme les lots précédents) |
| Contact extérieur | aucun |
| Validation juridique ou pédologique | aucune annoncée |

## B. Inventaire exact (schéma réel)

Méthode : base migrée 0001 → 0024 puis interrogation du catalogue (`pg_constraint`, `information_schema.columns`,
`pg_trigger`, corps des fonctions), recoupée avec le texte des migrations.

Résultat vérifié :

- **14 clés étrangères** `REFERENCES core.attachment(id)`, toutes simples, NO ACTION / NO ACTION ;
- **1 référence sans clé étrangère** : `gov.data_export.attachment_id` (0003), découverte par l'inventaire des colonnes ;
- aucune clé étrangère vers `core.attachment` dans les migrations spatiales (`0005s` ajoute seulement une colonne `geom`).

Le chiffre « environ 8 non protégées » de l'analyse préalable était une estimation. Il est **faux** : **9** clés
étrangères et **1** référence sans clé n'avaient **aucun** contrôle d'organisation.

| # | Table.colonne (migration) | Clé existante | Organisation de la ligne | Protection avant 0025 | Vulnérabilité constatée | Traitement retenu |
|---|---|---|---|---|---|---|
| R01 | `core.attachment_link.attachment_id` (0005), NOT NULL | simple | `organization_id` | trigger `attachment_link_org` (INSERT, UPDATE ; vérifie aussi l'objet lié) | transfert ultérieur de la pièce par le propriétaire | clé composite (en plus du trigger) |
| R02 | `core.geo_import.original_attachment_id` (0005) | simple | `organization_id` | **aucune** | pièce d'une autre organisation acceptée | clé composite |
| R03 | `core.property_commitment.attachment_id` (0006) | simple | `organization_id` (+ `property_id`) | **aucune** | idem | clé composite |
| R04 | `core.data_provenance.source_attachment_id` (0007, NULL permis depuis 0008) | simple | `organization_id` (+ `property_id`) | **aucune** | idem ; existence d'une pièce étrangère révélée (insertion acceptée) | clé composite |
| R05 | `core.reconstruction_finding.source_attachment_id` (0007) | simple | `organization_id` (+ `property_id`) | **aucune** | idem | clé composite |
| R06 | `core.declared_stand_description.source_attachment_id` (0010), NOT NULL | simple | `organization_id` (+ `property_id`) | **aucune** | idem | clé composite |
| R07 | `inv.inventory_campaign.source_attachment_id` (0011) | simple | `organization_id` (+ `property_id`) | **aucune** | idem | clé composite |
| R08 | `inv.import_batch.source_attachment_id` (0011) | simple | `organization_id` (+ `property_id`) | **aucune** à l'INSERT ; UPDATE limité par `guard_import_batch` | idem | clé composite |
| R09 | `inv.plot_revision.source_attachment_id` (0011) | simple | `organization_id` (+ `property_id`) | **aucune** à l'INSERT ; UPDATE interdit (`forbid_mutation`) | idem | clé composite |
| R10 | `corpus.source_document.attachment_id` (0015) ; `organization_id` NULL permis (documents de plateforme) | simple | `organization_id` | trigger `source_document_attachment` (SECURITY DEFINER préexistant ; INSERT, UPDATE ; NULL ≠ toute organisation) | transfert ultérieur de la pièce par le propriétaire | **non modifiée** (périmètre 5C figé, contrôle C51) ; couverte par la garde d'immuabilité § D.3 |
| R11 | `inv.stand_state.source_attachment_id` (0021) | simple | `organization_id` (+ `property_id`) | trigger `before_stand_record` (INSERT) ; enregistrement immuable | transfert ultérieur de la pièce | clé composite |
| R12 | `core.soil_observation.source_attachment_id` (0022) | simple | `organization_id` (+ `property_id`) | trigger `before_soil_record` (INSERT) ; immuable | idem | clé composite |
| R13 | `core.soil_measurement.source_attachment_id` (0022) | simple | `organization_id` (+ `property_id`) | **aucune** : `before_soil_record` ne contrôle la pièce que pour `soil_observation` et `site_topography_observation` | pièce d'une autre organisation acceptée | clé composite |
| R14 | `core.site_topography_observation.source_attachment_id` (0022) | simple | `organization_id` (+ `property_id`) | trigger `before_soil_record` (INSERT) ; immuable | transfert ultérieur de la pièce | clé composite |
| R15 | `gov.data_export.attachment_id` (0003) | **aucune** | `organization_id` | **aucune** | pièce absente ou d'une autre organisation acceptée | clé composite (ajoute aussi l'existence) |

Pièce elle-même (`core.attachment.organization_id`) : la RLS empêche l'application (`foret_app`) de transférer une pièce
(`WITH CHECK`) ; **rien** n'empêchait le propriétaire de la base (`foret_owner`, politique `owner_all`) de le faire, ce qui
rendait incohérentes, a posteriori, les 15 références.

**Preuve de la vulnérabilité antérieure** : les tests D1-16 ont été exécutés sur une base sans 0025. 45 contrôles
échouent, dont toutes les insertions croisées R02 à R09, R13, R15, le transfert d'une pièce citée (D116-O01) et la
suppression d'une pièce citée par un export (D116-O10). Sortie conservée dans les preuves locales
(`sans-0025-temoin-vulnerabilites.txt`).

Toutes les tables concernées ont `organization_id NOT NULL`, sauf `corpus.source_document`. La propriété (`property_id`)
n'est pas vérifiable pour une pièce : `core.attachment` n'a pas de `property_id` (constat D1-17, inchangé).

## C. Choix technique

| Option | Avantages | Limites |
|---|---|---|
| **A. Clé étrangère composite** `(référence, organization_id) → core.attachment (id, organization_id)` | garantie native de PostgreSQL, à l'INSERT et à l'UPDATE, des deux côtés (ligne référente et pièce), sans fonction, sans `SECURITY DEFINER`, indépendante des rôles et de la RLS ; NULL non contrôlé (MATCH SIMPLE) | exige une contrainte d'unicité `(id, organization_id)` sur la pièce (toujours satisfaite, `id` étant la clé primaire) ; ne s'applique pas à une organisation NULL |
| B. Trigger de validation | adaptable à des cas non exprimables en clé | code impératif, contournable par désactivation, fenêtres de concurrence à traiter, pas de protection côté pièce sans second trigger |

**Décision : A pour les 14 références modifiables** (R01 à R09, R11 à R15). Coût : une contrainte d'unicité sur
`core.attachment` et 14 contraintes ajoutées ; aucun changement de colonne ni de donnée.

**R10 (documents sources du corpus réglementaire) : aucune modification.** Le périmètre de 5C est figé : le contrôle C51
(`tooling/corpus/rules_5c.py`) refuse toute migration postérieure à 0019 qui mentionne le schéma du corpus. Cette colonne
est déjà vérifiée à l'écriture par son trigger. Le seul risque restant, le transfert ultérieur de la pièce, est fermé par
la garde ci-dessous.

**Garde d'immuabilité de l'organisation d'une pièce** (trigger, option B, en complément) :
`attachment_organization_immutable`, BEFORE UPDATE OF `organization_id`, fonction `core.forbid_attachment_organization_change()`.

- SECURITY INVOKER : elle ne lit aucune table, aucun privilège élevé n'est nécessaire ;
- code 42501, le même que le refus RLS préexistant (`rls_audit` R06 reste vert) ;
- elle refuse tout transfert, même d'une pièce citée nulle part. Décision assumée : un transfert entre organisations
  n'est pas une fonction prévue du modèle et se fait par une nouvelle pièce. C'est une restriction nouvelle pour le
  propriétaire de la base seulement ; l'application n'avait déjà pas ce droit.

Les clés simples existantes sont **conservées** : aucune contrainte historique n'est supprimée. Elles deviennent redondantes
avec les clés composites, sans effet sur le comportement.

## D. Migration 0025

Ordre, dans une seule transaction (`migrate.sh` applique chaque fichier avec `psql -1`) :

1. **Verrous**, avant tout contrôle et tenus jusqu'à la validation :
   - `core.attachment` en ACCESS EXCLUSIVE ;
   - les 14 tables référentes en SHARE ROW EXCLUSIVE (lectures permises, écritures bloquées).
2. **Contrôle préalable** : toute référence non NULL doit désigner une pièce existante de la même organisation. En cas
   d'incohérence :
   - exception 23503 avec, par table et colonne, le nombre de lignes et jusqu'à 20 identifiants ;
   - **arrêt** de la migration, rien n'est posé, **aucune correction automatique**.
3. Contrainte d'unicité `attachment_id_organization_key UNIQUE (id, organization_id)`.
4. Les 14 clés composites `*_same_org_fkey` : MATCH SIMPLE, NO ACTION, non différables, validées.
5. Garde d'immuabilité de l'organisation d'une pièce.

Aucune donnée insérée ou modifiée ; aucune fonction `SECURITY DEFINER` créée ; idempotence assurée par le registre de
`migrate.sh` (seconde passe : « déjà appliquée », contrôlée par `test-db.sh`).

## E. Comportements garantis

| Situation | Résultat |
|---|---|
| Référence vers une pièce de la même organisation (INSERT ou UPDATE) | acceptée |
| Référence vers une pièce d'une autre organisation, INSERT | refusée : 23503 (clé composite) ; 42501 si un trigger préexistant refuse avant (R01, R11, R12, R14) |
| Changement de référence par UPDATE vers une pièce d'une autre organisation | refusé : 23503 ; 42501 sur les enregistrements immuables (garde préexistante) |
| Référence NULL | acceptée là où elle l'était ; R06 (`declared_stand_description`) reste NOT NULL ; `data_provenance` garde sa règle « pièce obligatoire sauf déclaration de l'utilisateur » |
| Pièce inexistante | refusée (23503), avec le même code qu'une pièce étrangère : plus d'indice sur l'existence d'une pièce d'une autre organisation |
| Ligne référente déplacée vers une autre organisation alors qu'elle cite une pièce | refusée (23503), même par le propriétaire de la base |
| Ligne référente sans pièce déplacée par le propriétaire | possible (comportement antérieur, hors périmètre) |
| Organisation d'une pièce modifiée | refusée (42501), pour tous les rôles |
| Suppression d'une pièce citée | refusée (23503, NO ACTION) ; pour `gov.data_export`, c'est nouveau (§ K) |
| Garde désactivée (test de défense en profondeur) | une pièce citée par une référence durcie reste intransférable (clé composite) ; une pièce citée seulement par un document source du corpus devient transférable : c'est la justification de la garde |

## F. Tests (`packages/db/test/step5d_d1_16_attachment_hardening.test.sql`)

**92 contrôles**, dans une transaction annulée. Données synthétiques préfixées `d116…`, aucune donnée réelle.

- **Structure** :
  - registre des migrations, empreintes 0001 → 0024, 0023 et 0024 ;
  - contrainte d'unicité ;
  - définition exacte de chacune des 14 clés (colonnes, cible, validée, non différable, sans CASCADE) ;
  - 14 clés simples conservées ;
  - garde et absence de `SECURITY DEFINER` ;
  - triggers préexistants actifs ;
  - cohérence des 15 références dans toute la base de test (D116-C00).
- **Par référence** : même organisation acceptée ; autre organisation refusée ; UPDATE refusé ; NULL selon la règle
  antérieure.
- **`core.data_provenance`** (D116-R04) :
  - pièce valide acceptée, pièce étrangère refusée, pièce inexistante refusée avec le même code ;
  - déclaration de l'utilisateur sans pièce acceptée ; transcription sans pièce toujours refusée ;
  - RLS : B ne voit pas la provenance de A et ne peut pas écrire en son nom ;
  - B ne peut pas citer une pièce de A même en connaissant son identifiant.

  Aucune fonctionnalité auparavant interdite n'est ouverte : citer une pièce de la même organisation était déjà permis.
  0025 rend ce cas sûr.
- **Changements d'organisation** (rôle propriétaire, RLS contournée) : D116-O01 à O15, défense en profondeur comprise.
- **Non-régression RLS** : D116-L01 et L02 ; `rls_audit` R06 et R12 inchangés et verts.
- **Sans effet résiduel** : D116-99.

## G. Auto-contrôle (`packages/db/scripts/selftest-d1-16-mutations.sh`)

Bases jetables seulement (`foret_d116_mut_*`).

- **A. Mutations**, sur un témoin à 92/92 PASS. **22 mutations, toutes détectées** :
  - suppression de chacune des 14 clés composites ;
  - suppression de la garde ; garde vidée de son effet ;
  - clé rendue différable ; clé en ON UPDATE CASCADE ; clé NOT VALID ;
  - suppression de la contrainte d'unicité (CASCADE) ;
  - clé ramenée à l'identifiant seul ;
  - fonction passée en `SECURITY DEFINER`.
- **B. Contrôle préalable** :
  - sur une base 0001 → 0024 contenant une provenance incohérente, 0025 est refusée (23503). Le rapport nomme la table,
    la colonne, le nombre et l'identifiant ; aucune contrainte n'est posée et la donnée est inchangée ;
  - après retrait manuel de l'incohérence par le test, 0025 s'applique.
- **C. Concurrence** : pendant l'application de 0025 (transaction ouverte), une insertion incohérente concurrente est
  bloquée (55P03, délai de verrou). Après validation, elle est refusée (23503). Aucune ligne incohérente.

## H. Intégration aux runners

- `test-db.sh` exécute automatiquement le nouveau fichier `step5d_*` (aucune modification du script).
- `docker/runner/run-db-tests.sh` : une ligne ajoutée en fin de fichier pour l'auto-contrôle D1-16. Aucune autre
  modification ; le correctif du runner hors ligne n'est pas traité.

## I. Résultats locaux (PostgreSQL 16.15 sans PostGIS, 2026-10-08)

Preuves brutes : `docs/step-5/evidence/local-5d-d1-16-2026-10-08/`.

| Chaîne | Résultat |
|---|---|
| Ordre des migrations | OK (36 fichiers) |
| `test-db.sh` | migrations 0001 → 0025 appliquées (spatiales : NOT_EXECUTED_MISSING_POSTGIS, normal sans PostGIS), seconde passe idempotente ; **base 1214/1214 PASS** (1122 avant ce lot + 92 D1-16) ; tests spatiaux non exécutés (PostGIS absent) |
| Contrôles D1-16 | **92/92 PASS** |
| Témoin de vulnérabilité (tests D1-16 sur une base SANS 0025) | 45 FAIL attendus (insertions croisées, transferts, suppression) : la faille existait et les tests la voient |
| Auto-contrôles existants | D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19 : PASS |
| **Auto-contrôle D1-16** | **PASS** : témoin 92/92, **22/22 mutations détectées**, contrôle préalable B1 / B2 conformes, concurrence C conforme |
| Tests unitaires | 245/245 |
| Combes de bout en bout | 26/26 PASS |
| `run-5b` (local) | 290/290 PASS ; BLOCKED 2 **historiques** (B16, B34 : couche SER officielle absente) ; INFO 20 |
| `run-5c` (local, via `run-5da`) | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes figées 12/12 ; **C51 PASS** (0025 ne touche pas le périmètre figé 5C) |
| `run-5da` (local) | PASS : 5D-A1 10/10, inventaire 12/12, auto-contrôle 23/23, empreintes 12/12 après chargement |

Le répertoire `data/` utilisé localement est la copie de travail des lots précédents (hors git), non modifiée.

## J. Validation Docker (exécutée par l'utilisateur le 2026-10-08)

**Résultats réellement obtenus** (vérifiés dans les journaux ; manifeste et empreintes :
`docs/step-5/evidence/docker-5d-d1-16-2026-10-08/MANIFEST.md`, `SHA256SUMS.txt`) :

| Chaîne | Code | Résultats | SHA-256 du journal |
|---|---|---|---|
| `run-4d` | `exit=0` | 36 migrations dans l'ordre ; 0025 APPLIED puis « déjà appliquée » ; **base 1305/1305** ; spatial 21/21, search_path 18/18, positions 7/7, D1b spatial 26/26, C1 spatial 15/15 ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19 ; **D1-16 PASS : témoin 92/92, 22/22 mutations détectées, contrôle préalable et concurrence conformes** ; Combes 26/26 ; harnais 4/4 | `74491033…008f7f` |
| `run-5b` | `exit=0` | 290/290 ; **2 BLOCKED historiques B16, B34** (couche SER officielle absente ; pas des échecs de ce lot) ; 20 INFO ; auto-contrôle 13/13 | `cf6ef340…c82e4b5a` |
| `run-5c` | `exit=0` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12 ; C51 PASS | `084c7706…f587e93b` |
| `run-5da` | `exit=0` | statut 5D-A PASS ; inventaire 12/12 ; auto-contrôle 23/23 ; 5D-A1 10/10 ; empreintes 12/12 | `47b5c673…204593` |

Observations de forme : journaux en UTF-16 avec accents mal décodés, et bloc `NativeCommandError` de PowerShell autour
de `Container foret-db-1 Running` en tête de chaque journal. Sans effet sur les résultats (détail dans le manifeste).

Procédure utilisée (pour une réexécution) :

PowerShell, depuis le dossier du dépôt (même procédure que `DOCKER_PREUVES.md`) :

```powershell
$d = "docs/step-5/evidence/docker-5d-d1-16-$(Get-Date -Format yyyy-MM-dd)"; New-Item -ItemType Directory -Force $d | Out-Null
docker compose run --rm runner run-4d 2>&1 | Tee-Object -FilePath "$d/run-4d.log"; "exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-4d.log" -Append
docker compose run --rm runner run-5b 2>&1 | Tee-Object -FilePath "$d/run-5b.log"; "exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-5b.log" -Append
docker compose run --rm runner run-5c 2>&1 | Tee-Object -FilePath "$d/run-5c.log"; "exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-5c.log" -Append
docker compose run --rm runner run-5da 2>&1 | Tee-Object -FilePath "$d/run-5da.log"; "exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-5da.log" -Append
```

L'image du runner n'a pas à être reconstruite (scripts lus depuis le dépôt monté).

Attendus :

- `run-4d` :
  - ordre des migrations OK (36 fichiers) ; `0025_attachment_fk_hardening` APPLIED, puis « déjà appliquée » en seconde passe ;
  - base **1305/1305** (1213 précédents + 92 D1-16) ;
  - spatial 21/21, search_path 18/18, positions 7/7, D1b spatial 26/26, C1 spatial 15/15 ;
  - auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, **D1-16 : PASS (22/22, B et C conformes)** ;
  - Combes 26/26 ; harnais 4/4.
- `run-5b` : 290/290 ; les 2 BLOCKED **historiques** (B16, B34 : couche SER officielle absente) ne sont pas de nouveaux
  échecs ; 20 INFO ; auto-contrôle 13/13.
- `run-5c` : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12, C51 PASS.
- `run-5da` : PASS.

Un échec de type `ENVIRONMENT_NETWORK_FAILURE` (Corepack / npm) relève de la dette du runner hors ligne, pas de ce lot.

## K. Limites

1. ~~Docker non exécuté~~ : levée le 2026-10-08 (§ J).
2. **R10 (corpus) non durci par clé** : protection par son trigger préexistant à l'écriture et par la garde d'immuabilité
   ensuite. La garde est la seule protection contre un transfert ultérieur de ces pièces (démontré par D116-O12).
3. **Désactivation volontaire** : un superutilisateur ou le propriétaire peut toujours désactiver un trigger ou supprimer
   une contrainte. Aucune protection de base de données n'empêche cela ; les auto-contrôles le détectent dans les tests.
4. **Confidentialité dans la même organisation** : une clé étrangère ne lit pas la RLS. Un collaborateur peut citer
   l'identifiant d'une pièce confidentielle de son organisation qu'il ne peut pas lire. Le comportement est inchangé,
   hors périmètre ; à examiner dans un lot de sécurité sur la confidentialité.
5. **Propriété** non vérifiable pour une pièce (pas de `property_id` sur `core.attachment`, constat D1-17).
6. **`gov.data_export`** : la pièce doit désormais exister, et la suppression d'un fichier cité par un export est refusée
   (NO ACTION). Le cycle de vie des exports (expiration, purge du fichier) n'est pas défini dans le dépôt. Il faudra, le
   moment venu, effacer la référence avant la purge ou décider d'une autre règle (décision ouverte).
7. **Pièces supprimées logiquement** (`deleted_at`) : non traité, comportement antérieur.
8. Les clés simples historiques restent en place (redondantes).

## L. Fichiers

Créés :

- `packages/db/migrations/0025_attachment_fk_hardening.sql`
- `packages/db/test/step5d_d1_16_attachment_hardening.test.sql`
- `packages/db/scripts/selftest-d1-16-mutations.sh`
- `docs/step-5/5D_D1_16_ATTACHMENT_HARDENING.md` (ce document)
- `docs/step-5/evidence/local-5d-d1-16-2026-10-08/` (preuves locales)

Modifiés :

- `docker/runner/run-db-tests.sh` (une ligne d'appel et son commentaire)
- `docs/step-5/STATUS.md` (nouvelle section 5D-D1-16 ; aucune section antérieure réécrite)

## M. Empreintes

| Fichier | SHA-256 |
|---|---|
| `0025_attachment_fk_hardening.sql` | `c688b225510ee1a44f2829533e3aef0ccb73a1b33dd128ab46d11c421320322d` |
| `step5d_d1_16_attachment_hardening.test.sql` | `dfb3572ac03f714eeeaae7b1b952acb4591443f3f8e6b263d947414f8f992fda` |
| `selftest-d1-16-mutations.sh` | `e843f38902bd388c0d9bb05e57c49bdcadc5eb8abb6088bc21b0d94d4982244b` |
| `0023_pedo_foundation.sql` (inchangée) | `59855b6641e94836f22cbac36e640fe15dda29d953a3ba8ffce8830026c09b82` |
| `0024_safe_pedo_references.sql` (inchangée) | `e71a85e1c6f2dbde25ac7325192f9f230c149743f095d5d4c4d5c076bf378830` |
| 35 migrations 0001 → 0024 (liste `sha256sum` triée, avant = après) | identiques fichier par fichier ; registre : `md5(version:sha256)` = `f9a86f3807590e5860b95e9d83276733` (contrôle D116-S01) |
| `5D_C2B1_PEDO_REFERENCE_AUDIT.md` (historique) | `9957f843…` inchangé |
| `5D_C2B2A_SAFE_PEDO_REFERENCES_IMPLEMENTATION.md` (historique) | `b3c6a59e…` inchangé |

## N. Décisions ouvertes

- ~~Docker~~ : fait le 2026-10-08 (§ J).
- `gov.data_export` : règle de purge d'un fichier d'export (§ K.6).
- Confidentialité intra-organisation des pièces citées (§ K.4) : lot de sécurité éventuel.
- Suppression des clés simples redondantes : non nécessaire ; à ne faire que dans un lot dédié, si souhaité.
