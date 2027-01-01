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
| Arbres, arbustes, fougères, mousses | 291 (290 noms) | lus une fois | lue une fois | 274 noms retrouvés à l'identique, 17 à regarder |

- Dans l'application : recherche d'une plante parmi 859 noms, écogramme de chaque fiche, superposition des écogrammes
  des plantes notées dans une unité, groupes d'espèces indicatrices et clés des guides de stations, relevé sur le
  téléphone, écran « Flore : où en est-on ».
- Contrôle du 1er janvier 2027 : les 291 noms latins hors herbacées ont été cherchés à l'identique dans TAXREF 18.0.
  Un nom retrouvé à l'identique a très peu de chances d'avoir été mal lu. Deux des quatre noms non trouvés ont été relus
  sur la photo : ils sont bien imprimés ainsi, l'écart vient de l'écriture retenue par TAXREF.

## Ce qui manque

Du côté de l'application et des données :

- les fiches des arbres, arbustes, fougères et mousses n'ont été lues qu'une seule fois pour l'écologie ;
- 119 pages de droite du livre ne sont pas photographiées, dont sans doute le bouleau pubescent, le troène et le blechne en épi ;
- aucune règle ne déduit une station, un niveau d'acidité ou d'humidité des plantes notées : l'application montre, elle ne conclut pas ;
- il n'existe pas de guide de stations chargé pour toutes les régions.

Du côté des personnes :

- la relecture par le rédacteur des lectures des guides de stations, élément par élément ;
- la validation botanique par une personne compétente ;
- les autorisations des éditeurs avant toute diffusion ou commercialisation.

## Où sont les fichiers (hors Git)

- `data/flore/matches/taxref-18.0-ligneux/` : candidats TAXREF des noms hors herbacées, script et comptes.
- `data/flore/pages-a-photographier-2027-01-01.txt` : les 119 pages absentes, avec la fiche lue juste avant et juste après.
