# Lot G164 : petits défauts de la visite des écrans (31/12/2026), essai LOCAL, PAS Docker

Suite des lots G162 et G163. Une bonne partie des 153 défauts mineurs confirmés est reprise ; le reste est listé plus bas, rien n'est compté comme fait sans l'être.

- Écriture : accords au singulier et au pluriel (plus de « (s) » collé à un nombre), tirets longs remplacés par des mots (« à choisir », « pas encore », « non renseigné », « montant non écrit »…), dates en jour/mois/année, noms de fichiers techniques retirés de plusieurs écrans.
- Sens : « Pas encore envoyé » au lieu de « Dossier fini » ; surface « déclarés » dans les listes de PSG ; pas de compte affiché quand les règles du CBPS manquent ; années hors période visibles dans « Prévu et réel » quand elles ont une vente ou une dépense ; message quand un code d'unité est inconnu ou quand l'année de fin précède celle du début.
- Mise en page, fenêtres de plus de 900 px seulement : titre du menu, noms d'unités entiers sur la carte de gestion, petits boutons.

Contrôles : 24 écrans tirés avec Edge à 1440 et 1280 px sur données d'essai et regardés en planches réduites, sans erreur de page ; après les dernières retouches de mots, 4 écrans retirés à 1440 px seulement. Les écrans RTG / CBPS et Relecture du guide n'ont pas été retirés. 435 tests locaux OK, un processus par fichier. Deux tests existants citaient l’ancienne écriture : ils ont été ajustés au nouveau texte (`test_nouveau.py`, `test_saisie.py`), sans changer ce qu'ils vérifient. Le nom du compte Windows est masqué.

## Reste

- Libellés qui partent aussi dans le PSG Word (questions 2.2-1, 2.3, 4.4 ; proposition 5.1-2 ; sources avec un chemin ou une date technique) : non touchés, à traiter dans un lot à part.
- Choix du propriétaire : nom « Documents » ou « Mon PSG » dans le menu ; ancienne carte des souhaits de l'écran « À vous » ; date du jour posée toute seule par « Fait » ; deux boutons « Enregistrer ».
- Petits points d'écran encore ouverts : nom technique du guide des stations, colonnes des tableaux Flore et Sol, listes coupées du relevé, touche Échap de la relecture, replis vides du relevé de terrain, contrôle d'un montant illisible, et quelques autres.
- Le module flore n'est pas terminé.
