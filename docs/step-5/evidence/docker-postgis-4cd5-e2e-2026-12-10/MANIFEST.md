# Preuve Docker de l'utilisateur — lots 4C-D4 et 4C-D5, chaîne Combes (2026-12-10)

- Commande lancée par l'utilisateur (PowerShell, racine du dépôt) : `docker compose run --rm -T runner run-combes-e2e`
- Arbre : commit `5e0b779` (branche `feat/5dc3a-lot-ign` ; contient `a43de75`, lot 4C-D4) ; lancée vers 13:19 UTC,
  fin 2026-12-10T13:24:00Z ; PostGIS 3.4.3 ; moteur `@foret/inventory-engine@4c.4` (empreinte « strict » 883a6754…
  identique à la référence régénérée).
- Résultat : tests unitaires puis deux reconstructions ; contrôles de bout en bout Combes **34/34 PASS** (1 INFO) ;
  auto-contrôle du harnais **4/4 PASS** (ST01 à ST04, sortie collée par l'utilisateur dans le fil à 13:26:31Z).
- Fichiers : copiés depuis `docs/step-4/results/e2e/` tels qu'écrits par le conteneur, sans modification.
- Portée : chaîne Combes et tests unitaires. La migration 0044 et ses tests de base (CC01 à CC12), ainsi que les
  auto-contrôles par mutations, relèvent de `run-db-tests`, non couvert par cette commande.
