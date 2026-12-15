# Docker run-psg de l'utilisateur (2026-12-15, quatrième passage) : PASS

Lancé par François le 15/12/2026 vers 22h20 (heure de Paris) sur le code 2a51663 (lots G114 à G118).
317 tests OK (6 sautés : Grammalecte absent du conteneur ; pymupdf absent du conteneur, donc le plan des équipements et le formulaire du CNPF rempli ne sont testés qu'en local). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-15d/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
