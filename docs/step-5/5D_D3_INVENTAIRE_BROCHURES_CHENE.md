# Préparation 5D-D3 — Inventaire contrôlé des énoncés chiffrés des 6 brochures « Développer le chêne en Bourgogne », du guide du traitement irrégulier des chênaies et de la fiche travaux 2017 (10/12/2026)

Statut : **UNREVIEWED — relevé de l'assistant (lecture IA), vérifié par la machine, non relu par un humain.** Aucun seuil
n'est activé (`activation: NONE`), aucune règle n'est créée, rien n'est chargé en base. Ce relevé prépare une décision
de l'utilisateur sur les sources candidates des seuils du diagnostic des peuplements (5D-D3).

- Inventaires : `sources/corpus/inventory/fr-cnpf-brochure-<slug>.statements.json` (schéma
  `brochure-statements-inventory-v1`), un fichier par brochure.
- Vérificateur : `tooling/corpus/inventory_brochures.py` — B01 schéma et clés (aucune clé de règle, de seuil actif ni de
  décision) ; B02 conformité au manifeste verrouillé ; B03 UNREVIEWED, aucune validation humaine, aucune activation ;
  B04 clés, pages, thèmes ; B05 chaque extrait retrouvé sur sa page ; B06 chaque valeur présente dans son extrait, nombre
  lu identique au texte, unité déclarée ; B07 ambiguïtés déclarées, citées et ouvertes. Auto-contrôle : 18 altérations
  par brochure, toutes détectées. Branché dans `run-5da.sh`.
- Les figures dont le texte extrait était ambigu (classes de surface terrière, DIAG p. 2) ont aussi été regardées à
  l'écran ; la note de l'énoncé le dit.
- Portée écrite : Bourgogne. Les Combes sont en Saône-et-Loire, mais aucune brochure ne donne de domaine de validité
  station par station : **rattachement non établi**.
- Les orientations de gestion (rotations, prélèvements) sont relevées telles qu'écrites, jamais comme des
  recommandations de l'application.

## Énoncés

107 énoncés : DIAG (diagnostic, mars 2012) 18, BM (bois moyens, mars 2012) 17, PAUV (chênaies pauvres, mars 2012) 7,
TI (traitement irrégulier des chênaies de Bourgogne, 64 p.) 24, CSP (chêne sessile, chêne pédonculé) 5, EJ (entretien
des jeunes peuplements) 8, REN (renouveler un peuplement de chêne) 11, TRAV (traitement irrégulier des chênaies, travaux, décembre 2017) 17. Les cellules de tableau sont relevées une par une
(la disposition du texte extrait varie selon la version de poppler). Les autres pages de TI (martelage, soins culturaux,
inventaires) ne sont pas inventoriées. **Les prix indicatifs de 2011 (€ HT) des brochures EJ, REN et PAUV ne sont pas
relevés** : ce sont des tarifs, hors du périmètre de ce relevé et jamais utilisables sans validation.

