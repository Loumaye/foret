# État du module flore au 1er janvier 2027

Ce document remplace, pour la flore seulement, ce que disent la feuille de route du 8 décembre 2026 et le récapitulatif
du 7 décembre 2026, qui sont restés en l'état. Il ne contient aucun contenu de l'ouvrage de flore : seulement des comptes.
Les relevés eux-mêmes restent dans `data/`, hors Git, pour un usage personnel ; les droits sont à demander avant toute
diffusion.

**Le module flore n'est pas terminé.** Tout ce qui suit est une lecture faite par l'assistant sur des photos, jamais
vérifiée par un botaniste.

## Ce qui est fait

| Partie | Fiches | Noms | Écologie (écogramme, lumière, humus, humidité, caractère indicateur) | TAXREF 18.0 |
|---|---|---|---|---|
| Herbacées | 569 | lus deux fois | lue deux fois, puis contrôle ciblé des stations et du climat | 562 candidats uniques, 5 ambigus, 2 non trouvés |
| Arbres, arbustes, fougères, mousses | 291 (290 noms) | lus une fois | lue deux fois, puis troisième regard sur les 22 écogrammes en écart net | 274 noms retrouvés à l'identique, 17 regardés : 13 avec un seul candidat évident, 4 à trancher par un botaniste |

- Dans l'application : recherche d'une plante parmi 859 noms, écogramme de chaque fiche, superposition des écogrammes
  des plantes notées dans une unité, groupes d'espèces indicatrices et clés des guides de stations, relevé sur le
  téléphone, écran « Flore : où en est-on ».
- Contrôle du 1er janvier 2027 : les 291 noms latins hors herbacées ont été cherchés à l'identique dans TAXREF 18.0.
  Un nom retrouvé à l'identique a très peu de chances d'avoir été mal lu. Deux des quatre noms non trouvés ont été relus
  sur la photo : ils sont bien imprimés ainsi, l'écart vient de l'écriture retenue par TAXREF.
- Mise à jour du 1er janvier 2027, après-midi (lot G173) : l'écologie des 291 fiches hors herbacées a été lue une
  seconde fois par l'assistant, sans regarder la première lecture, puis les deux lectures ont été comparées.
  Écogrammes : 159 identiques, 109 qui ne diffèrent que sur des cases de bord, 22 en écart net revus agrandis, 1 fiche
  sans écogramme. Textes : un seul mot mal lu trouvé dans la première lecture (un pH) ; le contrôle automatique ne
  garantit pas qu'il n'y en ait aucun autre. L'application montre désormais un jeu retenu : écogramme de la seconde
  lecture (cases de bord incertaines hachurées) ou du troisième regard pour les 22 écarts nets, textes de la seconde
  lecture. Chaque valeur porte son origine et la première lecture reste à côté. Si le jeu retenu est retiré,
  l'application reprend la première lecture seule.
- Les 17 noms hors herbacées non retrouvés à l'identique ont été regardés : aucun ne ressemble à une erreur de lecture.
  Quatre demandent un choix de botaniste, qui n'a pas été fait ; l'application les signale « nom à vérifier ».

## Ce qui manque

Du côté de l'application et des données :

- les deux lectures de l'écologie des arbres, arbustes, fougères et mousses sont de l'assistant : aucune n'est vérifiée par une personne ;
- 119 pages de droite du livre ne sont pas photographiées, dont sans doute le bouleau pubescent, le troène et le blechne en épi ;
- aucune règle ne déduit une station, un niveau d'acidité ou d'humidité des plantes notées : l'application montre, elle ne conclut pas ;
- il n'existe pas de guide de stations chargé pour toutes les régions.

Du côté des personnes :

- la relecture par le rédacteur des lectures des guides de stations, élément par élément ;
- la validation botanique par une personne compétente ;
- les autorisations des éditeurs avant toute diffusion ou commercialisation.

## Où sont les fichiers (hors Git)

- `data/flore/matches/taxref-18.0-ligneux/` : candidats TAXREF des noms hors herbacées, script et comptes.
- `data/flore/matches/taxref-18.0-ligneux-17-noms/` : les 17 noms regardés un par un, sans décision.
- `data/flore/ligneux-ecologie-seconde-passe/` : seconde lecture de l'écologie, écarts avec la première, troisième regard.
- `data/flore/ligneux-ecologie-retenue/` : jeu retenu lu par l'application, avec l'origine de chaque valeur.
- `data/flore/pages-a-photographier-2027-01-01.txt` : les 119 pages absentes, avec la fiche lue juste avant et juste après.
