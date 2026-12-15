# Docker run-psg de l'utilisateur (2026-12-15, second passage) : PASS

Lancé par François le 15/12/2026 vers 20h (heure de Paris) sur le code 6d6cc90 (lots G104 à G111).
300 tests OK (4 sautés : Grammalecte absent du conteneur). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-15b/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object). Empreinte dans `SHA256SUMS.txt`.
