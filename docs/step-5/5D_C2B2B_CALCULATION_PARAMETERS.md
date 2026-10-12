# 5D-C2b2b — lot technique T1 : paramètres explicites des calculs et empreinte du calcul (0026)

Date : 2026-10-08. Migration : `packages/db/migrations/0026_pedo_calculation_parameters.sql` (additive).

## 0. Statut

**5D-C2b2b-T1 : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

- Validation Docker exécutée par l'utilisateur sur son poste Windows le 2026-10-08 : `run-4d`, `run-5b`, `run-5c`,
  `run-5da`, tous `exit=0` (§ G). Journaux, manifeste et empreintes : `docs/step-5/evidence/docker-5d-c2b2b-t1-2026-10-08/`.
- Statut précédent (même jour) : PARTIEL — validé localement (PostgreSQL 16.15 sans PostGIS), Docker en attente (§ E).

- 5D-C2b2b reste **EN COURS** : D-19, Bruand 2004 et RP 2008 restent bloqués (§ F).
- Aucune méthode n'est rendue exécutable. D-19 et les deux méthodes Bruand restent METADATA_ONLY / NON_EXECUTABLE.
- Aucune donnée scientifique ajoutée : aucun coefficient, seuil, tableau, géométrie ou résultat pédologique.
- Aucune validation pédologique, juridique ou humaine n'est simulée.
- La clôture 5D-D1-16 est intacte : 0025 inchangée et tests D1-16 92/92.

## A. Existant vérifié : garanties déjà présentes (aucun code ajouté)

| Garantie | Où | Tests qui la prouvent |
|---|---|---|
| Adoption d'une méthode par l'organisation, décideur posé par la base, motif obligatoire, une adoption active | 0023 `pedo_method_adoption`, `stamp_pedo_decision` | C2A-A01 à A04 |
| Version de méthode immuable (contenu), cycle de vie seul modifiable, aucune suppression | 0023 `ref.guard_pedo_reference` | C2A-R01 à R06 ; C2BB-M11 |
| Exécution refusée si la méthode n'est pas adoptée, pas un calcul, remplacée ou abandonnée | 0023 `before_pedo_record` | C2A-K00, C2A-H11 |
| Méthode METADATA_ONLY : seul un résultat NON_EVALUABLE peut la citer | 0023 `before_pedo_record` | C2A-K01, C2A-K17, C2B2A-M01, C2B2A-M02 ; C2BB-V07, C2BB-V08 |
| NON_EVALUABLE porte toujours un motif ou des critères manquants ; 0 ≠ inconnu | contrainte `pedo_calc_value` | C2A-K02, C2A-K03, C2A-K16 |
| Empreinte des entrées (`inputs_hash`) posée par la base | `before_pedo_record` | C2A-K02 |
| Exécution immuable | `forbid_mutation` | C2A-H09 ; C2BB-P11 |
| Valeur calculée immuable ; correction = nouvel enregistrement motivé, même source | `guard_soil_record`, `before_pedo_record` | C2A-H01 à H05, C2A-H12 ; C2BB-L01 |
| RU de profil : seules des RU d'horizon actives du profil, sans extrapolation | `before_pedo_record` | C2A-K18b, C2A-K19 |
| Éléments grossiers : base VOLUME seulement, surface de planche refusée | contrainte `pedo_calc_coarse_volume` | C2A-K10, C2A-K11 |
| Classe de texture sans tolérance de somme établie → impossible en COMPUTED | `before_pedo_record` | C2A-K01, C2A-K07, C2A-S10 |

## B. Lacunes réelles constatées (avant 0026)

Les tests de ce lot ont été exécutés sur une base **sans 0026** : 33 contrôles sur 45 échouent. Les lacunes sont donc
démontrées, pas supposées.

1. **`pedo_calculation_run.parameters` n'était contrôlé par rien.**
   - Une exécution acceptait n'importe quel paramètre, même non déclaré, y compris `fc_potential` sur Bruand
     actuel (C2BB-P10).
   - Une exécution d'une méthode exécutable qui exige un paramètre était acceptée sans lui (C2BB-P01).
2. **Aucune déclaration de paramètre possible dans une version de méthode.**
   - Rien ne permettait d'exprimer « paramètre obligatoire, codes admis, sans défaut ».
   - Une valeur par défaut aurait pu être cachée dans la spécification (C2BB-M02).
3. **Paramètres, version de méthode et moteur non figés dans le résultat.**
   - `inputs_hash` ne couvre que `inputs_snapshot`.
   - Deux calculs avec des θ différents mais les mêmes entrées avaient la même empreinte, et le θ n'était lisible
     qu'en remontant à l'exécution.
4. **Corrections et agrégats.**
   - Une correction pouvait changer de paramètre.
   - Une RU de profil pouvait mélanger des RU d'horizon calculées avec des θ différents (risques 3 et 4 du § F.7 du
     document C2b2b).

## C. Ce qui est ajouté (0026)

