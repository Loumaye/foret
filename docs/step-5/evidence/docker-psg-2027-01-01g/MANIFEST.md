# Docker run-psg de l'utilisateur (01/01/2027 à 14h31, heure de Paris) : PASS

Lancé par Loumaye sur le code 68861da (lot G174 : restaurer une sauvegarde depuis l'appli, bouton « Restaurer » et route `/api/sauvegardes/restaurer`).
466 tests OK (5 sautés, comme aux passages précédents). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01g/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T13:31:38Z », « code : 68861da », « Ran 466 tests in 42.893s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur 68861da.
- Les quatre tests du lot ont tourné (`test_g174.RestaurationTests`), sans échec ni erreur dans le journal.
- `main` est avancé sur 68861da.

## Ce que ce passage ne valide pas

- Les essais du 01/01 (sauvegarde remise et comparée écran par écran, suppressions, parcelle découpée et parcelle tracée à la main, découpage en unités) ont été faits en local sur une copie jetable du PC, pas dans le conteneur.
- Le bouton « Restaurer » a été essayé dans la page sur cette copie seulement ; pas sur une vraie forêt de Loumaye, ni sur un autre PC.
- L'étape « Enjeux réglementaires » n'a pas pu être essayée jusqu'au bout : le service Géorisques était en maintenance le 01/01.
