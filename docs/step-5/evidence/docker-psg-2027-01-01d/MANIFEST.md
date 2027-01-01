# Docker run-psg de l'utilisateur (01/01/2027 à 12h56, heure de Paris) : PASS

Lancé par Loumaye sur le code f71c9d1 (lot G171 ; le module flore n'est PAS terminé).
458 tests OK (5 sautés, les mêmes qu'aux passages précédents). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2027-01-01d/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2027-01-01T11:55:42Z », « code : f71c9d1 », « Ran 458 tests in 50.441s », « OK (skipped=5) », « Statut run-psg : PASS ». Il a été lu sur le disque, le passage terminé ; le dépôt était propre et sur f71c9d1.
- Le test du lot a tourné, « ok » (`test_flore_etat`, dont `test_documents_cites`, qui relit dans `docs/` chaque phrase citée par l'écran « Flore : où en est-on »).
- `main` est avancé sur f71c9d1.

## Ce que ce passage ne valide pas

- Le contenu des relevés de flore, qui restent dans `data/`, hors Git et hors de ce passage : candidats TAXREF des 291 noms hors herbacées, liste des pages à photographier.
- L'écran « Flore : où en est-on » n'a pas été rouvert dans un navigateur après ce lot.
- Le module flore n'est pas terminé ; aucune validation botanique.