| N° | Mécanisme | Règle |
|---|---|---|
| 1 | `ref.check_pedo_method_parameters()`, déclencheur `pedo_method_version_parameters` | `specification.parameters` (facultatif) : objet non vide ; nom `^[a-z][a-z0-9_]*$` ; `required` booléen obligatoire ; `allowed` liste non vide de codes textuels distincts ; seules les clés `required`, `allowed`, `description` ; **`default` refusé** ; réservé aux méthodes de calcul |
| 2 | `core.check_pedo_run_parameters()`, déclencheur `pedo_calculation_run_c_parameters` (après les contrôles de 0023) | `parameters` objet ; aucun paramètre non déclaré ; valeur textuelle parmi `allowed` ; **paramètre requis exigé seulement si la méthode est exécutable** (SPECIFICATION_LOADED) ; aucune valeur injectée par la base |
| 3 | colonnes `calculation_context` et `calculation_fingerprint` de `core.pedo_calculated_value` ; `core.freeze_pedo_calculation_context()`, déclencheur `pedo_calculated_value_c_context` | **contexte posé par la base, jamais fourni** : méthode (id, code, version, statut de contenu), moteur, paramètres, exécution ; empreinte = SHA-256 de `{spec: pedo-calc-fingerprint/1, inputs_hash, contexte sans identifiant d'exécution}` (reproductible) |
| 4 | même fonction | correction : mêmes paramètres que la valeur remplacée (un autre θ = un autre calcul) ; RU de profil non NON_EVALUABLE : toutes les RU d'horizon sommées ont les mêmes paramètres et un contexte figé |

Toutes les fonctions sont SECURITY INVOKER. Aucune donnée n'est créée ni modifiée.

Les valeurs antérieures à 0026 gardent un contexte NULL : il n'y en a aucune en base réelle, car les calculs
pédologiques ne sont pas encore utilisés.

**Application à la décision P1 (Bruand)** : ce lot ne déclare rien sur les méthodes Bruand existantes, dont le contenu
est immuable et qui restent METADATA_ONLY. La future version exécutable (nouvelle ligne de `ref.pedo_method_version`)
déclarera :

```json
"parameters": {"fc_potential": {"required": true, "allowed": ["<code θ1,5>", "<code θ2,0>"]}}
```

Les codes définitifs seront fixés avec la spécification de la méthode, avec ses tableaux et ses droits établis.
Aucun code n'est choisi ici : les tests utilisent `THETA_1_5_TEST` et `THETA_2_0_TEST` sur des méthodes TEST_ONLY
annulées en fin de fichier.

## D. Tests

- `packages/db/test/step5d_c2b2b_calculation_parameters.test.sql` : **45 contrôles**.
  - Structure : S01 à S04.
  - Déclarations : M01 à M11, dont 10 déclarations invalides.
  - Exécutions : P01 à P11.
  - Contexte et empreinte : V01 à V13, dont V10b ; corrections et RU de profil.
  - Immuabilité et RLS : L01, L02.
  - Annulation : C2BB-99.
- Base sans 0026 : 33 FAIL (lacunes démontrées).
- `packages/db/scripts/selftest-c2b2b-mutations.sh` : **16 mutations**.
  - Déclencheurs supprimés ; valeur par défaut acceptée ; liste `allowed` non vérifiée ; requis non exigé.
  - Paramètre non déclaré accepté ; valeur non vérifiée ; **défaut implicite injecté** ; requis exigé même en
    METADATA_ONLY.
  - Contexte fourni par le client conservé ; empreinte sans paramètres ; correction changeant de θ ; mélange dans
    une RU de profil.
  - Fonction passée en SECURITY DEFINER ; `fc_potential` déclaré de force sur Bruand actuel.
- Intégration :
  - `test-db.sh` prend le fichier automatiquement ;
  - `docker/runner/run-db-tests.sh` reçoit une ligne pour l'auto-contrôle ;
  - le correctif du runner hors ligne n'est pas traité.

## E. Résultats locaux

Preuves : `docs/step-5/evidence/local-5d-c2b2b-t1-2026-10-08/`. Exécution locale, **pas une validation Docker**.

| Chaîne | Résultat |
|---|---|
| Ordre des migrations | OK (37 fichiers) |
| `test-db.sh` | 0001 → 0026 appliquées (spatiales : NOT_EXECUTED_MISSING_POSTGIS, normal sans PostGIS), seconde passe idempotente ; **base 1259/1259** (1214 + 45) |
| Contrôles C2b2b T1 | **45/45** ; sur une base sans 0026 : 33 FAIL (lacunes démontrées) |
| Auto-contrôle C2b2b (0026) | **PASS : témoin 45/45, 16/16 mutations détectées** |
| Auto-contrôles existants | D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, **D1-16 22/22 avec contrôle préalable et concurrence conformes** |
| Tests existants touchant 0023, 0024 et 0025 | C2a 120/120, C2b2a 91/91, D1-16 92/92, inchangés et verts avec 0026 |
| Unitaires | 245/245 |
| Combes de bout en bout | 26/26 |
| `run-5b` (local) | 290/290 ; 2 BLOCKED historiques (B16, B34) ; 20 INFO |
| `run-5c` (local) | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12, C51 PASS |
| `run-5da` (local) | PASS |

Empreintes :

