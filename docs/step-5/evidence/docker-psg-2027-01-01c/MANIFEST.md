# Docker run-psg de l'utilisateur (01/01/2027 à 12h38, heure de Paris) : PASS

Lancé par Loumaye sur le code cbf36ca (lot G170 ; le module flore n'est PAS terminé).
458 tests OK (5 sautés, les mêmes qu'aux passages précédents). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01c/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2027-01-01T11:38:10Z », « code : cbf36ca », « Ran 458 tests in 47.805s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était propre et sur cbf36ca.
- Les quatre tests du lot ont tourné, « ok » (`test_g170`).
- Le brouillon d'essai de `test_saisie` passe de « rempli 3, partiel 8 » à « rempli 2, partiel 9 ». Vérifié rubrique par rubrique en local, ancien code contre nouveau : seule la rubrique 5.1 change (« rempli » devient « partiel »), car ce jeu d'essai a des unités sans itinéraire, désormais listées. C'est le changement voulu par le lot.
- `main` est avancé sur cbf36ca.

## Ce que ce passage ne valide pas

- La relecture des phrases elles-mêmes : un test contrôle que les anciennes tournures ont disparu, pas que les nouvelles sont bien écrites.
- Le Word produit n'a pas été relu page par page.
- Le module flore n'est pas terminé ; les lectures du guide restent des lectures IA non vérifiées.
