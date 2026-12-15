# Lot PSG-G106 (15/12/2026) : tarif Chaudé du gestionnaire lu dans sa fiche Excel — local, PAS Docker

Demande de François le 15/12/2026 : « la fiche Chaudé que je t'avais donnée, j'aimerais que tu la mettes dedans
directement » (autorisation du 10/12 : sa table Chaudé comme barème personnel, usage interne, source notée).

- `tarifs.read_chaude_xlsx` lit la feuille « Tarif Chaudé » de SA fiche (« Circonf », « Chaudé 7 » à « Chaudé 17 ») ;
  la table est enregistrée seulement dans `data/tarifs-gestionnaire/tarifs.json` (hors Git) ; aucun chiffre de la table
  n'est dans le dépôt ni dans les tests (table FICTIVE dans `test_tarifs.py`).
- Calcul repris de SA fiche (formule de la colonne J, feuille « CHENE sain ») : V = H × (C − dec × (H/2 − 1))² /
  (π × 40 000), C = ARRONDI(π × d ; 0), dec par RECHERCHEV approchée. Contrôle fait sur sa fiche : les 25 arbres de sa
  coupe 2024 donnent exactement le même volume que son Excel (écart 0).
- La hauteur H n'existe pas dans les placettes du téléphone : le gestionnaire saisit, par unité, le numéro Chaudé et la
  hauteur ; sans eux, volume NON_EVALUABLE avec motif. Nature du volume : « à préciser par le gestionnaire » (non
  devinée), modifiable à l'écran.
- Tests : 300 OK (`tests-unitaires.txt`), exécution locale, PAS Docker.
