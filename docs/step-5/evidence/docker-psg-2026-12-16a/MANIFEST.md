# Docker run-psg de l'utilisateur (sixième passage, lancé le 29/12/2026 vers 22h20) : PASS

Lancé par Loumaye sur le code 0f59d25 (lots G120 à G136 : phases « En transition » et « En application », pôle de gestion, carnet, martelage et inventaire, pages d'entrée refaites, clé des stations pas à pas, relecture des lectures IA du guide, chemin de la clé dans les notes du brouillon).
337 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-16a/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-29T21:20:09Z » et « code : 0f59d25 » : le script copie le dépôt dans /work à ce moment-là. Le lot suivant (G137, classeur et bilans) n'a commencé à modifier `tooling/psg/` qu'après cette copie (première écriture vers 21:21:30Z) et n'est donc PAS couvert par ce passage : ses 4 tests nouveaux n'y figurent pas (337 tests, et non 341).
- Le dossier porte la date du 16/12 parce que la commande avait été préparée ce jour-là ; l'exécution est du 29/12.
