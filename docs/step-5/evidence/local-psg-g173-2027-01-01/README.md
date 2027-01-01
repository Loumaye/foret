# Lot G173 : flore, jeu d'écologie retenu des 291 fiches hors herbacées, essai LOCAL, PAS Docker

Le 1er janvier 2027, l'écologie (écogramme, lumière, humus, humidité, caractère indicateur) des 291 fiches d'arbres, arbustes, fougères et mousses a été lue une seconde fois par l'assistant, sans regarder la première lecture, puis les deux lectures ont été comparées. Ce sont deux lectures d'une IA : aucune validation botanique ni humaine.

- Écogrammes : 159 identiques dans les deux lectures ; 109 qui ne diffèrent que sur des cases de bord ; 22 en écart net, revus agrandis (11 donnent raison à la seconde lecture, 1 l'affine, 7 tombent entre les deux, 3 ne correspondent à aucune) ; 1 fiche sans écogramme.
- Textes : 117 fiches diffèrent, presque toujours par l'étendue de ce qui a été recopié. Un seul mot mal lu trouvé dans la première lecture (un pH). Le contrôle automatique par termes ne garantit pas qu'il n'y en ait aucun autre.
- Jeu retenu (choix technique réversible) : écogramme de la seconde lecture, ou du troisième regard pour les 22 écarts nets ; textes de la seconde lecture ; pour 14 rubriques vides en seconde lecture, revues sur les fiches, 11 reprennent l'extrait de la première lecture et 3 restent vides. Chaque valeur porte son origine ; la première lecture est gardée à côté, intacte.
- Noms : les 17 noms non retrouvés à l'identique dans TAXREF 18.0 ont été regardés ; 4 demandent un botaniste et sont signalés « nom à vérifier », sans aucun choix.

Les relevés restent hors Git (`data/flore/ligneux-ecologie-seconde-passe/`, `data/flore/ligneux-ecologie-retenue/`, `data/flore/matches/taxref-18.0-ligneux-17-noms/`). Aucun contenu de l'ouvrage n'est dans le dépôt.

## Ce qui change dans le code

- `tooling/psg/flore_ref.py` lit par défaut `data/flore/ligneux-ecologie-retenue/ligneux-ecologie.jsonl` ; si ce fichier est absent, repli sur la première lecture seule. Le libellé d'origine affiché vient du fichier ; un nom à vérifier y est ajouté.
- `tooling/psg/flore_etat.py` : la phrase citée de l'état du module flore suit le document mis à jour.
- Un test ajouté (`test_flore_ref.py`, jeu retenu et repli), sans jamais lire `data/`.

## Contrôles

- 462 tests locaux OK (Python 3.13), un processus par fichier (35 fichiers), dont 1 nouveau : `tests-unitaires.txt`. Lancés d'un seul tenant (`unittest discover`), les mêmes 462 tests donnent OK avec 8 sautés.
- Contrôle en lecture sur les vraies données : mêmes 290 fiches dotées qu'avec la première lecture, 289 écogrammes, 257 caractères indicateurs, 131 écogrammes changés.
- Syntaxe des 67 fichiers Python de `tooling/psg` relue par le Python 3.11.2 du conteneur (`ast.parse`), sans erreur. Ce n'est pas une validation Docker : `run-psg` n'a pas tourné sur ce lot.
- Le nom du compte Windows est masqué dans le journal.

## Reste

- Validation botanique par une personne compétente ; choix de botaniste pour Salix fragilis, Dryopteris affinis, Rubus fruticosus aggr., Rosa canina aggr.
- Le module flore n'est pas terminé.
