# Docker run-psg de l'utilisateur (31/12/2026 à 16h06, heure de Paris) : PASS

Lancé par Loumaye sur le code d594555 (lots G164 et G165, et la faute de syntaxe du lot G164 corrigée ; le module flore n'est PAS terminé).
437 tests OK (5 sautés, les mêmes qu'aux passages précédents : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-31e/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-31T15:06:02Z », « code : d594555 », « Ran 437 tests in 48.405s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, une fois le passage terminé ; le dépôt était propre et sur d594555.
- Ce passage suit l'échec de 14h57 (dossier `docker-psg-2026-12-31d`, 241 tests, 14 erreurs) : les tests qui n'avaient pas pu se charger tournent ici, et les tests des deux lots sont « ok » (`test_g163.PageTests.test_g164_dates_et_accords`, `test_g164_ecritures`, `test_g165.FormeTests.test_dates`, `test_point_final`).
- `main` est avancé sur d594555.

## Ce que ce passage ne valide pas

- L'aspect des écrans et le brouillon Word : regardés à part, en local (preuves `local-psg-g164-2026-12-31` et `local-psg-g165-2026-12-31`).
- Le module flore n'est pas terminé ; les lectures du guide restent des lectures IA non vérifiées.