| Fichier | SHA-256 |
|---|---|
| 0026 | `d7a94f9bf949aed718a638b3debe695d1156839d177114aaa16382ac4301c700` |
| 0023, 0024, 0025 (inchangées) | `59855b66…`, `e71a85e1…`, `c688b225…` |
| test C2b2b T1 | `1ecfde88dce6e77af523db4146053d1addc5cee4d2757d13fe2eabe1cdf6404c` |
| auto-contrôle C2b2b | `639737c8a9f61a13b2fc88b4481f05825e7eb17cb4d18ffce3e05e1ed241e009` |

## F. Blocages toujours ouverts (inchangés)

| Sujet | Blocage | Nature |
|---|---|---|
| D-19 (triangle Aisne / Jamagne, 15 classes) | variante, géométrie numérique, règle des points frontières, nomenclature A / ALS non établies ; source primaire non obtenue | scientifique et documentaire |
| Bruand 2004 | tableaux non chargés ; droits de transcription, stockage et exploitation non obtenus ; lien avec D-19 non établi ; codes définitifs de `fc_potential` à fixer avec la spécification | scientifique et juridique |
| Correction des éléments grossiers | aucune méthode adoptée | scientifique |
| Tolérance de somme granulométrique | aucune règle sourcée | scientifique |
| RP 2008 | droits de reproduction non obtenus ; minimum fonctionnel non chargé | juridique |
| Demandes de droits | brouillons non envoyés, aucun contact | décision utilisateur |

## G. Validation Docker (exécutée par l'utilisateur le 2026-10-08)

Résultats réellement obtenus, vérifiés dans les journaux (`MANIFEST.md`, `SHA256SUMS.txt`) :

| Chaîne | Code | Résultats | SHA-256 du journal |
|---|---|---|---|
| `run-4d` | `exit=0` | 37 migrations dans l'ordre ; 0026 APPLIED puis « déjà appliquée » ; **base 1350/1350** (dont C2b2b-T1 45/45) ; spatial 21/21, search_path 18/18, positions 7/7, D1b 26/26, C1 15/15 ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22 ; **C2b2b PASS : témoin 45/45, 16/16 mutations détectées** ; Combes 26/26 ; harnais 4/4 | `19bb4c6c…7f31ae5` |
| `run-5b` | `exit=0` | 290/290 ; **2 BLOCKED historiques B16, B34** (pas des échecs de ce lot) ; 20 INFO ; auto-contrôle 13/13 | `2ee254b6…b15d5f` |
| `run-5c` | `exit=0` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12 ; C51 PASS | `b11e3cc5…1275727` |
| `run-5da` | `exit=0` | statut 5D-A PASS ; inventaire 12/12 (632 entrées) ; auto-contrôle 23/23 ; 5D-A1 10/10 ; empreintes 12/12 | `e5843e47…70129bb94` |

Observations de forme seulement : journaux UTF-16, accents mal décodés, bloc `NativeCommandError` PowerShell en tête
(détail dans le manifeste).

Procédure utilisée (pour une réexécution) :

```powershell
$d = "docs/step-5/evidence/docker-5d-c2b2b-t1-$(Get-Date -Format yyyy-MM-dd)"; New-Item -ItemType Directory -Force $d | Out-Null
docker compose run --rm runner run-4d 2>&1 | Tee-Object -FilePath "$d/run-4d.log"; "exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-4d.log" -Append
docker compose run --rm runner run-5b 2>&1 | Tee-Object -FilePath "$d/run-5b.log"; "exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-5b.log" -Append
docker compose run --rm runner run-5c 2>&1 | Tee-Object -FilePath "$d/run-5c.log"; "exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-5c.log" -Append
docker compose run --rm runner run-5da 2>&1 | Tee-Object -FilePath "$d/run-5da.log"; "exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-5da.log" -Append
```

Comptes attendus (tous obtenus le 2026-10-08) :

- `run-4d` :
  - 37 migrations dans l'ordre ; 0026 APPLIED puis « déjà appliquée » ;
  - **base 1350/1350** (1305 + 45) ;
  - auto-contrôles inchangés (D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22) et
    **C2b2b PASS 16/16** ;
  - spatial inchangé ; Combes 26/26 ; harnais 4/4.
- `run-5b` : 290/290 avec les 2 BLOCKED historiques B16 et B34.
- `run-5c` : 38, 44, 44, 52, empreintes 12/12, C51 PASS.
- `run-5da` : PASS.

## H. Limites

1. Le mécanisme est générique : il ne dit rien de la validité scientifique d'un paramètre.
2. Une méthode METADATA_ONLY peut être exécutée sans son paramètre requis. C'est voulu (décision P1) : elle ne
   produit que du NON_EVALUABLE.
3. Les valeurs antérieures à 0026 n'ont pas de contexte figé (aucune en base réelle).
4. L'empreinte n'inclut pas l'enregistrement source, par conception : deux sources aux mêmes entrées ont la même
   empreinte de calcul. La source reste tracée par `source_record_id` et `source_lineage_id`.
5. La règle « correction = mêmes paramètres » s'applique aux corrections. Comparer θ1,5 et θ2,0 se fait par deux
   lignées distinctes.
