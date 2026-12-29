# Docker run-psg de l'utilisateur (septième passage, 29/12/2026 vers 23h20, heure de Paris) : PASS

Lancé par Loumaye sur le code d45fb89 (lots G137 à G141 : classeur de documents et bilans annuels, interface de « En application » refaite, « En transition » au même dessin, carte de la gestion et fiche par unité, fond de carte).
342 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-29a/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-29T22:21:18Z » et « code : d45fb89 » : le script copie le dépôt dans /work à ce moment-là.
- Le lot G142 (zoom sur la carte de la gestion, commit ef8e9b3 de 22:25Z) était en cours d'écriture dans le dossier de travail au moment de la copie : on ne peut pas dire s'il y figurait. Il n'est donc PAS compté comme validé par ce passage, et `main` est avancé sur d45fb89 seulement.
