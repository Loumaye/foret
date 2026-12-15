# Lot PSG-G105 (15/12/2026) : tarifs de cubage du gestionnaire — local, PAS Docker

Décision de François du 15/12/2026 sur R-08 : « chaudé » (il saisit lui-même ses tarifs Chaudé 11 à 14 ; ouvrage protégé,
usage interne, non diffusable ; l'assistant n'en transcrit aucun chiffre).

- `tooling/psg/tarifs.py` : tarifs saisis par le gestionnaire (volume d'une tige par classe de 5 cm, nature du volume
  recopiée de l'ouvrage, source, origine), BROUILLON, gardés dans `data/tarifs-gestionnaire/tarifs.json` (hors Git,
  version précédente gardée) ; choix par unité et essence dans `inventaire/tarifs_choisis.json` de la forêt.
  Contrôles : classes multiples de 5 cm sans trou, volumes numériques positifs, nature, source et origine obligatoires.
- Calcul : volume/ha = Σ n × v(classe) / surface de la placette ; tiges sous la première classe non cubées (comptées) ;
  classe hors tarif, essence sans tarif ou natures différentes dans une unité : NON_EVALUABLE avec motif. Aucune
  interpolation, aucun coefficient.
- `placettes_synthese.synthesis(..., pick)` : volume par unité (moyenne, erreur type) ; rubrique 4.3 du PSG : colonne
  « Volume (m³/ha) », nature déclarée, tarifs cités, « tarifs saisis par le gestionnaire, non validés (brouillon) ».
- Appli du PC : écran « Tarifs de cubage » (menu Gestion) ; API `/api/tarifs` (lecture, enregistrement).
- Tests : `test_tarifs.py` (valeurs FICTIVES) ; 298 tests OK (`tests-unitaires.txt`), exécution locale, PAS Docker.
  Écran essayé dans le navigateur (saisie refusée sans nom ; affichage des volumes) sans écrire de tarif.
