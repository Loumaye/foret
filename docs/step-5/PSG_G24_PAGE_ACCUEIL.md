# PSG-G24 — Page d'accueil de l'appli (2026-12-11, soirée)

Demande : François, après relecture de la v41 : pas d'envoi au CNPF ; créer une page d'accueil avec des boutons
« créer un nouveau PSG », « gestion des PSG en cours d'application », « RTG / CBPS » et « fichiers en transition » (entre fin
de rédaction et agrément ; une fois validé, le PSG passe en cours d'application). Trois maquettes montrées ; il retient la
deuxième (style clair, bande en haut, barre en bas sur téléphone) : « j'aime bien ce style donc on va faire ça ». Exécution
**locale**, PAS une validation Docker.

## 1. Écran

- L'appli s'ouvre sur l'accueil (`#accueil`) ; les autres écrans gardent leur adresse (`#tableau`, `#rubriques`…).
- Bande verte en haut : nom de l'appli, bouton de la forêt ouverte (ouvre le tableau de bord), « Enregistré sur ce PC ·
  fiche vN ».
- Quatre boutons : Nouveau PSG, En transition, En application, RTG / CBPS, tous marqués « à venir » et inactifs.
- Carte « PSG en rédaction » : période, surface, parcelles, rubriques remplies, nombre de types, d'unités, de coupes et de
  travaux (tirés du tableau de bord) ; boutons Continuer la rédaction, Terrain, Documents.
- Carte « À faire » : contrôles de cohérence, rubriques ouvertes, brouillon à refaire, validations manquantes, puis les
  validations écrites regroupées ; chaque ligne ouvre l'écran concerné.
- Téléphone (moins de 760 px) : boutons sur deux colonnes, barre en bas Accueil, Rédaction, Terrain, Documents.
- Style clair fixe (lisible au soleil), même en thème sombre ; le reste de l'appli n'est pas encore restylé.
- Retour à l'accueil : bouton « Accueil » en tête du menu, ou clic sur le nom de l'appli.

## 2. Code

- `tooling/psg/saisie.html` : vue `home` (`#view-home`, hors du cadre `.app`), `renderHome()`, `homeTodo()`, `HI()` (icônes
  tracées par le navigateur, sans ressource externe), CSS `.hm-*` ; vue par défaut `home`.
- `tooling/psg/test_saisie.py` : `test_page_is_offline` vérifie la vue d'accueil.
- Aucune donnée nouvelle, aucun changement du serveur ni des documents produits.

## 3. Vérifications (locales)

- Tests `tooling/psg` : 123/123 ([preuves](evidence/local-psg-g24-2026-12-11/README.md)).
- Essai sur une copie de la fiche v41 (port 8799) : ordinateur 1280 px et téléphone 390 px ; « Continuer la rédaction »
  ouvre le tableau de bord, « Accueil » et le nom de l'appli y ramènent, une ligne « À faire » ouvre son écran, `#tableau`
  rouvre directement le tableau de bord.

## 4. Plus tard (noté, pas fait)

Contenu des quatre boutons ; même style pour le reste de l'appli ; allègement du Word et du PDF ; usage au téléphone sur le
terrain (l'appli ne tourne que sur le PC : il faudra un mode hors ligne avec synchronisation).
