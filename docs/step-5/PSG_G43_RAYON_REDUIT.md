# PSG-G43 — Rayon réduit en bordure (2026-12-12)

Demande de François (13 h 59, heure de Paris) : recalculer la taille de la placette quand un cercle entier ne tient pas,
pour qu'elle « tienne parfaitement dans la parcelle » et qu'on ait « le chiffre exact ». Exécution **locale**, PAS Docker.

Choix fait (annoncé à François, qui peut demander le rectangle) : **cercle à rayon réduit** plutôt que carré ou
rectangle. Même méthode de terrain (un ruban), et le classeur a déjà une case « Rayon Placette » par placette, que le
moteur d'inventaire lit (surface π × R² × fraction, décision D2 ; ovale en pente, D6). Un rectangle demanderait
quatre coins posés à la boussole et une convention de surface que le classeur ne prévoit pas.

- Trois façons de placer, au choix sur l'écran : **rayon réduit en bordure** (par défaut pour un nouveau plan),
  cercles entiers dans l'unité (G42), cercles entiers avec débordement possible (G36 à G41).
- Rayon réduit : chaque placette reçoit min(rayon de la fiche, distance au bord de son unité), arrondi au centimètre
  inférieur ; le cercle tient donc dans l'unité. Sous le **rayon minimum** donné par l'utilisateur, pas de placette.
  Aucune valeur par défaut (interdit d'inventer un seuil) ; repère cité à l'écran : eforOwn ECH-04, p. 11, « entre 15
  et 25 » tiges de 7,5 cm et plus par placette, ajouté aux repères du lot G39 (UNREVIEWED, jamais appliqué).
- Chaque placette porte `radius_m` et `area_m2` ; le taux de sondage compte les surfaces réelles ; la carte du PC
  écrit « P2 · R 14,1 ». Limite dite à l'écran : la précision calculée suppose des placettes de taille voisine.
- Téléphone (version 7) : rayon de la placette prévue sur la carte et dans le guidage ; nouveau champ « Rayon de la
  placette (m) », prérempli quand la placette est liée à une placette prévue réduite ; longueur à tendre en pente
  recalculée avec ce rayon (fiche « Classification », décision du 10/12/2026). Colonne « rayon (m) » ajoutée en fin
  du `placettes.csv` importé sur le PC.

Bois d'entraînement V2, CV 25 %, ± 15 %, rayon minimum 10 m : 9 placettes sur 9 calculées (7 avec les cercles
entiers), dont 5 à rayon réduit (10,77 à 16,44 m) ; aucune dans 1-T1 (0,39 ha, aucun nœud de la grille de 40 m).

Vérifications locales : tests `tooling/psg` 166/166 ([preuves](evidence/local-psg-g43-2026-12-12/README.md)) ;
écran essayé dans le navigateur sur le V2.
