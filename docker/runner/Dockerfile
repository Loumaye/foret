# Outillage des tests base : Node 22 (TypeScript natif), pnpm, client PostgreSQL 16 (psql, pg_dump).
# Étape 5C : run-5c (lot pilote T1, sans réseau).
# Étape 5D-A : run-5da (lots CNPF fournis par l'utilisateur, run-5c puis chargement documentaire, sans réseau).
# Étape 5B : run-5b (chaîne documentaire réelle, réseau requis) et run-5b-all (base + Combes + 5B).
# Étape 4D : poppler-utils (pdftotext, pdfinfo) et openpyxl 3.1.5 (version de référence) pour la chaîne Combes.
FROM node:22-bookworm
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl gnupg \
 && install -d /usr/share/postgresql-common/pgdg \
 && curl -fsSL -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.asc https://www.postgresql.org/media/keys/ACCC4CF8.asc \
 && echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.asc] https://apt.postgresql.org/pub/repos/apt bookworm-pgdg main" > /etc/apt/sources.list.d/pgdg.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends postgresql-client-16 poppler-utils python3-pip \
 && pip3 install --no-cache-dir --break-system-packages openpyxl==3.1.5 \
 && rm -rf /var/lib/apt/lists/* \
 && corepack enable
# pnpm figé dans l'image au moment de la construction (version de package.json « packageManager ») : les
# contrôles sans réseau (run-5c, run-5da…) ne dépendent plus d'un téléchargement par Corepack au démarrage
# (dette RUNNER_OFFLINE_HARDENING_CANDIDATE, accord de François le 2026-12-08). Couche séparée : la précédente reste en cache.
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0
RUN corepack prepare pnpm@10.28.0 --activate \
 && pnpm --version
# Lot G122 (demande de François, 16/12/2026) : PyMuPDF, même version que sur le PC, pour que le plan des équipements
# (annexe 3) et le formulaire du CNPF rempli soient aussi testés dans le conteneur. Couche séparée : les précédentes restent en cache.
RUN pip3 install --no-cache-dir --break-system-packages pymupdf==2.2 \
 && python3 -c "import pymupdf; print('pymupdf', pymupdf.pymupdf_version)"
# Le script de test est lu dans le dépôt monté (/src) à chaque exécution : une mise à jour du dépôt
# ne demande pas de reconstruire l'image.
RUN printf '#!/bin/sh\nexec bash /src/docker/runner/run-db-tests.sh "$@"\n' > /usr/local/bin/run-db-tests \
 && printf '#!/bin/sh\nexec bash /src/docker/runner/run-combes-e2e.sh "$@"\n' > /usr/local/bin/run-combes-e2e \
 && printf '#!/bin/sh\nbash /src/docker/runner/run-db-tests.sh && exec bash /src/docker/runner/run-combes-e2e.sh "$@"\n' > /usr/local/bin/run-4d \
 && printf '#!/bin/sh\nexec bash /src/docker/runner/run-5b.sh "$@"\n' > /usr/local/bin/run-5b \
 && printf '#!/bin/sh\nbash /src/docker/runner/run-db-tests.sh && bash /src/docker/runner/run-combes-e2e.sh && exec bash /src/docker/runner/run-5b.sh "$@"\n' > /usr/local/bin/run-5b-all \
 && printf '#!/bin/sh\nexec bash /src/docker/runner/run-5c.sh "$@"\n' > /usr/local/bin/run-5c \
 && printf '#!/bin/sh\nexec bash /src/docker/runner/run-5da.sh "$@"\n' > /usr/local/bin/run-5da \
 && chmod +x /usr/local/bin/run-5da /usr/local/bin/run-5c /usr/local/bin/run-db-tests /usr/local/bin/run-combes-e2e /usr/local/bin/run-4d /usr/local/bin/run-5b /usr/local/bin/run-5b-all
