# Preuve Docker de l'utilisateur — lot 4C-D3 (2026-12-10)

- Commande lancée par l'utilisateur (PowerShell, racine du dépôt) : `docker compose run --rm -T runner run-combes-e2e`
- Arbre : commit `ea2a291` (branche `feat/5dc3a-lot-ign`) ; fin 2026-12-10T12:45:13Z ; PostGIS 3.4.3.
- Résultat : contrôles de bout en bout Combes **34/34 PASS** (contre la référence régénérée après les décisions D3) ;
  auto-contrôle du harnais **4/4 PASS** (ST01 à ST04, sortie collée par l'utilisateur dans le fil à 12:45:49Z).
- Fichiers : copiés depuis `docs/step-4/results/e2e/` tels qu'écrits par le conteneur, sans modification.
- Portée : technique seulement. D3-2 (rayon corrigé selon la formule de référence) reste une hypothèse déclarée par
  l'utilisateur, non vérifiable sur les fiches.
