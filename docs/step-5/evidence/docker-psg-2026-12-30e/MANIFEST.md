# Docker run-psg de l'utilisateur (treizième passage, 30/12/2026 après-midi, heure de Paris) : PASS

Lancé par Loumaye sur le code d06da63 (lot G152 : interface de l'appli du téléphone refaite, version 21).
363 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-30e/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-30T13:12:32Z » et « code : d06da63 ». Le dossier de travail était propre : le lot suivant (écrans de rédaction) s'écrivait dans une copie hors du dépôt pendant le passage.
- Ce passage valide les tests du dépôt. Il ne dit rien de l'appli sur un vrai iPhone.
- `main` est avancé sur d06da63.
