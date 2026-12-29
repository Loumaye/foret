# Docker run-psg de l'utilisateur (huitième passage, 29/12/2026 vers 23h54, heure de Paris) : PASS

Lancé par Loumaye. 355 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-29b/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-29T22:54:04Z » et « code : a9487c5 » (lots G142 zoom sur la carte et G143 carnet et martelage au téléphone) : le script copie le dossier de travail dans /work à ce moment-là.
- Le lot G144 (rappels de gestion sur l'accueil) était alors écrit mais pas encore commité (commit d2c82b6 de 22:55:20Z). Il était dans la copie : ses trois fichiers (`saisie.py`, `saisie.html`, `test_g120.py`) datent de 22:51:16Z, avant le lancement, et n'ont pas changé jusqu'au commit ; le total de 355 tests est celui de G144 (353 avant lui). Entre a9487c5 et d2c82b6, rien d'autre ne change que ces trois fichiers et des pièces de docs/.
- Le lot G145 (arbres vivants ou morts) a commencé après la copie et n'est PAS couvert par ce passage.
- `main` est avancé sur d2c82b6.
