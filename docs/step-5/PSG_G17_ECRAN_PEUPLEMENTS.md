# PSG-G17 — Écran « Peuplements » (description des types pour la rubrique 4.3)

Date : 2026-12-11. Exécution locale seulement, PAS une validation Docker.

## 1. Demande

François (2026-12-11) : « dans l'appli, il n'y a pas de bouton pour pouvoir saisir les informations des peuplement ».
Maquette montrée le même jour (planche 5 « Peuplements » des maquettes G16), réponse : « c'est top pour la partie
peuplment tu peux mettre sur l'appli ».

## 2. Ce que l'écran fait

- Liste des types de peuplement de la forêt (codes de la reconstruction), avec surface, nombre d'unités, strate
  d'inventaire et état « décrit / à décrire ».
- Pour un type :
  - strate d'inventaire choisie par le rédacteur parmi les strates du run strict ; la réponse 4.3-1 est lue pour
    PROPOSER une strate (nom identique sans casse ni accents), reprise seulement au clic ;
  - mesures de la strate en lecture seule (tiges/ha, surface terrière, Dg, diamètre moyen ; motif si non calculable) ;
  - hauteurs dominantes LiDAR par unité et classement 4.4 des unités, en lecture seule (le classement validé ne se
    change pas ici) ;
  - cases de la rubrique 4.3 en texte libre : essences principales, accompagnement, structure (petits, moyens, gros
    bois), âge ou stade, qualité, vigueur, état sanitaire, régénération, sous-étage, observations ; pour chacune une
    source au choix (ancien PSG, propriétaire, relevé de terrain, inventaire, gestionnaire) ; une case vide reste vide ;
  - aperçu de la ligne qui ira dans le brouillon ; texte actuel de la réponse 4.3-2 pour mémoire ;
  - unités du type avec surface, hauteur LiDAR, classe SRGS, itinéraire, dernière coupe, tiges d'avenir, et lien vers
    l'itinéraire de l'unité.

## 3. Données

- Fiche de saisie (`psg_form.py`) : feuille facultative « Peuplements » (une ligne par type : code, type, strate,
  dix cases de description, « Sources des cases » sous la forme « case : source ; … »). Elle n'est écrite que si au moins
  un type est décrit ; une fiche sans cette feuille reste lue comme avant (`read_stands` renvoie None).
- Serveur (`saisie.py`) : lecture de la feuille, données de l'écran (`peuplements()`), contrôle à l'enregistrement
  (type connu, strate présente dans l'inventaire), relecture du fichier écrit avant de le garder. Comme pour le reste,
  chaque enregistrement écrit une nouvelle version de la fiche.
- Brouillon (`build_psg_docx.py`) : en 4.3, après les tableaux d'inventaire, tableau « Description des types de
  peuplement, telle qu'écrite par le rédacteur » (type, strate, description) et ligne de sources ; rien n'est interprété
  ni complété. Sans feuille « Peuplements », le brouillon est identique octet pour octet (v20 → v23 vérifié).

Aucun seuil, aucune règle, aucune classification nouvelle : l'écran range et imprime ce que le rédacteur écrit.

## 4. Reste ouvert

- La rédaction des descriptions par François (rien n'est prérempli à partir du texte 4.3-2 existant).
- La rubrique 4.3 reste « partielle » tant que le diagnostic avec seuils sourcés (structure, richesse) n'existe pas.
- Retour de François à l'usage.

Preuves : [evidence/local-psg-g17-2026-12-11/](evidence/local-psg-g17-2026-12-11/README.md).
