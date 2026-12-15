# Lot PSG-G104 (15/12/2026) : annexe 1 reliée aux parcelles forestières, zonages déclarés — local, PAS Docker

Demandes de François (15/12, partie B de sa liste) :
- B7 « il n'y a pas d'endroit pour mettre les numéros de parcelles cadastrales » : la colonne « Parcelle(s) forestière(s) »
  de l'annexe 1 est désormais calculée d'après les contours (`nouveau.link_cadastre`, appelé à chaque enregistrement des
  unités ; `relink_cadastre` pour une forêt déjà découpée). Part de chaque parcelle cadastrale couverte par les unités de
  chaque parcelle forestière, estimée sur une grille de points ; tolérance de tracé de 1 % (réglage technique, pas une
  règle forestière). Forêt d'essai : A 676 → 1, A 682 → 2, tracé 1 → 3 ; le tableau « parcelle forestière → parcelles
  cadastrales » s'imprime.
- B9 : les trois zonages non interrogés par l'application (forêt de protection, arrêté de biotope, réglementation des
  boisements) reprennent la réponse du rédacteur à la question 3.3-1 (« Aucune » → « aucune (déclaré par le
  rédacteur) ») ; sans réponse, « à vérifier » comme avant. Aucune vérification administrative n'est simulée.
- Données (hors git, fiche v54 par l'appli) : doublon du Fusain d'Europe en 1-T1 retiré (ligne saisie à la main, gardé :
  le relevé du téléphone avec GPS), fautes de 4.1-2, 4.2-1 et des souhaits de 2-T2 corrigées à sa demande.

Tests : 292 OK (`tests-unitaires.txt`), exécution locale, PAS Docker. Brouillon v54 : contrôle PSG-G1 conforme.
