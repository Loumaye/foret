# 5D-D2c — Lot B : garde contre la sélection automatique de tarif de `@foret/dendro`

Date : 2026-10-14. Branche : `feat/d2c-dendro-guard` (depuis le commit documentaire `a51c532` de
`research/d2c-tarifs-reels`). Décision appliquée : **Q-T5** (`5D_D2C_DECISIONS_METIER.md` § 2). Statut : **développé et
testé localement ; NON COMMITÉ** (en attente de l'examen de François) ; validation Docker : voir § 8.

## 1. Objet et périmètre

Q-T5 : conserver provisoirement l'ancien moteur pour préserver les résultats historiques validés ; interdire son mécanisme de
sélection automatique de tarif dans tous les nouveaux parcours de cubage ; ajouter des tests de garde détectant les appels
interdits ; documenter l'ancien chemin comme déprécié pour les nouveaux calculs ; neutraliser le risque **avant** de brancher
l'orchestrateur D2c.4.

**Ce lot ne modifie aucun moteur** (`@foret/dendro`, `@foret/volume-tariff`, `@foret/cubage`, `@foret/caliper-inventory` :
sources inchangées), aucune migration, aucune donnée (`data/`), aucun résultat historique figé, aucune formule, aucun tarif,
aucune convention d'écorce. Il n'écrit pas l'orchestrateur D2c.4. Il **ne traite pas R-11** (devenir du catalogue 0010
`ref.volume_tariff_version`, non arbitré) : la garde porte sur le code, pas sur le catalogue.

## 2. Mécanisme historique visé (localisation vérifiée à `a51c532`)

| Symbole | Défini dans | Effet | Utilisateurs constatés |
|---|---|---|---|
| `selectTariff` | `packages/volume-tariff/src/tariff.ts:73` | **choisit seul** un tarif ACTIVE parmi ceux fournis | `packages/dendro/src/volume.ts:2,28` ; test `packages/volume-tariff/test/tariff.test.ts` |
| `computeVolume` | `packages/dendro/src/volume.ts:9` | volume à l'hectare par `selectTariff` | `packages/dendro/src/compute.ts:9,78` ; réexporté par `packages/dendro/src/index.ts:7` |
| `computeInventoryUnit` | `packages/dendro/src/compute.ts:19` | indicateurs dendrométriques ; appelle `computeVolume` (sélection automatique dès que `input.volume` est fourni) | réexporté par `index.ts:8` ; tests `packages/dendro/test/helpers.ts`, `methods.test.ts`, `validation.test.ts` ; test `packages/caliper-inventory/test/caliper.test.ts:8,218` (CAL-42) |

Aucun outil de production (`tooling/`) ni aucun paquet `src/` hors du moteur historique n'appelle ces symboles. Les seules
autres mentions sont des **chaînes et expressions régulières de tests** qui vérifient leur absence
(`caliper.test.ts:278`, `cubage.test.ts:326`) : elles ne sont pas des usages.

Vérification de CAL-42 (`caliper.test.ts:218`) : l'appel transmet `inventoryUnitId`, `protocol`, `speciesCatalog` et
`plots`, **sans** `volume` ; `computeVolume` reçoit alors `undefined` et rend `NO_ACTIVE_TARIFF` sans appeler `selectTariff`.
Le test compare seulement N/ha et G/ha du moteur compas à ceux de `dendro`. Cette vérification historique est utile ; elle
est autorisée **nominativement**, avec la contrainte « appel sans argument `volume` » contrôlée par la garde.

## 3. Fonctionnement de la garde

Fichiers : `tooling/guard/dendro-guard.ts` (analyse, sans effet de bord), `tooling/guard/dendro-guard-policy.ts`
(politique et exceptions), `tooling/check-dendro-guard.ts` (lanceur), `tooling/guard/dendro-guard.test.ts` (tests DG-*),
`tooling/guard/selftest-dendro-guard-mutations.sh` (auto-contrôle par mutations).

