# PSG-G85 — argumentaire des choix sylvicoles rédigé par l'application (local, PAS Docker)

Demande de François du 14/12/2026 14h24 : « tu peux en tirer une grosse partie à partir des documents que je fournis
à l'application. C'est ce que je veux que l'application fasse. »

Exécution **locale** (Windows, Python 3.13) : pas une validation Docker.
- `tests-unitaires.txt` : 261 tests, OK (3 nouveaux : `test_argumentaire.py`).
- `empreintes.sha256` : fichiers modifiés.

`tooling/psg/argumentaire.py` rédige, pour chaque unité, la rubrique 5.1-2 en phrases : état mesuré (placettes,
LiDAR, description des types), objectif et fiche du SRGS (et ses renvois validés), surface terrière face à la fourchette
de la fiche et règle du capital, taux de chaque coupe face au maximum de la fiche, écart entre coupes face à la
rotation, conditions écrites non mesurées, travaux obligatoires, visites diagnostic, densités de renouvellement,
essences à favoriser ou introduire et modalités décidées par le gestionnaire. Seules les règles validées par le
propriétaire sont utilisées ; une comparaison n'est écrite que si règle et mesure existent. Les écarts (taux au-dessus
du maximum, rotation hors fourchette, matrice qui ne prévoit pas l'itinéraire, condition non mesurée, moindre
intervention au-delà de 10 %) vont dans le fichier de notes, jamais dans le texte du PSG.

Règles de culture : la ligne « Traitement » (répétée de 5.1) est retirée.

Essai rejeté pendant le lot : corriger aussi les propositions de l'application avec Grammalecte abîmait les noms latins
(« torminalis » → « terminais ») ; retiré, seules les réponses de la fiche sont corrigées.

Brouillon V2 refait dans l'appli (check_docx conforme) ; ancien gardé sous le suffixe `_avant-G85`.
