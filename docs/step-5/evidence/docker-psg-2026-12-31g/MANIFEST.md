# Docker run-psg de l'utilisateur (31/12/2026 à 16h33, heure de Paris) : PASS

Lancé par Loumaye sur le code 9e654f9 (lot G167 ; le module flore n'est PAS terminé).
441 tests OK (5 sautés, les mêmes qu'aux passages précédents : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-31g/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-31T15:33:08Z », « code : 9e654f9 », « Ran 441 tests in 48.061s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était propre et sur 9e654f9.
- Les deux tests du lot ont tourné, « ok » (`test_g165.G167Tests.test_page`, `test_ventes_par_essence`).
- `main` est avancé sur 9e654f9.

## Ce que ce passage ne valide pas

- L'aspect des écrans : regardé à part, en local (preuve `local-psg-g167-2026-12-31`, avec ce qui n'a pas été essayé à la main).
- Le module flore n'est pas terminé ; les lectures du guide restent des lectures IA non vérifiées.
