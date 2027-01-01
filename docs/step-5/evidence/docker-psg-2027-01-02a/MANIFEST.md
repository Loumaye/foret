# Docker run-psg de l'utilisateur (02/01/2027 à 00h01, heure de Paris) : PASS

Lancé par l'utilisateur sur le code c37862f (lot G185 : PSG hors de Bourgogne-Franche-Comté).
553 tests OK (8 sautés). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-02a/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`. Il ne contient aucun chemin du poste de l'utilisateur (vérifié).
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T23:01:49Z », « code : c37862f », « Ran 553 tests in 49.552s », « OK (skipped=8) », « Statut run-psg : PASS ».
- Les 10 tests de `test_g185` apparaissent dans le journal, sans échec ni erreur.
- `main` est avancé sur c37862f.

## Ce que ce passage ne valide pas

- La forêt d'essai des Landes et son Word ont été produits et relus en local seulement.
- Les services publics (cadastre, zonages, climat, LiDAR) ne sont pas appelés par les tests.
- Aucun forestier ni le CNPF n'a relu les textes produits.