Le lanceur lit **tous** les fichiers `.ts .tsx .mts .cts .js .jsx .mjs .cjs` du dépôt (hors `node_modules`, `.git`, `data`,
copies temporaires `.mut`, `__pycache__`) et **tous** les `package.json`. Code de sortie 0 sans violation, 1 sinon, avec un
message par violation (fichier, ligne, symbole, module, renvoi vers `@foret/cubage` et ce document).

L'analyse n'est **pas une recherche de texte** : un analyseur lexical retire commentaires, chaînes et expressions régulières,
découpe les gabarits (le contenu des `${…}` est analysé comme du code), puis lit les jetons. Trois couches indépendantes :

1. **Accès aux modules** : `import` nommé (alias compris), par défaut, d'espace de noms, `import x = require(…)`,
   `require(…)`, `import(…)` dynamique, `export { … } from`, `export * from`, `export * as … from`, vers `@foret/dendro` ou
   `@foret/volume-tariff` **ou vers leurs sources par chemin relatif ou absolu**. Les symboles interdits sont
   `computeVolume`, `computeInventoryUnit` (dendro) et `selectTariff` (volume-tariff). Un accès non nominatif (espace de
   noms, défaut, `require`, `export *`, import dynamique) est refusé hors exception, car il donnerait accès aux symboles
   interdits. Un spécificateur calculé (`import(x)`, `require(nom)`) et `createRequire` sont refusés partout : leur cible ne
   peut pas être vérifiée. Les imports de **type seulement** et les symboles non interdits (ex. `basalAreaM2`) restent libres.
2. **Balayage des identifiants** : tout identifiant `computeVolume`, `computeInventoryUnit` ou `selectTariff` dans un fichier
   sans exception pour ce symbole est refusé (couvre `objet.selectTariff(…)`, un moteur transmis en paramètre, etc.).
