# PSG-G23 — Contrôles de cohérence du PSG (2026-12-11, soirée)

Demande : François, « vasy » à la proposition de mettre dans l'appli les contrôles de cohérence faits à la main en
relisant le brouillon v36, puis « vasy » sur la maquette du tableau de bord. Exécution **locale**, PAS une validation
Docker.

## 1. Règle

Chaque contrôle compare deux choses déjà écrites et montre les deux. Aucun seuil, aucune règle sylvicole, aucune
correspondance entre une catégorie du guide (« résineux », « feuillus précieux »…) et une essence ; l'appli ne corrige
rien et ne juge pas l'écart. Le résultat est une liste « à relire » (ou « alerte » pour une essence « à éviter ») ; il ne
change l'état d'aucune rubrique.

## 2. Contrôles (`tooling/psg/coherence.py`)

1. **Essences des travaux et guide de stations** : essences nommées dans la nature ou les observations d'une ligne de
   travaux, comparées au tableau du guide pour la station attribuée à l'unité (liste « conseillées » de l'objectif
   patrimonial si l'unité a cet objectif) :
   - « à éviter » : alerte ;
   - absente du tableau : à relire, avec les catégories du tableau citées telles quelles ;
   - nom de genre (« chênes ») quand le guide distingue les espèces : préciser l'essence.
   Noms reconnus : tableau du guide (exposants, « (gras) », « [sic] » et précisions retirés), libellés de l'inventaire,
   noms français des ligneux de la liste de référence (lecture IA de la Flore forestière française, non vérifiée).
2. **Objectif et programme** : objectif « valeur patrimoniale » (feuille Stations) avec une coupe ou une plantation
   prévue sur l'unité ou sa parcelle ; objectif « production ligneuse » avec l'itinéraire 7.0 (moindre intervention).
3. **Densités écrites et inventaire** : chaque « N tiges/ha » écrit dans la description d'un type (feuille Peuplements)
   est comparé à la densité de l'inventaire pour la strate choisie : par essence si une seule essence est nommée juste
   avant et figure sous ce nom dans l'inventaire, sinon au total. Pas de comparaison quand plusieurs essences sont nommées
   ou que le chiffre porte sur des classes de diamètre (« à partir de 20 cm »). Écart signalé dès l'unité près.

## 3. Affichage

- Tableau de bord : carte « Contrôles de cohérence » sous « Prochaines étapes », groupée par contrôle, bouton « Voir »
  (ligne de travaux filtrée, rubrique 5.5 ou fiche du peuplement). Recalculée à chaque enregistrement.
- Brouillon : encadré « CONTRÔLES DE COHÉRENCE (à relire ; ne fait pas partie du PSG) » après la 5.5 ; manifeste
  `coherence` (alertes, à relire, nombre par contrôle).

## 4. Code

- `tooling/psg/coherence.py` (nouveau, bibliothèque standard) : `vocabulary`, `find_species`, `classify`,
  `check_species`, `check_objectives`, `check_densities`, `run`.
- `tooling/psg/saisie.py` : `Session.coherence()`, clé `coherence` du tableau de bord.
- `tooling/psg/saisie.html` : `cohCard()`, `cohGo()`.
- `tooling/psg/build_psg_docx.py` : paramètre `woody_names` de `build()`, encadré après la 5.5, manifeste `coherence` ;
  `main` lit la liste des ligneux par `flore_ref.load_reference` (liste vide si absente).
- Tests : `test_coherence.py` (15 cas, données inventées) ; `test_dashboard` vérifie la clé `coherence`.

## 5. Vérifications (locales)

- Tests `tooling/psg` : 123/123 ([preuves](evidence/local-psg-g23-2026-12-11/README.md)).
- Essai sur une copie de la fiche v38 des Combes : 7 points à relire, aucune alerte (cèdre en 8-T7 absent du tableau de
  la station 10 ; six densités de la case « Essences principales » différentes de l'inventaire : T3, T6, T7, T8, T10,
  T12) ; même liste dans le brouillon de la copie, « PSG-G1 : brouillon conforme ».

## 6. Limites

- Seules les essences écrites sur les lignes de travaux sont contrôlées : les essences citées dans le texte d'une
  rubrique (par exemple 5.1) ne sont rattachées à aucune unité et ne sont pas lues.
- La liste des ligneux est une lecture IA non vérifiée ; un nom absent de toutes les listes n'est pas reconnu.
- Une orthographe de l'inventaire différente du texte (« Doulgas ») fait comparer au total : le message le dit.
