# Docker run-psg de l'utilisateur (01/01/2027 à 13h50, heure de Paris) : PASS

Lancé par Loumaye sur le code 4a8af5e (lot G172 : trois derniers petits défauts d'écran de la visite du 31/12/2026 ; le module flore n'est PAS terminé).
461 tests OK (5 sautés, les mêmes qu'aux passages précédents). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01e/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T12:50:05Z », « code : 4a8af5e », « Ran 461 tests in 49.265s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur 4a8af5e.
- Les 3 tests du lot ont tourné, « ok » (`test_g172`).
- `main` est avancé sur 4a8af5e.

## Ce que ce passage ne valide pas

- L'aspect des écrans changés (Ventes, Dépenses, légende de la carte, Tarifs de cubage) : les tests lisent le texte de la page, ils ne l'affichent pas.
- Le module flore n'est pas terminé ; aucune validation botanique.
