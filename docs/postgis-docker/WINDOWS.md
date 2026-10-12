# Tests PostGIS sur Windows avec Docker Desktop

Statut : **préparé, non exécuté** (PostGIS et Docker indisponibles dans l'environnement de développement). Aucune fonctionnalité spatiale n'est TESTED tant que cette procédure n'a pas tourné et que `verify-spatial` n'affiche pas 21/21.

## A. Méthode la plus simple

Tout tourne dans Docker : rien à installer sous Windows à part Docker Desktop (Node, pnpm et psql sont dans un conteneur « runner »).

- Service `db` : PostgreSQL 16 + PostGIS 3.4 (`postgis/postgis:16-3.4`), données dans le volume `foret_pgdata`.
- Service `runner` : Node 22 + pnpm + client PostgreSQL 16. Il copie le dépôt dans le conteneur (pas de liens symboliques sur le disque Windows), lance `pnpm test:db`, vérifie S01–S08 et G01–G13, puis recopie les résultats dans `docs\phase-a\results\`.

Prérequis : Docker Desktop démarré (moteur WSL 2), dépôt dézippé, par exemple dans `C:\foret`. Le dépôt livré a des fins de ligne Unix ; s'il passe par Git sous Windows, `.gitattributes` les conserve.

## B. docker-compose.yml

Fichier à la racine du dépôt : [`docker-compose.yml`](../../docker-compose.yml). Image du runner : [`docker/runner/Dockerfile`](../../docker/runner/Dockerfile).

## C. Commandes, dans l'ordre (PowerShell, dans le dossier du dépôt)

```powershell
cd C:\foret

# 1. Démarrer PostGIS (attendre « healthy »)
docker compose up -d db
docker compose ps

# 2. Construire l'outillage (première fois, et une fois après la version qui lit le script de test dans le dépôt)
docker compose --profile tools build runner

# 3. Créer la base persistante foret_dev et appliquer toutes les migrations, spatiales comprises
docker compose --profile tools run --rm runner bash packages/db/scripts/setup-dev-db.sh

# 4. Lancer le contrôle d'ordre des migrations puis pnpm test:db (crée la base jetable foret_test, applique les migrations, exécute tous les tests,
#    y compris S01–S08 et G01–G13), puis la vérification des 21 tests spatiaux
docker compose --profile tools run --rm runner run-db-tests

# 5. Revérifier à tout moment les 21 tests spatiaux à partir des résultats enregistrés
docker compose --profile tools run --rm runner node tooling/verify-spatial.ts
Get-Content docs\phase-a\results\spatial-tests.status      # doit afficher EXECUTED
Get-Content docs\phase-a\results\migration-status.txt      # les migrations *s doivent être APPLIED
```

Résultat attendu à l'étape 4 : `Ordre des migrations : OK`, puis `Contrôles base : … FAIL 0`, `Tests spatiaux : 21/21 PASS`, `Non-régression search_path PostGIS : 18/18 PASS` et `Tests spatiaux étape 4 (positions de placettes) : 7/7 PASS`. Le code de sortie est non nul dans tout autre cas.

À me renvoyer, quel que soit le résultat : le dossier `docs\phase-a\results\` (notamment `db-checks.jsonl`, `db-tests.notices`, `migration-status.txt`, `spatial-tests.status`). Ces tests spatiaux n'ont jamais tourné : un premier passage peut révéler des erreurs à corriger.

`docker compose run --rm runner run-db-tests` (sans `--profile tools`) fonctionne aussi avec une version récente de Docker Compose, qui active le profil du service ciblé.

Chaque exécution vide d'abord les résultats précédents. `db-tests.status` indique `COMPLETED` ou `FAILED (code …)` ; en cas d'arrêt, les contrôles déjà exécutés restent dans `db-checks.jsonl`.

Note : sur une base neuve avec PostGIS, chaque migration spatiale `NNNNs` s'applique juste après `NNNN`, alors qu'ici elles étaient différées après toutes les autres. Un premier bug venait de là (`0006s` utilisait `commune_name`, créé en `0007`) ; il est corrigé et `tooling/check-migration-order.ts` détecte désormais ce type d'erreur.

## D. Arrêter et redémarrer sans perdre la base

```powershell
docker compose stop        # arrête PostGIS ; le volume foret_pgdata est conservé
docker compose start       # redémarre avec les mêmes données
```

`docker compose down` conserve aussi le volume. Ne jamais utiliser `docker compose down -v` : l'option `-v` supprime le volume et donc la base `foret_dev`. La base `foret_test` est recréée à chaque `pnpm test:db`, c'est voulu.

Accès depuis un outil Windows (facultatif) : hôte `localhost`, port `5433`, utilisateur `postgres`, mot de passe `postgres` (environnement local uniquement).