3. **Dépendances déclarées** : tout `package.json` qui dépend de `@foret/dendro` ou `@foret/volume-tariff` sans exception de
   dépendance est refusé (aucun nouveau paquet ne peut s'y brancher).

Codes de violation : `FORBIDDEN_IMPORT`, `FORBIDDEN_REEXPORT`, `OPAQUE_MODULE_ACCESS`, `UNVERIFIABLE_DYNAMIC_ACCESS`,
`FORBIDDEN_IDENTIFIER`, `CONSTRAINT_VIOLATED`, `STALE_EXCEPTION`, `FORBIDDEN_DEPENDENCY`, `STALE_DEPENDENCY_EXCEPTION`,
`LEXER_ERROR` (un fichier que l'analyseur ne sait pas lire est refusé, jamais ignoré).

## 4. Exceptions historiques autorisées (liste exacte, `dendro-guard-policy.ts`)

Toutes sont **nominatives** (fichier, module, forme d'accès, symboles) ; aucun motif de chemin ; **aucune exception globale pour
les tests**. Une exception sans usage correspondant est refusée (`STALE_EXCEPTION`), pour que la liste reste exacte.

| # | Fichier | Accès autorisé | Catégorie | Justification |
|---|---|---|---|---|
| 1 | `packages/volume-tariff/src/tariff.ts` | définition de `selectTariff` | moteur historique | définition, non modifiée |
| 2 | `packages/volume-tariff/src/index.ts` | `export *` (types, tarif) | moteur historique | API publique historique |
| 3 | `packages/dendro/src/volume.ts` | import de `selectTariff` | moteur historique | seul appelant de `selectTariff` |
| 4 | `packages/dendro/src/volume.ts` | définition de `computeVolume` | moteur historique | définition, non modifiée |
| 5 | `packages/dendro/src/compute.ts` | import de `computeVolume` | moteur historique | `computeInventoryUnit` historique |
| 6 | `packages/dendro/src/compute.ts` | définition de `computeInventoryUnit` | moteur historique | définition, non modifiée |
| 7 | `packages/dendro/src/index.ts` | réexportation de `computeVolume`, `computeInventoryUnit` | moteur historique | API publique historique ; tout nouvel import reste refusé |
| 8 | `packages/dendro/src/index.ts` | `export * from './types.ts'` | moteur historique | types seulement |
| 9 | `packages/volume-tariff/test/tariff.test.ts` | import de `selectTariff` | test historique | tests T* du moteur de tarifs lui-même |
| 10 | `packages/dendro/test/helpers.ts` | import de `computeInventoryUnit` | test historique | tests D-* du moteur historique, chemin volume compris |
| 11 | `packages/dendro/test/methods.test.ts` | import de `computeInventoryUnit` | test historique | non-régression |
| 12 | `packages/dendro/test/validation.test.ts` | import de `computeInventoryUnit` | test historique | non-régression |
| 13 | `packages/caliper-inventory/test/caliper.test.ts` | import de `computeInventoryUnit`, **appel sans `volume` seulement** | test historique | CAL-42 (N/ha, G/ha identiques à dendro) |

Pour l'exception 13, chaque usage doit être un appel `computeInventoryUnit({ … })` dont l'objet littéral ne contient ni clé
`volume` (y compris abrégée ou entre guillemets), ni décomposition `...`, ni clé calculée ; tout autre usage (référence
transmise, argument variable) est refusé (`CONSTRAINT_VIOLATED`).

Exceptions de dépendance : `@foret/caliper-inventory` → `@foret/dendro` (`basalAreaM2` seulement : la couche symboles refuse le
reste) ; `@foret/dendro` → `@foret/volume-tariff` (moteur historique) ; `@foret/testing` → `@foret/volume-tariff` (fixture,
import de type seulement). `@foret/cubage` ne dépend d'aucun des deux.

**Ajouter une exception exige une décision explicite de François.**

## 5. Politique de dépréciation

- L'ancien chemin volume (`computeVolume`, `computeInventoryUnit` avec `volume`, `selectTariff`) est **déprécié pour tout
  nouveau calcul**. Il reste exécutable pour les résultats historiques et leurs tests, sans changement de comportement.
- Tout nouveau parcours de cubage utilise `@foret/cubage` (choix explicite de la méthode, du tarif et du numéro).
- Les sources du moteur historique ne portent pas (encore) de mention de dépréciation : les modifier n'était pas nécessaire au
  lot B. Proposition, à décider : une mention en commentaire dans `dendro/src/volume.ts` lors du lot qui préparera sa
  migration ou sa suppression (Q-T5), après vérification que les empreintes historiques n'en dépendent pas.

## 6. Intégration aux vérifications

| Commande | Ajout |
|---|---|
| `pnpm check:dendro-guard` (`package.json`) | lance `node tooling/check-dendro-guard.ts` |
| `tooling/phase-a-run-all.sh` | étape « dendro guard » après la pureté ; sortie dans `docs/phase-a/results/dendro-guard.txt` |
| `docker/runner/run-db-tests.sh` (donc **`run-4d`**) | garde après l'ordre des migrations (une violation arrête le passage), puis `tooling/guard/selftest-dendro-guard-mutations.sh` après les auto-contrôles D2c |

`run-5b`, `run-5c` et `run-5da` n'exécutent pas `run-db-tests.sh` : ils ne sont pas modifiés et ne lancent pas la garde ; ils
servent ici de non-régression.

Fichiers de résultats régénérés par ces commandes (dans `docs/phase-a/results/`, déjà suivis par Git pour les autres
contrôles) : `dendro-guard.txt` et `dendro-guard-mutation-selftest.txt` (nouveaux), plus les fichiers existants réécrits
par chaque passage. Ce sont des **sorties**, distinctes des modifications de code du lot.

## 7. Tests

**DG-01 à DG-26** (`node --test tooling/guard/dendro-guard.test.ts`) :

| Id | Vérification |
|---|---|
| DG-01 | le dépôt réel respecte la garde (lanceur réel, exceptions exactes) |
| DG-02 / DG-03 | nouvel import de `computeVolume` / `selectTariff` refusé, message explicite (ligne, symbole, renvoi `@foret/cubage`) |
| DG-04 | alias refusé |
| DG-05 | espace de noms + accès par propriété refusés (deux couches) |
| DG-06 | import par défaut, import dynamique littéral (chaîne, gabarit) refusés |
| DG-07 | spécificateur calculé, `require(nom)`, `createRequire` refusés |
| DG-08 | `require('…')` et `import x = require('…')` refusés |
| DG-09 | réexportation nommée, `export *`, `export * as` refusées |
| DG-10 | chemins relatifs ou absolus vers les sources de dendro / volume-tariff refusés |
| DG-11 | identifiant interdit sans import refusé |
| DG-12 | commentaires, chaînes, gabarits fixes, expressions régulières, divisions : aucun faux positif |
| DG-13 | expression `${…}` d'un gabarit analysée comme du code |
| DG-14 / DG-15 | imports de type et symboles non interdits (`basalAreaM2`) autorisés |
| DG-16 | exception CAL-42 : appel sans `volume` accepté |
| DG-17 | exception CAL-42 : `volume` (normal, abrégé, entre guillemets), `...`, clé calculée, argument variable, référence indirecte refusés |
| DG-18 | une exception ne couvre ni un autre fichier ni un autre symbole |
| DG-19 | exception périmée refusée |
| DG-20 | nouvelle dépendance vers les paquets surveillés refusée ; exception de dépendance périmée refusée |
| DG-21 | fichier illisible refusé |
| DG-22 | `{ import: … }`, `import.meta` : pas de faux accès |
| DG-23 | analyseur : gabarits imbriqués, échappements, numéros de ligne |
| DG-24 | politique réelle : exceptions nominatives et justifiées ; tests autorisés limités aux 5 fichiers listés ; contrainte CAL-42 présente |
| DG-25 | lanceur sur un dépôt temporaire contenant un nouveau parcours appelant `computeVolume` : code 1, violation `FORBIDDEN_IMPORT` à la bonne ligne |
| DG-26 | `@foret/cubage` reste disponible (moteur, `compareCubage`) et son import est autorisé |

**Auto-contrôle par mutations G01 à G20** (`bash tooling/guard/selftest-dendro-guard-mutations.sh`) : chaque mutation affaiblit
la garde dans une copie jetable (liste des symboles, espace de noms, spécificateur calculé, `require`, chemins relatifs,
balayage des identifiants, exceptions périmées, contrainte CAL-42, dépendances, exception étendue à tout fichier, expressions
régulières, commentaires, gabarits, exception élargie à un répertoire, contrainte retirée, code de sortie, répertoire `packages`
ignoré, fichier illisible ignoré, réexportations ignorées, imports nommés pris pour des types) ; les tests doivent échouer.

## 8. Résultats (2026-10-14)

**Environnement de l'assistant (copie de travail dont le code est identique au dépôt de François, vérifié par empreintes ;
PostgreSQL 16 + PostGIS local) — ce n'est PAS une validation Docker.**

Référence relevée **avant** toute modification : vérification de types 0 erreur ; pureté sans violation ; ordre des
migrations OK (47) ; tests unitaires **353/353** PASS. Références Docker de `1f8964d` (`5D_D2C_CLOTURE.md`) : `run-4d` base
1821/1821, D2c 20/20, compas + cubage 29/29, Combes 26/26 ; `run-5b` 290/290 (2 BLOCKED préexistants), 13/13 ; `run-5c`
38/44/44/52, empreintes figées 12/12 ; `run-5da` 10/10, 12/12, 23/23, 12/12.

| Contrôle (après lot B) | Code de sortie | Résultat |
|---|---|---|
| Vérification de types (`tsc`, types Node reliés comme le fait `phase-a-env.sh`) | 0 | 0 erreur |
| Pureté du cœur | 0 | aucune violation |
| Ordre des migrations | 0 | OK (47 fichiers, aucune migration ajoutée) |
| Tests unitaires des paquets | 0 | **353/353** PASS (inchangés ; CAL-42 et tests historiques de dendro / volume-tariff compris) |
| Garde sur le dépôt (`node tooling/check-dendro-guard.ts`) | 0 | 121 fichiers, 19 package.json, 13 exceptions utilisées, **aucune violation** |
| Garde sur le dépôt de François (exécutée sur sa machine, Node 22) | 0 | mêmes chiffres, aucune violation |
| Tests DG-01 à DG-26 | 0 | **26/26** PASS |
| Auto-contrôle par mutations de la garde | 0 | témoin 26/26 ; **20/20 mutations détectées** |
| Équivalent local de `run-4d` (étapes de `run-db-tests.sh` puis `run-combes-e2e.sh`, garde comprise) | 0 | base **1821/1821** ; spatial 21/21 ; tous les auto-contrôles historiques PASS (dont D2b.1 32/32, D2c 20/20, compas + cubage 29/29, mesure 12/12 et 18/18) ; garde 20/20 ; Combes **26/26** (CE08, CE12, CE14 : empreintes identiques à la référence) ; harnais 4/4 |
| Équivalent local de `run-5da` (enchaîne `run-5c`) | 0 | 5C T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées **12/12** ; 5D-A1 10/10 ; inventaire 12/12 ; 23/23 altérations ; empreintes figées 12/12 après chargement |
| Équivalent local de `run-5b` | 1 puis 0 | 1er passage interrompu dans `tooling/e2e/combes-chain.sh:43` (`pdftotext -v \| head -1` sous `pipefail`, script préexistant non modifié, sans lien avec la garde) ; 2e passage identique : **290/290** PASS, BLOCKED 2 (B16, B34 préexistants), INFO 20 ; auto-contrôle 5B **13/13** |

**Docker : NON EXÉCUTÉ** (aucun Docker dans l'environnement de l'assistant). À lancer par François, une commande à la fois :

```
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

Attendu : `run-4d` comme la référence, avec en plus « Garde dendro … Aucune violation » au début et « AUTO-CONTRÔLE garde
dendro : PASS (… 20/20 mutations détectées) » après l'auto-contrôle compas + cubage ; `run-5b`, `run-5c`, `run-5da` identiques
à la référence. Ces passages réécrivent des fichiers de résultats suivis par Git (`docs/phase-a/results/`, `docs/step-4/results/e2e/`,
`docs/step-5/results/…`) : ce sont des sorties, à distinguer du code du lot B.

## 9. Limites

- Analyse statique du dépôt : du code construit à l'exécution (`eval`, `new Function` sur une chaîne) n'est pas analysable ;
  `eval` et `Function` sont déjà interdits dans les paquets purs par `check-purity.ts`, pas dans `tooling/`.
- Fichiers exclus : `node_modules`, `.git`, `data/`, copies `.mut`, `__pycache__`. Un code placé dans `data/` n'est pas analysé
  (le dossier contient des données, pas du code exécuté par l'application).
- Les fichiers historiques autorisés (exceptions 1 à 8) peuvent eux-mêmes être modifiés : une nouvelle fonction ajoutée
  **dans** `volume.ts` ou `compute.ts` qui envelopperait `computeVolume` sous un autre nom ne serait pas détectée par la couche
  identifiants. Toute modification de ces fichiers doit donc être examinée ; une empreinte figée de ces fichiers pourrait être
  ajoutée plus tard (non faite : elle bloquerait aussi la future migration prévue par Q-T5).
- L'analyseur lexical couvre la syntaxe TypeScript / JavaScript utilisée dans le dépôt ; une construction qu'il ne sait pas
  lire provoque un refus (`LEXER_ERROR`), jamais une acceptation silencieuse.
- La garde ne vérifie pas le catalogue SQL 0010 ni les données (R-11, hors lot).

## 10. Questions encore ouvertes (inchangées)

R-01 à R-11 (`5D_D2C_DECISIONS_METIER.md` § 4) restent ouvertes ; le lot B n'en tranche aucune. Les 19 décisions restent
prioritaires. Le cubage n'est qu'une partie de l'application PSG ; stations, pédologie, SRGS, génération PSG restent à
poursuivre, et **le chantier flore reste très incomplet** (un très grand nombre d'espèces végétales manque au catalogue).
