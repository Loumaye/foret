# Preuves locales PSG-G8n (2026-12-10) — exécution locale, PAS une validation Docker

Programme des Combes mis en conformité avec les règles du SRGS validées, à la demande du propriétaire (10/12, 23 h 15 :
« Fais tous les changements possibles qu'il faut pour que ça aille au mieux pour le CNPF »). Aucun changement de code ni de
règle : seule la fiche de saisie change (fiche v12, hors git, `data/combes/psg-2026-12-10/fiche_v12.py`, sha256 du fichier
produit 90761009c779…). Liste exacte des lignes : `programme-v11-v12.txt`.

- Coupes : conversion de 2028 des parcelles 1, 2 et 7 avancée en 2026 (7-T3 sans coupe depuis 2000, 7-T2 dû en 2027) ; coupe
  de chauffage de 6-T10 avancée de 2029 à 2027 ; coupe de balivage ajoutée en 2030 dans 1-T11 et 8-T11 (25 %, limite « moins de
  30 % » de la fiche 5.1) ; 19 coupes de bois de chauffage sans taux reçoivent 20 % (taux des autres coupes du PSG 2026-2045),
  sous la limite de chaque fiche.
- Travaux : 20 visites diagnostic pour les unités en fiche 1.3 (2-T7, 3-T6, 7-T2, 8-T7), l'année qui suit chaque coupe et à
  mi-rotation ; travaux à préciser des fiches 4.2 et 5.1 repris du PSG 2026-2045 pour le même type (9-T3 : irrégularisation 2030
  et 2042 ; 8-T11 : détourage et nettoiement 2032 ; 2-T12, 8-T12, 9-T12 : sélection et détourage léger de tiges d'avenir 2030).
- Réponses 5.1-1 et 5.4-1 : friches 6, 10A, 10B et 10C décrites en moindre intervention, cas « attente » du SRGS (fiche 7.0,
  p. 96-97), avec leurs motifs ; 9,5 % de la surface, sous le plafond de 10 %.

Résultat (`combes-v12-*`, `combes-v12-diff.txt`) : brouillon conforme (PSG-G1) ; rotations du programme : 27 unités, 0 à revoir
(5 en v11) ; travaux : 0 alerte (9 en v11) ; contrôles des coupes saisies : 0 alerte. Restent, sans être des écarts : 4 rappels
« possible, à argumenter » de la matrice pour la moindre intervention (argumentée en 5.4) et 8 jeunes peuplements « jamais »
éclaircis dont la 1re intervention se date d'après leur stade (dates du programme saisi).
