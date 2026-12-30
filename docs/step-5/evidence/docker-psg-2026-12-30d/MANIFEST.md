# Docker run-psg de l'utilisateur (douzième passage, 30/12/2026 vers 13h25, heure de Paris) : PASS

Lancé par Loumaye sur le code ff7a65e (lots G148 à G151 : le menu vert de l'accueil sur tous les écrans, cadre, police et dernier décalage alignés sur l'accueil).
363 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-30d/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-30T12:24:33Z » et « code : ff7a65e ». Le dossier de travail était propre : le lot suivant (interface de l'appli du téléphone) s'écrivait dans une copie hors du dépôt pendant le passage.
- `main` est avancé sur ff7a65e.
