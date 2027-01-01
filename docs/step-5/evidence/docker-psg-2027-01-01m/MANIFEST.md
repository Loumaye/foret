# Docker run-psg de l'utilisateur (01/01/2027 à 20h47, heure de Paris) : PASS

Lancé par l'utilisateur sur le code 033191b (lot G182 : analyse des peuplements, rédaction du PSG, reprise des CBPS et RTG).
533 tests OK (6 sautés : les mêmes qu'au passage précédent). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01m/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`. Il ne contient aucun chemin du poste de l'utilisateur (vérifié).
- Le journal donne « run-psg : python 3.11.2, openpyxl 3.1.5, 2027-01-01T19:47:19Z », « code : 033191b », « Ran 533 tests in 35.639s », « OK (skipped=6) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était sur 033191b.
- Les 21 tests de `test_g182` ont tourné, sans échec ni erreur dans le journal.
- `main` est avancé sur 033191b.

## Ce que ce passage ne valide pas

- Le seuil de 20 ha du PSG obligatoire vient de la page du CNPF ; l'article L.312-1 n'a pas pu être relu sur Légifrance (exactement 20 ha : à vérifier).
- Le remplissage du formulaire du CNPF n'est pas testé dans le conteneur (formulaire hors Git) : vu en local seulement.
- Aucun forestier ni le CNPF n'a relu les textes produits ni les règles relevées (lecture IA).
