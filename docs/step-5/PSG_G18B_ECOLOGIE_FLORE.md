# PSG-G18b — Indications écologiques des espèces dans le « Relevé de terrain » (2026-12-11, soirée)

Suite directe de G18, à la demande de François (« continue un max la flore … relève de nouvelles infos sur les pages
afin d'aider pour les acidités etc. »). Exécution **locale**, PAS une validation Docker. Le module flore reste loin
d'être terminé : rien n'est interprété, aucune station ni aucun pH n'est déduit.

## 1. Lecture (données dans data/, hors Git)

- `data/flore/ligneux-ecologie-premiere-passe/` (nouveau) : pour les 291 fiches hors herbacées de la Flore forestière
  française, tome 1 (arbres, arbustes, fougères, mousses), l'écogramme (8 rangées d'humidité × 6 colonnes d'acidité,
  même codage que la seconde passe des herbacées : foncé, gris clair, douteux, blanc) et quatre extraits courts de la
  rubrique « Données autécologiques » (lumière, humus et sol, humidité, caractère indicateur).
  - 270 fiches lues pour cette passe (269 grilles ; Viscum album, p. 893 : grille hors de la photo), pages tournées ou
    peu nettes relues agrandies ou en page entière ; 21 fiches du pilote 5D-B0a reprises (grilles lues case par case en
    deux passes), dont les extraits de texte ont été lus pour cette passe.
  - Lecture IA non vérifiée (`AI_FIRST_PASS`, `UNREVIEWED`), extraits courts (`SHORT_EXCERPT`), ouvrage protégé
    (`RIGHTS_REVIEW_REQUIRED`, usage personnel). Détail, scripts et sources dans son `LISEZMOI.txt`.
- Contrôle de cohérence de **lecture** grille ↔ caractère indicateur (`controle.py`, repère hydrique = libellés de la
  Fig. 3 de l'ouvrage à une rangée près ; repère acidité grossier) : 257 fiches ligneuses contrôlées, 5 signalées
  (2 relues : grille conforme à la photo ; 1 faux signal du repère ; Bazzania trilobata et Prunus avium à relire) ;
  568 fiches herbacées contrôlées, 6 signalées, non corrigées. Viburnum tinus (p. 891) signalé puis relu agrandi et
  corrigé (foncé aa-a). Ce contrôle n'est pas une règle botanique.
- L'ouvrage ne donne pas la légende des deux teintes (recherche faite au pilote) : l'écran dit « foncé » et « gris
  clair », jamais « optimum » comme un fait ; le sens « optimum / toléré » est rappelé comme une indication de
  François, à confirmer.

## 2. Code

- `tooling/psg/flore_ref.py` : `attach_ecology()` joint à chaque espèce de la liste de référence son écogramme et ses
  extraits (herbacées par numéro de page, autres fiches par nom latin) ; une grille mal formée n'est jamais complétée ;
  `eco_axes()` reprend les libellés des rangées et colonnes de la Fig. 3. Quatre chemins facultatifs (`eco_herb_grilles`,
  `eco_herb_textes`, `eco_ligneux`, `eco_axes`) : sans ces fichiers, l'écran reste celui de G18.
- `tooling/psg/saisie.html`, écran « Relevé de terrain » :
  - tableau « Espèces notées » : colonne « Indications de la fiche » (mini-écogramme et caractère indicateur ; un clic
    déplie lumière, humus et sol, humidité, page de la fiche) ;
  - recherche : mini-écogramme et caractère indicateur à côté de chaque nom proposé ;
  - « Superposition des écogrammes » (dès deux espèces notées qui en ont un) : chaque case compte les espèces dont la
    fiche est foncée à cet endroit, libellés de la Fig. 3, mention « superposition, pas un diagnostic ».
- Aucun changement de la fiche de saisie, du brouillon ni des tableaux : rien n'est écrit dans le PSG.

## 3. Vérifications (locales)

- Tests `tooling/psg` : 104/104 (nouveau `test_ecology`, tests isolés de data/).
- Couverture : 290/290 espèces ligneuses et autres (289 écogrammes, 257 caractères indicateurs ; les essences
  introduites n'en ont souvent pas) et 569/569 herbacées (568 écogrammes).
- Essai sur une copie de la fiche des Combes (unité 2-T3, sept espèces notées, rien enregistré) : affichage des
  écogrammes, extraits dépliables, superposition cohérente avec les grilles.

## 4. Reste ouvert

- Relecture humaine des grilles et extraits (priorité : `controle.json`, cases douteuses) ; sens des deux teintes.
- Usage au-delà de l'aide à la saisie (par exemple aide au choix de la station) : décision de François, non commencée.
- Relevés de terrain réels au printemps.

Preuves : [evidence/local-psg-g18b-2026-12-11/](evidence/local-psg-g18b-2026-12-11/README.md).
