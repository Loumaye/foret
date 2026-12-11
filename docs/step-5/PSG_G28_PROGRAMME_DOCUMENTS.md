# PSG-G28 — Écran Programme (calendrier) et Documents (2026-12-12, nuit)

Maquettes 5 (Programme ordinateur et téléphone, Documents) montrées le 11/12 ; accord de François (« vasy ») le
12/12 vers 0 h. Exécution **locale**, PAS une validation Docker.

## Programme

- Nouvel écran `#programme` (icône Programme de la colonne, entrée « Calendrier » du menu Gestion).
- Ordinateur : grille unités × années de la période du PSG ; une pastille C par coupe, T par travaux ; filtre
  Tout / Coupes / Travaux. Unités écrites hors de la liste des unités (parcelle entière par exemple) : ligne à part
  « (hors liste) ». Lignes sans année, hors période ou sans unité : listées sous la grille, rien n'est caché.
- Les pastilles reprennent l'état des contrôles de la ligne (contour orange : à revoir ; rouge : à corriger), avec le
  motif au survol ; aucun contrôle nouveau.
- Clic sur une pastille : fiche de la ligne à droite (année, unité, nature, surface, taux, OLD, observations) ;
  Voir dans le tableau, Dupliquer, Supprimer (avec Annuler). Les modifications sont celles des tableaux Coupes et
  Travaux : mêmes lignes, même enregistrement.
- Clic sur une case vide : « + Coupe ici » / « + Travaux ici » (année et unité déjà remplies, le reste vide).
- Pour laisser la place aux 20 années, le menu des sous-écrans est masqué sur cet écran en dessous de 1500 px de
  large (la colonne d'icônes reste).
- Téléphone : liste par année ou par unité, en cartes ; un appui ouvre la fiche, « Retour au calendrier ».

## Documents

- Pastille d'état par document : « à jour pour la fiche vNN », « à produire pour la fiche vNN » ou « pas encore
  possible » (avec le motif) ; « Dernier produit » et bouton « Ouvrir le dernier » quand un document du même genre
  existe pour une fiche plus ancienne. Production inchangée.

## Vérifications (locales)

- Tests `tooling/psg` : 128/128 ([preuves](evidence/local-psg-g28-2026-12-12/README.md)).
- Essai sur une copie de la fiche v41 (port 8799, rien enregistré) : année 2026 → 2027 déplace la pastille ;
  case vide 6-T13 × 2030 → « + Travaux ici » crée Travaux 73 (6-T13, 2030) ; Supprimer le retire avec Annuler ;
  grille sans défilement horizontal à 1280 px ; téléphone 390 px : liste par année et fiche.
- Appli réelle (fiche v48, lecture seule) : Programme et Documents affichés à 1280 px.
