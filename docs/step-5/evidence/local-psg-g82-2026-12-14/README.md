# Lot G82 — relevés du téléphone à ajouter à la fiche — exécution LOCALE

Exécution locale du 2026-12-14 (pas une validation Docker). Constat de François : flore et sol relevés au téléphone
et importés, mais absents des tableaux Flore et Sol. Le relevé était bien reçu (OneDrive, gardé dans
`releves-terrain/<id>/`) ; par conception, ses lignes ne vont dans la fiche qu'après relecture (« Ajouter les lignes
cochées » puis Enregistrer), et ce passage était peu visible.

- `reception.received` compte, par relevé, les espèces et sondages pas encore dans la fiche (`pending_flora`,
  `pending_soil`, repérés par « réf. téléphone <id> » dans les observations).
- Accueil : élément « Relevé du téléphone à ajouter à la fiche » dans « À faire », qui ouvre directement la relecture.
- Terrain : bouton « Relire et ajouter à la fiche (N) », ou « déjà dans la fiche » ; état relu après chaque enregistrement.
- Rien n'est ajouté sans la relecture de l'utilisateur.
- Test : `test_reception.StoreTests.test_pending_flora_until_added_to_the_form`.

Tests : `tests-unitaires.txt` (254 tests, OK).
