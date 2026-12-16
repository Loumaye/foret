# Docker run-psg de l'utilisateur (cinquième passage, lancé le 16/12/2026 vers 11h05) : PASS

Lancé par François sur le code aad9e7d (lot G119, interface RTG / CBPS refaite).
317 tests OK (6 sautés : Grammalecte et pymupdf absents du conteneur ; plan des équipements et formulaire du CNPF rempli testés en local seulement). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-15e/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
