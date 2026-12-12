# Docker run-psg de l'utilisateur, 12/12/2026 (13 h 37 Paris) : PASS

Journal `run-psg.log` écrit par `Tee-Object` sur le poste de François (UTF-16, tel quel, non modifié) ; empreinte dans
`SHA256SUMS.txt`. Premier passage de `docker/runner/run-psg.sh` (lot G38).

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-12/run-psg.log`
- En-tête du journal : `run-psg : python 3.11.2, openpyxl 3.1.5, 2026-12-12T12:36:58Z` ; `code : 0930676` (lot G41).
- Résultat : `Ran 164 tests in 13.185s`, `OK` (aucun test sauté : `data/reference` recopié dans le conteneur),
  `Statut run-psg : PASS`.
- Les premières lignes du journal (« docker : Container foret-db-1 Running », bloc « Au caractère Ligne:1 ») sont la
  sortie d'erreur de Docker reprise par PowerShell 5.1, pas un échec.
- Un premier essai à 13 h 35 s'est arrêté avant Docker (dossier du journal absent) : aucun journal, rien à garder.

Portée : les tests Python de l'appli PSG (`tooling/psg`, lots G1 à G41) sous l'environnement Docker du dépôt. Ne
valide ni les règles métier encore DRAFT, ni les tests des autres campagnes (`run-4d`, `run-5c`, `run-5da`), ni
l'appli du téléphone dans un navigateur (seuls ses marqueurs et la conversion Lambert-93 sont testés).
