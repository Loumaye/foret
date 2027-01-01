# Lot G170 : textes du PSG, ordre des essences stable et questions sans jargon (LOCAL, PAS Docker)

Fait le 01/01/2027. Ceci est une exécution locale : ce n'est pas une validation Docker.

## Ordre des essences

Cause trouvée : dans la synthèse des placettes (`placettes_synthese.py`), la composition par essence était triée par part
décroissante seulement, à partir d'un ensemble. Deux essences à égalité (par exemple un arbre de même diamètre chacune)
sortaient donc dans un ordre qui changeait d'une production à l'autre. Cet ordre part dans la description des types
(rubrique 4.3), dans « essences en place » et dans l'essence dite « objectif » de la rubrique 5.1 : à égalité, l'essence
objectif elle-même pouvait changer. Maintenant : part décroissante, puis ordre alphabétique. Même règle aux quatre autres
endroits qui trient des essences. La rubrique 2.4 (flore) avait été corrigée au lot G166 ; rien d'autre n'y varie.

## Questions « À COMPLÉTER » imprimées dans le PSG

Ces questions disaient ce que l'application ne sait pas faire au lieu de ce qu'il faut écrire. La limite de l'application
est maintenant dite dans les notes du rédacteur, et la question ne garde que la demande :

- 2.2 : « station météorologique de référence retenue (ou autre source citée), en tenant compte de l'écart d'altitude avec
  la forêt » (avant : « l'application ne choisit pas et ne corrige pas l'écart d'altitude »).
- 2.3 : « … d'après les relevés de sol » (avant : « certains calculs pédologiques restent bloqués par les droits »).
- 2.4 : sans « (le module flore n'est pas terminé) ».
- 3.3 : « … à vérifier auprès de la DDT ou de la préfecture » (avant : « sources non interrogées par l'application »).
- 4.3 : sans « (non enregistrée) » ni « (diagnostic avec seuils sourcés, non encore construit) ».
- 2.1 (nouvelles forêts) : région forestière « à lire sur la carte des régions forestières de la DRAAF » ; « présentation de
  la sylvoécorégion, d'après le SRGS ou l'IGN » ; accord de « commune introuvable ».
- 5.2 : « corriger dans les feuilles « Coupes » et « Travaux » les N lignes non reprises (liste ci-dessus) ».
- Accords : « 1 unité », « 2 unités » au lieu de « unité(s) » (2.4 et 5.5).

## Unité sans traitement (rubrique 5.1)

La proposition de la rubrique 5.1 ne parle que des unités qui ont un itinéraire choisi ; les autres étaient passées sous
silence et la rubrique comptait comme remplie. Elles sont maintenant listées dans un encadré « À COMPLÉTER » (« traitement à
choisir pour N unités sur M : … ») et la rubrique reste « partielle ». Rien n'est inventé pour ces unités.

## Vérifications

- `tests-unitaires.txt` : 458 tests dans 34 fichiers, aucun échec (4 tests nouveaux, `test_g170.py`, dont un qui relance le
  calcul avec six graines de hachage différentes ; deux textes attendus de `test_build_psg_docx.py` suivent la nouvelle
  écriture). Le chemin du compte Windows y est masqué.
- Brouillon Word produit avant et après sur les données d'essai (fiche complète et fiche du début), textes comparés ligne à
  ligne : dans le PSG seules les questions ci-dessus changent ; dans les notes du rédacteur deux lignes s'ajoutent (2.2, 2.3).
  Cinq productions de la fiche complète avec des graines différentes donnent le même texte et le même manifeste.
- Les 66 fichiers Python sont lus sans erreur de syntaxe par le Python 3.11 du conteneur (lecture seule, pas une validation).

## Reste

- Les données d'essai n'ont pas d'essences à égalité : ce cas est couvert par les tests seulement.
- L'unité sans itinéraire a été essayée à la main (itinéraire de 1-T1 retiré en mémoire, sans toucher aux données) : l'encadré
  « traitement à choisir pour 1 unité sur 3 : 1-T1 » sort et la rubrique 5.1 devient partielle. Aucun test automatique ne
  produit ce cas de bout en bout.
- Les fichiers de région forestière déjà produits gardent leur ancien texte jusqu'à la prochaine relance de l'étape.
- Validation Docker à faire.
