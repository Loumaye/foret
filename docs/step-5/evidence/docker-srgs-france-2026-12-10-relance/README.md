# Relance Docker run-5b (14 lots + COG) du 2026-12-10 — par l'utilisateur

- Commande relancée par l'utilisateur (PowerShell, racine du dépôt) après la correction des contrôles B17 / B19
  (commit e6dd8c1) ; fin 20:04:34 UTC (21 h 04, heure de Paris). Journal : `run-5b.log` (PowerShell, UTF-16, 760 lignes,
  dernière ligne `exit=0` ; non modifié). Résultats : `docs/step-5/results/5b/`, empreintes dans `SHA256SUMS.txt`.
- Lots : fr-cog-2026, fr-ign-ser-2011 et les 13 SRGS (fr-bfc-srgs-2023 + 12 lots du commit 810f0f0).
- **Statut : PASS** — « Contrôles 5B : 626/626 PASS ; BLOCKED 2 ; INFO 49 ». Auto-contrôle de la chaîne 5B : 13/13 PASS.
  Base : 50 documents sources, 38 citations, 45 pièces jointes, 45 rattachements territoriaux (inchangé depuis le premier
  essai, `../docker-srgs-france-2026-12-10/`).
- B17 et B19 : PASS. B17b (INFO) liste la seule décision du gestionnaire présente, `COMBES_GUIDE_STATIONS v1 ACTIVE`
  (décision DC3-01, enregistrée par la chaîne Combes avant le chargement), ce qui confirme la cause du premier échec.
- BLOCKED B16 / B34 : inchangés depuis 5B (couche SER ↔ communes officielle non obtenue).
- Portée : réussite technique du chargement des documents sources et de leurs citations. Aucune règle n'est transcrite ni
  validée par ce chargement ; documents au statut DRAFT / candidate ; empreintes au statut `observed` ; Nouvelle-Aquitaine et
  Corse restent `legal_status = unknown`.
