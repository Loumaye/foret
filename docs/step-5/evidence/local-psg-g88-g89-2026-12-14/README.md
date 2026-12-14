# PSG-G88 et G89 (local, PAS Docker)

Accord de François du 14/12/2026 15h20 : « ok pour ta proposition de fusionner les travaux qui se ressemblent » et
« pour la longueur région 2.1, compare par rapport à celui que je t'avais fourni à la base ».

Exécution locale : pas une validation Docker. `tests-unitaires.txt` : 272 tests OK.

- G88 : `travaux_doublons.py` + route `/api/doublons` + encadré de l'écran Programme. L'appli PROPOSE les lignes de
  travaux qui disent la même chose qu'une autre ligne plus précise (même année, même unité) ; l'utilisateur décoche ce
  qu'il garde, retire, puis enregistre. Aucune équivalence de vocabulaire supposée hors pluriels et « naturel(le) ».
  Sur le V2 : 8 lignes proposées.
- G89 : 2.1 comparée au PSG des Combes fourni (environ 185 mots, sans compter le titre « b. Climat »). V2 : 291 → 233 mots.
  Commune, SER, région IFN et GRECO en une phrase (`compact_region`) ; renvois « § …, page … » retirés du texte (ils
  sont dans les sources) ; motif du guide de stations indicatif passé dans la source.
