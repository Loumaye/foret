# Étape 4D — automatisation des chaînes Combes et non-régression

Statut : **VALIDÉE** (Docker PostGIS, 2026-10-03 ; preuve `docs/step-4/evidence/docker-postgis-4d-2026-10-03/`).

Périmètre : rendre reproductibles et vérifiables sans étape manuelle les chaînes exécutées jusqu'ici comme
outils de développement (reconstruction foncière, import 4B, calcul 4C). Hors périmètre : moteur sylvicole,
règles CNPF/SRGS.

## 1. Sources

Les sources Combes ne sont jamais versionnées (`data/` est ignoré). Elles sont identifiées par leur SHA-256
dans `tooling/e2e/combes-sources.sha256` :

| Fichier (relatif à `data/combes/`) | Rôle |
| --- | --- |
| `PSG_Domaine_des_Combes_ANONYMISE.pdf` | PSG anonymisé fourni par l'utilisateur |
| `pages/p01.txt` … `p21.txt` | texte de référence du PSG (`pdftotext -layout`, poppler 24.02), base de l'étape 3 validée |
| `inventaire/Fiche_dinventaire.xlsx` | classeur d'inventaire fourni par l'utilisateur |
| `decisions-2026-10-03.sql` | décisions de l'utilisateur (codes INSEE, préfixe cadastral) transcrites |

Les pages sont aussi régénérées depuis le PDF à chaque passage et comparées à la référence (CE95, information) :
une autre version de pdftotext peut produire un texte différent ; la chaîne utilise toujours la référence.

## 2. Chaîne (`tooling/e2e/combes-chain.sh <sources> <travail> <base>`)

1. Pages du PSG (référence + régénération), extraction foncière (`combes-extract.ts`).
2. Base neuve : migrations (dont spatiales si PostGIS), organisation pilote, comptes d'import et pilote.
3. Reconstruction foncière (chemin applicatif) et décisions utilisateur ; export lu en base.
4. Import 4B : extraction exhaustive du classeur, plan d'import, inférence de la règle de total, référentiels
   (D1/D2), estimateurs 4C, chargement, export, concordance classeur ↔ base.
5. Calcul 4C : empreinte des tables 4B, exécution `strict`, exécution `usable_plots_only`, recalcul à blanc,
   empreinte 4B après, export, comparaison à sujet compatible, contrôles K, rapport.

`rebuild-combes-dev.sh` et `run-combes-4c.sh` sont désormais de simples appels de cette chaîne sur `foret_dev`.

## 3. Non-régression de bout en bout (`tooling/e2e/combes-e2e.sh`)

- Vérifie outils et sources (absents → `BLOCKED_BY_ENVIRONMENT`, code 3 ; source différente → `FAIL`, code 1).
- Exécute la chaîne **deux fois** sur deux bases neuves (`foret_e2e_a`, `foret_e2e_b`).
- Sonde RLS / audit / immuabilité sur la base A (`rls-audit-e2e.sql`, transaction annulée).
- Compare à la référence validée `tooling/e2e/combes-golden.json` (agrégats seulement : compteurs, empreintes,
  valeurs calculées ; aucune donnée brute ni personnelle) et compare A à B.

| Id | Contrôle |
| --- | --- |
| CE01 | sources identiques à la référence |
| CE02 | pages du PSG : nombre, empreinte |
| CE03 | reconstruction : 27 parcelles cadastrales, 12 parcelles forestières, 27 UG, 0 ligne `owner_private`, provenance complète, géométries `absent`, INSEE déclarés, constats, contenu |
| CE04–CE09 | import 4B : 53 placettes, 456 colonnes, 753 comptages, 2 702 tiges, 1 989 valeurs historiques, 108 constats ; concordance 23/23 ; par strate ; 42 v1 / 11 v2 ; empreintes du contenu brut ; constats par code |
| CE10 | règle de total : v2 `inferred_from_source` 277/277, v1 non établie |
| CE11–CE17 | calcul 4C : contrôles K, empreintes d'entrée, recalcul à blanc, empreinte de tous les résultats, statuts, NOT_COMPUTABLE par motif, valeurs de contrôle |
| CE18–CE19 | tables 4B inchangées par le calcul |
| CE20 | comparaison : 1 comparée (sujet identique), 19 NOT_COMPARABLE |
| CE21 | RLS / audit / immuabilité (référence) |
| CE90–CE91 | déterminisme : deux reconstructions complètes → observations et empreintes identiques |
| CE92 | rien de visible sans contexte ni depuis une autre organisation ; écriture inter-organisation refusée |
| CE93 | modification / suppression des comptages, révisions, valeurs historiques, résultats, exécutions, audit : refusée, données inchangées |
| CE94 | un événement d'audit INSERT par ligne pour chaque table d'inventaire, auteur toujours renseigné |
| CE95 | information : régénération des pages par le pdftotext local |

Auto-contrôle du harnais (`tooling/e2e/selftest-e2e.sh`) : ST01 sources absentes → BLOCKED ; ST02 source modifiée
→ FAIL ; ST03 un comptage +1 → FAIL (CE08, CE90) ; ST04 une valeur de résultat modifiée → FAIL (CE14, CE90).

La référence ne se régénère que volontairement (`WRITE_GOLDEN=1`), après une modification validée.

## 4. Docker

```
docker compose build runner                       # une fois : poppler-utils, openpyxl 3.1.5
docker compose run --rm runner run-db-tests       # tests base (309) + spatiaux
docker compose run --rm runner run-combes-e2e     # chaîne Combes de bout en bout + auto-contrôle
docker compose run --rm runner run-4d             # les deux
```

Le runner ne copie de `data/combes` que les fichiers listés dans `combes-sources.sha256`. Résultats :
`docs/step-4/results/e2e/` (`status.json`, `e2e-checks.jsonl`, `e2e-checks.txt`, `selftest.jsonl`).

## 5. État

| Élément | Statut |
| --- | --- |
| Chaîne, non-régression, auto-contrôle — local (PostgreSQL 16 sans PostGIS, Python 3.13, poppler 24.02) | TESTED : 26/26, 4/4 |
| Même chose sous Docker PostGIS (PostgreSQL 16 + PostGIS 3.4, Python 3.11, poppler 22.12, openpyxl 3.1.5) | TESTED (exécution de l'utilisateur, 2026-10-03) : base 309/309, spatial 21/21, search_path 18/18, spatial étape 4 7/7 ; reconstructions A et B : import 23/23, calcul 33/33 ; bout en bout 26/26 ; harnais 4/4 ; déterminisme A/B, RLS/audit/immuabilité, invariance 4B : PASS ; pages régénérées identiques à la référence |
