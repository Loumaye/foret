# Docker run-psg de l'utilisateur (dix-neuvième passage, 31/12/2026 vers 13h22, heure de Paris) : PASS

Lancé par Loumaye sur le code eb7f459 (lots G158 à G161 : impressions du bilan annuel, du calendrier de gestion et de l'état de la flore corrigées ; écran « Flore : où en est-on » avec les noms affichés tels qu'écrits ; le module flore n'est PAS terminé).
425 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-31b/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-31T12:22:44Z » et « code : eb7f459 ». Il a été relu une fois le passage terminé (« Ran 425 tests in 49.742s », « OK (skipped=5) », « Statut run-psg : PASS »).
- La commande a tourné deux fois de suite dans ce dossier. L'utilisateur a collé dans la conversation, à 13h22 min 07 s, le résultat d'un premier passage (« Ran 425 tests in 41.565s », « OK (skipped=5) », « Statut run-psg : PASS ») ; ce message m'est parvenu après la rédaction de ce manifeste. Le journal gardé ici commence à 13h22 min 44 s et dure 49,742 s : c'est donc un second passage, dont le journal a remplacé celui du premier (Tee-Object réécrit le fichier). Le journal du premier passage n'existe plus ; son résultat n'est connu que par le message de l'utilisateur. Son code n'est pas prouvé par un journal : la branche était sur eb7f459 avant, pendant et après, et rien n'a été écrit dans le dépôt entre les deux. La validation retenue est celle du second passage, la seule appuyée sur un journal.
- Les tests ajoutés par les quatre lots ont bien tourné dans le conteneur, verdict « ok » pour chacun : `test_bilan_annuel.BilanAnnuelTests.test_impression_sur_papier`, `test_calendrier.PageTests.test_impression_sur_papier`, `test_flore_etat.RouteTests.test_impression_sur_papier`, `test_flore_etat.RouteTests.test_ecran_noms_tels_qu_ecrits`. Le test qui exécute la page sous node (`test_relectures_ia.PageTests.test_la_page_executee`) aussi : « ok », pas « sauté ».
- Le journal contient des avertissements `ResourceWarning: unclosed file` émis par des tests (fichiers ouverts sans être refermés dans le code de test) : ce ne sont ni des échecs ni des erreurs.
- Rien n'a été écrit dans le dépôt pendant le passage (les travaux en cours, une visite des écrans en lecture seule, se font dans un dossier de travail hors dépôt).
- `main` est avancé sur eb7f459.

## Ce que ce passage ne valide pas

- Les tirages eux-mêmes : les tests vérifient les règles d'impression écrites dans la page, pas le papier. Les tirages ont été regardés à part, en PDF, avec le navigateur Edge (preuves locales `local-psg-g158-2026-12-31` à `local-psg-g160-2026-12-31`) ; ils n'ont pas été essayés sur une imprimante.
- Le module flore n'est pas terminé, et aucune des 77 lectures du guide n'est cochée par l'utilisateur : les lectures restent des lectures IA non vérifiées.
