# PSG-G86 — dernières corrections automatiques du Word (local, PAS Docker)

Demande de François du 14/12/2026 14h57 (« Qu'est-ce que dans le Word, on doit faire encore ? »), partie A de ma liste.

Exécution **locale** (Windows, Python 3.13) : pas une validation Docker.
- `tests-unitaires.txt` : 264 tests, OK (3 nouveaux, classe PsgG86).
- `empreintes.sha256` : fichiers modifiés.

- Sommaire : champ TOC de Word (styles « toc 1 », « toc 2 ») ; les numéros de page sont posés par Word
  (`maj_sommaire.ps1`, lancé par l'appli après le contrôle, seulement si Word est installé ; sinon F9 dans Word).
- 5.1 : liste courte des traitements, puis l'argumentaire (sans l'état mesuré, décrit en 4.3/4.4, ni les essences,
  en 5.5) ; « Règles de culture » fondues dans 5.1 (restent Rotation et Diamètres d'exploitation).
- 4.3 : unités dans l'ordre (1, 2, 3) ; descriptions des types passées au correcteur (listées dans les notes).
- 2.3 : la pente n'est plus répétée (elle est en 2.5) ; accords « 1 sondage / 4 sondages ».
- 2.4 : plus de « strate non indiquée » ; paragraphe en noms français, espèces vues dans plusieurs unités.
- 1.1 : numéro de téléphone collé au nom mis en forme ; 1.3 : sans codes INSEE ; 3.3 : « zone A » au lieu de
  « A (A) » ; 3.5 : « demandé ci-dessous » retiré ; libellés des types avec majuscule.
- Tableaux : lignes jamais coupées ; tableau de 15 lignes au plus tenu sur une page ; phrase d'introduction gardée
  avec son tableau.
