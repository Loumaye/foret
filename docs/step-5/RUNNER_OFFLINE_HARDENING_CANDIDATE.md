# RUNNER_OFFLINE_HARDENING_CANDIDATE — runner Docker et pnpm hors ligne

Date : 2026-10-07 (clôture 5D-C2a)

Nature : **dette technique NON BLOQUANTE**. Aucune correction dans cette clôture ; `docker/runner/Dockerfile` inchangé.

## Constat

- `docker/runner/run-5c.sh` se décrit comme « SANS RÉSEAU » (en-tête du script).
- L'image (`docker/runner/Dockerfile`) exécute seulement `corepack enable` : elle ne garantit pas que la version de pnpm
  imposée par `package.json` (`"packageManager": "pnpm@10.28.0"`) soit déjà présente dans le conteneur.
- `run-5c.sh` (ligne 17) et `run-5da.sh` (ligne 20) exécutent
  `pnpm install --offline || pnpm install` : en cas d'échec hors ligne, un accès réseau est tenté en repli.

## Effet observé (validation Docker 5D-C2a, rapporté par l'utilisateur)

Deux tentatives de `run-5c` bloquées : Corepack tentait de récupérer `pnpm@10.28.0` sur `registry.npmjs.org` et
obtenait `UND_ERR_CONNECT_TIMEOUT` ; la dépendance de l'espace de travail `@foret/inventory-engine` était ensuite
absente faute d'installation. Classement : **ENVIRONMENT_NETWORK_FAILURE** (ni échec fonctionnel 5C, ni échec C2a).
Un `curl` ultérieur depuis le runner a obtenu HTTP/2 200 sur `pnpm-10.28.0.tgz` ; la relance de `run-5c` a réussi.

## Piste future (à étudier, non décidée)

Préparer et figer `pnpm@10.28.0` dans l'image au moment du build (par exemple `corepack prepare pnpm@10.28.0
--activate`), puis vérifier un fonctionnement réellement hors ligne de `run-5c` et `run-5da` (réseau du conteneur
coupé), et réexaminer le repli `|| pnpm install`.

## Mise en œuvre (2026-12-08, accord de François)

- `docker/runner/Dockerfile` : nouvelle couche après celle des paquets (qui reste en cache) :
  `ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0` puis `RUN corepack prepare pnpm@10.28.0 --activate && pnpm --version`.
  La reconstruction (`docker compose build runner`) demande le réseau **une fois**.
- Contrôle local de l'assistant (PAS une validation Docker de l'utilisateur), image reconstruite le 2026-12-08, conteneur
  **sans réseau** (`docker run --network none`) : `pnpm --version` dans le dépôt → `10.28.0` ; `pnpm install --offline` sur une
  copie du dépôt (`git archive HEAD`) → réussi.
- Repli `|| pnpm install` des scripts : **conservé** pour l'instant (inoffensif quand l'installation hors ligne réussit) ; à
  retirer seulement après une campagne complète de François sur l'image reconstruite.
