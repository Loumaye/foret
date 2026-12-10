# Exécution Docker run-5b (14 lots + COG) du 2026-12-10 — par l'utilisateur

- Commande lancée par l'utilisateur (PowerShell, racine du dépôt), 20 h 40 heure de Paris ; fin 19:47:03 UTC (20 h 47).
  Journal : `run-5b.log` (PowerShell, UTF-16, début de sortie seulement ; non modifié). Résultats : `docs/step-5/results/5b/`,
  empreintes dans `SHA256SUMS.txt`.
- Lots : fr-cog-2026, fr-ign-ser-2011 et les 13 SRGS (fr-bfc-srgs-2023 + 12 lots ajoutés au commit 810f0f0).
- **Statut : FAIL** — « Contrôles 5B : 624/626 PASS ; BLOCKED 2 ; INFO 48 ». Préparation PASS, lint 0 erreur sur 15 lots,
  auto-tests 5B PASS. Base : 50 documents sources, 38 citations, 45 pièces jointes, 45 rattachements territoriaux.
- Les 2 FAIL : **B17** (attendu 0 règle, obtenu 2) et **B19** (attendu 0 événement de relecture, obtenu 1). Cause établie
  à la lecture du code : la base de run-5b est construite par la chaîne Combes (`tooling/e2e/combes-chain.sh`), qui
  enregistre depuis le lot 5D-C3c la décision DC3-01 (`tooling/e2e/combes-decision-dc301.sql`,
  `corpus.record_manager_decision`, migration 0017) : 1 règle + 1 version de famille `manager_decision` et 1 événement
  `decide`. Ces lignes existent avant le chargement 5B ; le chargement des SRGS n'a créé ni règle ni événement de relecture.
  Les contrôles B17 / B19, écrits avant la décision DC3-01, comptaient toutes les lignes de la base.
- Correction (commit suivant, non encore exécutée sous Docker) : B17 et B19 excluent les seules décisions du gestionnaire
  (`manager_decision` et leurs événements `decide`) ; nouveau contrôle INFO B17b qui les liste. À relancer sous Docker.
- BLOCKED B16 / B34 : inchangés depuis 5B (couche SER ↔ communes officielle non obtenue).
