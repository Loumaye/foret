# Docker run-psg de l'utilisateur (dix-septième passage, 30/12/2026 vers 21h48, heure de Paris) : PASS

Lancé par Loumaye sur le code 180fb88 (lot G156 : écran de découpage en unités guidé, écran « Flore : où en est-on » ; le module flore n'est PAS terminé).
410 tests OK (5 sautés : Grammalecte absent du conteneur, 4 tests ; formulaire du CNPF rempli testé en local seulement, data/ hors Git). Statut run-psg : PASS.

- Commande : `docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath docs/step-5/evidence/docker-psg-2026-12-30i/run-psg.log`
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Le journal donne « run-psg : … 2026-12-30T20:47:58Z » et « code : 180fb88 ». L'utilisateur a dit avoir lancé la commande ; le résultat a été relu dans le journal, puis collé par l'utilisateur dans la conversation (son message est arrivé après la première rédaction de ce manifeste ; les deux concordent : 410 tests en 52,089 s, 5 sautés, PASS). Rien n'a été écrit dans le dépôt pendant le passage.
- `main` est avancé sur 180fb88.

## Constat fait juste après le passage : exécution LOCALE, hors validation Docker

- L'application de l'utilisateur (port 8765) tournait encore sur le programme lancé à 12h13. Les routes ajoutées depuis par les lots G154 et G156 (`/api/bilan/annuel`, `/api/calendrier`, `/api/flore-etat`) lui manquaient : les écrans correspondants répondaient « introuvable ». L'utilisateur l'a signalé pour « Flore : où en est-on ». Cause : les essais à l'écran de ces lots avaient été faits sur un serveur d'essai à part, jamais sur cette application, et la consigne donnée (« recharge la page ») ne suffit pas quand `saisie.py` change.
- Application relancée avec la même commande, puis écrans ouverts sur l'application elle-même (forêt d'entraînement) : « Flore : où en est-on » (40 lignes, 26 noms, 0 lecture cochée sur 77), onglets Calendrier et Bilan annuel de la gestion, écran de découpage en unités (trois unités sur la photo aérienne, une unité coupée à la souris puis coupe annulée, sans enregistrer). Aucun fichier de `data/` n'a été modifié par cet essai.