### `fr-cnpf-brochure-chene-diagnostic-2012` (18 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| DIAG-01 | 2 | surface terrière | « G < 5 m2/ha » | 5 m2/ha (m²/ha) | AMB-2, AMB-7 | classe « Ruiné » de la figure « CLASSES DE SURFACE TERRIERE » (libellé vérifié visuellement ; source écrite des figures : typologie du CRPF Centre - Ile de France) |
| DIAG-01b | 2 | surface terrière | « 5 < G < 10 m2/ha » | 5 < G (m²/ha) ; 10 m2/ha (m²/ha) | AMB-2, AMB-7 | classe « Pauvre » de la figure (libellé vérifié visuellement) |
| DIAG-01c | 2 | surface terrière | « 10 < G < 15 m2/ha » | 10 < G (m²/ha) ; 15 m2/ha (m²/ha) | AMB-2, AMB-7 | classe « Assez dense » de la figure (libellé vérifié visuellement) |
| DIAG-02 | 2 | surface terrière | « 15 < G < 18 m2/ha » | 15 (m²/ha) ; 18 m2/ha (m²/ha) | AMB-1, AMB-7 | classe « Dense » de la figure (vérifié visuellement) |
| DIAG-03 | 2 | surface terrière | « Peuplement riche G > 20 m2/ha » | 20 m2/ha (m²/ha) | AMB-1 | sur la figure, la couleur « riche » commence à 18 alors que le libellé dit > 20 (vérifié visuellement) |
| DIAG-04 | 2 | surface terrière | « elle dépasse rarement la valeur de 30 m2/ha » | 30 m2/ha (m²/ha) |  |  |
| DIAG-06 | 3 | diamètre | « si la surface terrière du peuplement est inférieure à 10 m2 » | 10 m2 (m²/ha) |  | déclencheur écrit d'une description par placettes circulaires |
| DIAG-07 | 3 | diamètre | « Petit Bois PB De 17,5 cm à 27,5 cm » | 17,5 cm (cm) ; 27,5 cm (cm) | AMB-3, AMB-5 |  |
| DIAG-08 | 3 | diamètre | « Bois Moyen BM De 27,5 cm à 47,5 cm » | 27,5 cm (cm) ; 47,5 cm (cm) | AMB-3 |  |
| DIAG-09 | 3 | diamètre | « Gros Bois GB De 47,5 cm à 67,5 cm » | 47,5 cm (cm) ; 67,5 cm (cm) | AMB-5 |  |
| DIAG-10 | 3 | méthode | « Une placette circulaire de 18 m » | 18 m (m) |  |  |
| DIAG-11 | 4 | surface terrière | « Gestion des peuplements ruinés (moins de 5 m2 à l'hectare) » | 5 m2 (m²/ha) |  |  |
| DIAG-12 | 4 | surface terrière | « Gestion des peuplements moyens à riches (surface terrière de 10 à 20 m2 à l'hectare) » | 10 (m²/ha) ; 20 m2 (m²/ha) | AMB-1 |  |
| DIAG-13 | 4 | surface terrière | « Gestion des peuplements pauvres (surface terrière de 5 à 10 m2 à l'hectare) » | 5 (m²/ha) ; 10 m2 (m²/ha) |  |  |
| DIAG-14 | 4 | rotation | « tous les 10 à 12 ans » | 10 (ans) ; 12 ans (ans) |  |  |
| DIAG-15 | 4 | prélèvement | « autour de 10 m3 par ha » | 10 m3 (m³/ha) |  |  |
| DIAG-16 | 4 | surface terrière | « surface terrière inférieure à 12 m2 à l'hectare ou zones sans futaie » | 12 m2 (m²/ha) |  |  |
| DIAG-17 | 4 | rotation | « Si la surface terrière est proche ou supérieure à 20 m2 à l'hectare, les coupes seront réalisées tous les 5 à 8 ans. » | 20 m2 (m²/ha) ; 5 (ans) ; 8 ans (ans) | AMB-1 |  |

### `fr-cnpf-brochure-chene-bois-moyens-2012` (17 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| BM-01 | 1 | diamètre | « bois moyens (30 à 45 cm de diamètre) » | 30 (cm) ; 45 cm (cm) | AMB-3 |  |
| BM-02 | 1 | densité | « Densité plus de 160 tiges/ha » | 160 tiges/ha (tiges/ha) |  |  |
| BM-03 | 1 | surface terrière | « Surface terrière supérieure à 18 m²/ha » | 18 m²/ha (m²/ha) | AMB-1 |  |
| BM-04 | 1 | rotation | « répétées tous les 5 à 8 ans » | 5 (ans) ; 8 ans (ans) |  |  |
| BM-05 | 1 | prélèvement | « ne dépassera jamais 25 % du volume sur pied » | 25 % (% du volume sur pied) |  |  |
| BM-06 | 2 | densité | « Densité de 90 à 160 tiges à l'hectare » | 90 (tiges/ha) ; 160 tiges (tiges/ha) |  |  |
| BM-07 | 2 | surface terrière | « Surface terrière de 10 à 18 m²/ha » | 10 (m²/ha) ; 18 m²/ha (m²/ha) | AMB-7 |  |
| BM-08 | 2 | densité | « Densité de 45 à 90 tiges à l'hectare » | 45 (tiges/ha) ; 90 tiges (tiges/ha) | AMB-4 |  |
| BM-09 | 2 | surface terrière | « Surface terrière comprise entre 5 et 10 m²/ha » | 5 (m²/ha) ; 10 m²/ha (m²/ha) | AMB-7 |  |
| BM-10 | 2 | prélèvement | « Les coupes d'amélioration seront légères (15 à 20 % du volume sur pied) » | 15 (% du volume sur pied) ; 20 % (% du volume sur pied) |  |  |
| BM-11 | 2 | densité | « plus de 135 tiges par hectare ou plus de 15 m²/ha de surface terrière » | 135 tiges (tiges/ha) ; 15 m²/ha (m²/ha) |  |  |
| BM-12 | 2 | rotation | « tous les 8 à 10 ans » | 8 (ans) ; 10 ans (ans) |  |  |
| BM-13 | 2 | densité | « Dans les peuplements de 90 à 135 tiges à l'hectare (10 à 15 m2/ha de surface terrière) » | 90 (tiges/ha) ; 135 tiges (tiges/ha) ; 10 (m²/ha) ; 15 m2/ha (m²/ha) |  |  |
| BM-14 | 2 | rotation | « les coupes seront moins fréquentes (12 à 15 ans) » | 12 (ans) ; 15 ans (ans) |  |  |
| BM-15 | 2 | rotation | « L'éclaircie de taillis répétée à rotation de 8 à 15 ans » | 8 (ans) ; 15 ans (ans) |  |  |
| BM-16 | 2 | densité | « moins de 45 tiges à l'hectare ou moins de 5 m²/ha de surface terrière » | 45 tiges (tiges/ha) ; 5 m²/ha (m²/ha) | AMB-4 | cas « très pauvres » ; « ou » tel qu'écrit |
| BM-17 | 4 | méthode | « chemins d'exploitation de 4 mètres de largeur ouverts de façon systématique tous les 20 mètres » | 4 mètres (m) ; 20 mètres (m) |  |  |

### `fr-cnpf-brochure-chene-chenaies-pauvres-2012` (7 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| PAUV-01 | 1 | densité | « Moins de 30 chênes/ha » | 30 chênes/ha (chênes/ha) | AMB-4 |  |
| PAUV-02 | 1 | surface terrière | « Surface terrière inférieure à 10 m²/ha » | 10 m²/ha (m²/ha) |  |  |
| PAUV-03 | 2 | densité | « moins de 15 tiges à l'hectare, surface terrière inférieure à 5 m2 par hectare » | 15 tiges (tiges/ha) ; 5 m2 (m²/ha) |  | gros bois rares : plantation après coupe rase (orientation écrite) |
| PAUV-04 | 2 | densité | « Il reste plus d'une quinzaine de chênes par hectare » | quinzaine (chênes/ha) | AMB-4 | valeur approximative écrite en toutes lettres : nombre non lu |
| PAUV-05 | 2 | rotation | « Tous les 8 à 15 ans (selon la richesse du sol) » | 8 (ans) ; 15 ans (ans) |  |  |
| PAUV-06 | 3 | méthode | « Réalisés au broyeur forestier tous les 6 à 12 m d'axe en axe » | 6 (m) ; 12 m (m) |  |  |
| PAUV-07 | 4 | densité | « compris entre 100 et 400 plants » | 100 (plants/ha) ; 400 plants (plants/ha) |  |  |

### `fr-cnpf-brochure-chene-traitement-irregulier-bourgogne` (24 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| TI-01 | 4 | volume | « dans une fourchette de l'ordre de 50 à 100 m3 /ha » | 50 (m³/ha) ; 100 m3 /ha (m³/ha) |  |  |
| TI-02 | 7 | couvert | « se situe idéalement entre 6/10° et 8/10° » | 6/10° (dixièmes de couvert) ; 8/10° (dixièmes de couvert) |  |  |
| TI-03 | 9 | prélèvement | « La coupe prélève peu (de 10 à 25 % du volume de la futaie), mais souvent (tous les 8 à 12 ans). » | 10 (% du volume de la futaie) ; 25 % (% du volume de la futaie) ; 8 (ans) ; 12 ans (ans) |  |  |
| TI-04 | 18 | surface terrière | « Avant la coupe, la surface terrière peut raisonnablement atteindre 17 à 18 m2/ha » | 17 (m²/ha) ; 18 m2/ha (m²/ha) |  |  |
| TI-05 | 18 | surface terrière | « au-delà de 20 à 21 m2/ha » | 20 (m²/ha) ; 21 m2/ha (m²/ha) |  |  |
| TI-06 | 18 | structure | « il peut atteindre au maximum 30 %. Après la coupe, il peut être réduit à moins de 20 %. » | 30 % (% de gros bois) ; 20 % (% de gros bois) |  | « il » : le nombre de gros bois (phrase précédente) |
| TI-07 | 18 | surface terrière | « 15 m2 /ha » | 15 m2 /ha (m²/ha) |  | tableau « Peuplement repère, données indicatives », ligne surface terrière (cellule lue dans le tableau, vérifiée visuellement) |
| TI-07b | 18 | couvert | « 6/10 ou 7/10e » | 6/10 (dixièmes de couvert) ; 7/10e (dixièmes de couvert) |  | même tableau, ligne « Couvert de la futaie » |
| TI-07c | 18 | densité | « 100 à 120 tiges/ha » | 100 (tiges/ha) ; 120 tiges/ha (tiges/ha) |  | même tableau, ligne « Densité » |
| TI-07d | 18 | structure | « 1/3 de petits bois » | 1/3 (proportion des tiges) |  | même tableau ; les lignes suivantes donnent 1/3 de bois moyens et 1/3 de gros bois |
| TI-07e | 18 | densité | « 15 à 30 tiges/ha » | 15 (tiges/ha) ; 30 tiges/ha (tiges/ha) |  | même tableau, ligne « Nombre de tiges d'avenir » |
| TI-08 | 22 | rotation | « Rotation : 8 à 12 ans - Prélèvements : au moins 50 % du volume » | 8 (ans) ; 12 ans (ans) ; 50 % (% du volume) |  |  |
| TI-09 | 23 | prélèvement | « cette coupe prélève entre 10 et 25 % du volume de bois d'œuvre » | 10 (% du volume de bois d'œuvre) ; 25 % (% du volume de bois d'œuvre) |  |  |
| TI-10 | 23 | surface terrière | « si G est inférieure à 12 m2/ha le peuplement doit être capitalisé » | 12 m2/ha (m²/ha) | AMB-6 |  |
| TI-11 | 23 | prélèvement | « si G est de 12 à 15 m2/ha, le peuplement doit s'enrichir encore. La coupe sera légère : prélèvement d'environ 10 % du volume sur pied » | 12 (m²/ha) ; 15 m2/ha (m²/ha) ; 10 % (% du volume sur pied) | AMB-7 |  |
| TI-12 | 23 | prélèvement | « si G est supérieure à 15 m2/ha, la situation est favorable. La coupe jardinatoire aura un prélèvement proche de l'accroissement : 15 à 25 % maximum du volume sur pied » | 15 m2/ha (m²/ha) ; 15 (% du volume sur pied) ; 25 % (% du volume sur pied) | AMB-7 |  |
| TI-13 | 37 | croissance | « 0,25 à 0,5 m2 / ha / an » | 0,25 (m²/ha/an) ; 0,5 m2 (m²/ha/an) |  | croissance moyenne écrite pour un capital d'environ 15 m²/ha (tableau) |
| TI-13b | 37 | croissance | « 2 à 3,5 m3 » | 2 (m³/ha/an) ; 3,5 m3 (m³/ha/an) |  | même tableau, en volume |
| TI-13c | 37 | croissance | « 2,5 % » | 2,5 % (% par an) |  | même tableau, taux |
| TI-14 | 37 | surface terrière | « peuplement inférieur à 13 m2/ ha : prélèvement inférieur à l'accroissement » | 13 m2/ ha (m²/ha) | AMB-6 |  |
| TI-15 | 37 | surface terrière | « peuplement de l'ordre de 15 m2/ ha : maintien du capital » | 15 m2/ ha (m²/ha) |  |  |
| TI-16 | 37 | surface terrière | « capital supérieur à 17 m2/ ha : le prélèvement peut dépasser légèrement l'accroissement » | 17 m2/ ha (m²/ha) |  |  |
| TI-17 | 37 | prélèvement | « Pour une rotation de 10 ans, par exemple, le prélèvement peut atteindre de 3 à 3,5 m2, soit 20 à 25 m3 /ha. Ceci revient à couper entre 15 et 20 % du capital sur pied. » | 10 ans (ans) ; 3 (m²/ha) ; 3,5 m2 (m²/ha) ; 20 (m³/ha) ; 25 m3 /ha (m³/ha) ; 15 (% du capital) ; 20 % (% du capital) |  |  |
| TI-18 | 38 | couvert | « Ce couvert doit représenter au moins 6/10e » | 6/10e (dixièmes de couvert) |  |  |

### `fr-cnpf-brochure-chene-sessile-pedoncule-2012` (5 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| CSP-01 | 1 | méthode | « au moins 40 cm de profondeur » | 40 cm (cm de profondeur de sol) |  | chêne sessile : sol profond pour produire du bois de qualité (tel qu'écrit) |
| CSP-02 | 4 | rotation | « tous les 7 à 12 ans en moyenne » | 7 (ans) ; 12 ans (ans) |  | chêne pédonculé : éclaircies |
| CSP-03 | 4 | densité | « environ 70 beaux chênes à l'hectare » | 70 beaux chênes (chênes/ha) |  | chêne pédonculé : objectif de sélection écrit |
| CSP-04 | 4 | rotation | « en moyenne tous les 8 à 15 ans » | 8 (ans) ; 15 ans (ans) |  | chêne sessile : éclaircies |
| CSP-05 | 4 | densité | « une centaine de beaux arbres à l'hectare » | centaine (arbres/ha) |  | chêne sessile ; valeur approximative écrite en toutes lettres : nombre non lu |

### `fr-cnpf-brochure-chene-entretien-jeunes-2012` (8 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| EJ-01 | 1 | densité | « Si la densité de plantation est inférieure à 400 tiges à l'hectare, prévoir un regarni complet » | 400 tiges (tiges/ha) |  |  |
| EJ-02 | 2 | rotation | « Dégager mécaniquement tous les 2 ou 3 ans » | 2 (ans) ; 3 ans (ans) |  |  |
| EJ-03 | 2 | méthode | « 2 à 6 entretiens » | 2 (entretiens) ; 6 entretiens (entretiens) |  | durant les 10 années qui suivent la plantation |
| EJ-04 | 3 | méthode | « station moyenne : 3 à 4 ans soit 3 à 4 dégagements » | 3 (ans) ; 4 ans (ans) ; 3 (dégagements) ; 4 dégagements (dégagements) |  |  |
| EJ-05 | 3 | méthode | « station riche : 8 à 10 ans, soit 4 à 6 dégagements » | 8 (ans) ; 10 ans (ans) ; 4 (dégagements) ; 6 dégagements (dégagements) |  |  |
| EJ-06 | 4 | densité | « laisser 600 à 1100 tiges de belle venue à l'hectare » | 600 (tiges/ha) ; 1100 tiges (tiges/ha) |  | dépressage, semis d'environ 3 m |
| EJ-07 | 4 | densité | « 70 chênes d'au moins 70 cm de diamètre sur station riche, 100 à 120 tiges de diamètre 55 - 60 cm sur station moyenne » | 70 chênes (chênes/ha) ; 70 cm (cm) ; 100 (tiges/ha) ; 120 tiges (tiges/ha) ; 55 (cm) ; 60 cm (cm) |  | objectif final écrit |
| EJ-08 | 4 | croissance | « ces diamètres seront atteints entre 90 et 150 ans » | 90 (ans) ; 150 ans (ans) |  |  |

### `fr-cnpf-brochure-chene-renouveler-2012` (11 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| REN-01 | 1 | surface terrière | « peuplement à dominante gros bois dont la surface terrière est inférieure à 5 m2 à l'hectare » | 5 m2 (m²/ha) |  | cas écrit d'une coupe rase suivie d'une plantation |
| REN-02 | 1 | structure | « 10 à 20 % de plants d'autres feuillus nobles » | 10 (% des plants) ; 20 % (% des plants) |  |  |
| REN-03 | 2 | densité | « préférer des densités de l'ordre de 1 100 tiges par hectare » | 1 100 tiges (tiges/ha) |  | plantation sur billon |
| REN-04 | 2 | densité | « on peut installer 400 à 800 plants à l'hectare » | 400 (plants/ha) ; 800 plants (plants/ha) |  | en présence de recrû naturel |
| REN-05 | 2 | densité | « protéger au moins 400 plants par hectare » | 400 plants (plants/ha) |  |  |
| REN-06 | 3 | densité | « plus de 30 semenciers à l'hectare » | 30 semenciers (semenciers/ha) | AMB-4 | condition écrite pour la régénération naturelle |
| REN-07 | 3 | prélèvement | « coupe d'au moins 50 % du volume » | 50 % (% du volume du taillis) |  |  |
| REN-08 | 3 | densité | « On gardera environ 50 beaux chênes (semenciers) à l'hectare » | 50 beaux chênes (chênes/ha) |  |  |
| REN-09 | 4 | densité | « zones vides de semis de plus de 10 ares » | 10 ares (ares) |  |  |
| REN-10 | 4 | densité | « à faible densité (100 à 400 tiges par hectare) » | 100 (tiges/ha) ; 400 tiges (tiges/ha) |  |  |
| REN-11 | 4 | structure | « 20 % environ du nombre de tiges » | 20 % (% du nombre de tiges) |  | autres essences gardées lors des dégagements |

### `fr-cnpf-brochure-chene-irregulier-travaux-2017` (17 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| TRAV-01 | 1 | rotation | « rotation assez courte (7 à 12 ans) » | 7 (ans) ; 12 ans (ans) |  |  |
| TRAV-02 | 1 | prélèvement | « prélèvement modéré (10 à 25 % du volume de la futaie) » | 10 (% du volume de la futaie) ; 25 % (% du volume de la futaie) |  |  |
| TRAV-03 | 1 | surface terrière | « une surface terrière comprise entre 2 et 4 m²/ha » | 2 (m²/ha) ; 4 m²/ha (m²/ha) | AMB-7 | taillis en sous-étage |
| TRAV-04 | 1 | couvert | « un couvert de l'ordre de 6 à 7/10ème de la surface » | 6 (dixièmes) ; 7/10ème (dixièmes) |  | futaie |
| TRAV-05 | 2 | croissance | « Un peuplement de 100m3/ha peut produire » | 100m3/ha (m³/ha) |  | exemple écrit, suite à la ligne suivante : « 20m3/ha en 10 ans » |
| TRAV-06 | 2 | croissance | « 20m3/ha en 10 ans. » | 20m3/ha (m³/ha) ; 10 ans (ans) |  |  |
| TRAV-07 | 3 | méthode | « diamètre de 10 à 15 m, soit 1 à 2 ares » | 10 (m) ; 15 m (m) ; 1 (ares) ; 2 ares (ares) |  | place d'un gros bois (cylindre du houppier) |
| TRAV-08 | 3 | diamètre | « PB = Petit Bois (D 20 – 25 cm) » | 20 (cm) ; 25 cm (cm) | AMB-8 |  |
| TRAV-09 | 3 | diamètre | « BM = Bois Moyen (D 30 à 45 cm) » | 30 (cm) ; 45 cm (cm) | AMB-3, AMB-8 |  |
| TRAV-10 | 3 | diamètre | « GB = Gros Bois (D 50 à 65 cm) » | 50 (cm) ; 65 cm (cm) | AMB-8 |  |
| TRAV-11 | 3 | diamètre | « TGB = Très Gros Bois (D 70 cm et +) » | 70 cm (cm) | AMB-5, AMB-8 |  |
| TRAV-12 | 4 | structure | « SEMIS < 50 cm » | 50 cm (cm de hauteur) |  |  |
| TRAV-13 | 4 | structure | « GAULE 2.5 cm < dia < 7.5 cm » | 2.5 cm (cm) ; 7.5 cm (cm) | AMB-7 |  |
| TRAV-14 | 4 | structure | « PERCHE dia > 7.5 cm » | 7.5 cm (cm) | AMB-5 | borne haute non écrite sur cette page ; page 3 : « De 7,5 cm à 17,5 cm » |
| TRAV-15 | 4 | densité | « il peut être recensé de 20 à 30 EqGB /ha » | 20 (EqGB/ha) ; 30 EqGB (EqGB/ha) |  |  |
| TRAV-16 | 5 | méthode | « seuls 50 à 80 % des collectifs » | 50 (% des collectifs) ; 80 % (% des collectifs) |  | collectifs nécessitant un travail effectif |
| TRAV-17 | 5 | rotation | « Un passage en soins culturaux tous les 5 à 10 ans » | 5 (ans) ; 10 ans (ans) |  |  |

## Ambiguïtés ouvertes (aucune n'est tranchée)

| Code | Objet | Constat |
|---|---|---|
| AMB-1 | Borne de la classe « riche » | DIAG : riche G > 20 m²/ha (libellé) mais couleur à partir de 18 ; classe Dense 15–18 ; BM : riche > 18 m²/ha ; l'intervalle 18–20 n'est pas nommé. |
| AMB-2 | Origine des classes de surface terrière | La figure de DIAG est attribuée à une typologie du CRPF Centre-Île-de-France : validité pour la Bourgogne non écrite. |
| AMB-3 | Bornes des bois moyens | BM : 30 à 45 cm (diamètres de classe probables) ; DIAG : 27,5 à 47,5 cm (bornes) ; correspondance non écrite. |
| AMB-4 | Critère de densité | Chênes/ha (chênaies pauvres) ou tiges de futaie/ha toutes essences (bois moyens) : non comparables sans décision. |
| AMB-5 | Petits et très gros bois | Le tableau des catégories commence à 17,5 cm et s'arrête à 67,5 cm ; les perches et les très gros bois, cités ailleurs, n'ont pas de borne écrite. |
| AMB-6 | Seuil de capitalisation | Traitement irrégulier : 12 m²/ha (p. 23) et 13 m²/ha (p. 37) pour la même phase de capitalisation. |
| AMB-7 | Bornes ouvertes ou fermées | « 5 < G < 10 », « de 10 à 18 », « de 12 à 15 » : l'appartenance des valeurs exactes aux bornes n'est pas écrite. |
| AMB-8 | Catégories de diamètre de la brochure travaux 2017 | PB 20–25, BM 30–45, GB 50–65, TGB 70 cm et + (valeurs de classe probables, intervalles entre classes non écrits) ; à rapprocher des bornes 27,5–47,5 de DIAG sans correspondance écrite. |

## Suite proposée (non commencée)

1. Relecture de ce relevé par l'utilisateur et décision sur AMB-1 à AMB-8.
2. Puis, seulement avec son accord : proposition de seuils candidats DRAFT pour 5D-D3 (classes de surface terrière et de
   densité), chacun relié à ses énoncés sources, toujours sans activation.
