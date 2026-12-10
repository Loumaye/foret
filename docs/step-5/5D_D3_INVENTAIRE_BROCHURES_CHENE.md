# 5D-D3 (préparation) — Inventaire des seuils écrits des 4 brochures chêne de Bourgogne (10/12/2026)

Statut : **BROUILLON — lecture de l'assistant, non relue, non vérifiée par la machine.** Aucun seuil n'est activé,
aucune règle n'est créée, rien n'est chargé en base. Ce relevé sert seulement à préparer une décision de l'utilisateur
sur les sources candidates des seuils du diagnostic des peuplements (5D-D3). Extraits courts, tels qu'écrits, avec la
page de fichier ; les figures ont été vérifiées visuellement quand le texte extrait était ambigu (signalé).

Sources (lots verrouillés le 10/12, copies fournies par l'utilisateur, droits : usage personnel, décision Q5) :

| Code | Lot | Fichier | Pages | Date écrite |
|---|---|---|---:|---|
| DIAG | `fr-cnpf-brochure-chene-diagnostic-2012` | diagnostic_des_peuplements_feuillus_a_base_de_chene.pdf | 4 | Mars 2012 |
| BM | `fr-cnpf-brochure-chene-bois-moyens-2012` | peuplements_a_bois_moyens.pdf | 4 | Mars 2012 |
| PAUV | `fr-cnpf-brochure-chene-chenaies-pauvres-2012` | sylviculture_chenaies_pauvres.pdf | 4 | Mars 2012 |
| TI | `fr-cnpf-brochure-chene-traitement-irregulier-bourgogne` | brochure_traitement_irregulier_chene.pdf | 64 | non relevée |

Émetteur : CRPF de Bourgogne (DIAG, BM, PAUV : série « Développer le chêne en Bourgogne » ; TI : avec l'AFI).
Portée écrite : Bourgogne. Les Combes (Saône-et-Loire) sont en Bourgogne, mais aucune brochure ne précise de domaine
de validité station par station : **rattachement non établi**.

## 1. Surface terrière (G) : classes de richesse

| Id | Source | Énoncé tel qu'écrit (extrait) | Valeurs | Remarque |
|---|---|---|---|---|
| G-01 | DIAG p2 (figure, vue) | « CLASSES DE SURFACE TERRIERE » : Ruiné G < 5 ; Pauvre 5 < G < 10 ; Assez dense 10 < G < 15 ; Dense 15 < G < 18 m²/ha | 5, 10, 15, 18 m²/ha | regroupés en « Peuplement pauvre » (< 10) et « Peuplement moyen » (10–18 sur la barre) |
| G-02 | DIAG p2 (figure, vue) | « Peuplement riche G > 20 m2/ha » | 20 m²/ha | **AMB-1** : la barre colorée change à 18, le libellé dit > 20 ; 18–20 non nommé |
| G-03 | DIAG p2 | elle « dépasse rarement la valeur de 30 m2/ha » | 30 m²/ha | ordre de grandeur, pas une classe |
| G-04 | DIAG p2 | source des figures : « la typologie des peuplements feuillus à chêne » CRPF Centre - Ile de France | — | **AMB-2** : classes empruntées à une autre région |
| G-05 | DIAG p4 | « Gestion des peuplements moyens à riches (surface terrière de 10 à 20 m2 à l'hectare) » | 10–20 | recoupe AMB-1 (moyen + riche = 10–20) |
| G-06 | DIAG p4 | « Gestion des peuplements pauvres (surface terrière de 5 à 10 m2 à l'hectare) » ; « ruinés (moins de 5 m2 à l'hectare) » | 5, 10 | cohérent avec G-01 |
| G-07 | DIAG p3 | si G « inférieure à 10 m2 (peuplements pauvres et taillis simples) » : affiner par placettes circulaires | 10 m²/ha | déclencheur de méthode, pas une classe |

## 2. Densité (tiges/ha) et G : peuplements à bois moyens et chênaies pauvres

| Id | Source | Énoncé (extrait) | Valeurs | Remarque |
|---|---|---|---|---|
| D-01 | BM p1 | « Peuplements riches » : « Densité plus de 160 tiges/ha » ; « Surface terrière supérieure à 18 m²/ha » | 160 t/ha ; 18 m²/ha | riche = > 18 ici (**AMB-1** : > 20 dans DIAG) |
| D-02 | BM p2 | « Peuplements moyens à riches » : « Densité de 90 à 160 tiges à l'hectare » ; « Surface terrière de 10 à 18 m²/ha » | 90–160 ; 10–18 | |
| D-03 | BM p2 | « Peuplements pauvres » : « Densité de 45 à 90 tiges à l'hectare » ; « Surface terrière comprise entre 5 et 10 m²/ha » | 45–90 ; 5–10 | |
| D-04 | BM p2 | « très pauvres » : « moins de 45 tiges à l'hectare ou moins de 5 m²/ha » | 45 ; 5 | « ou » : un seul critère suffit (tel qu'écrit) |
| D-05 | BM p2 | « plus de 135 tiges par hectare ou plus de 15 m²/ha » ; « de 90 à 135 tiges à l'hectare (10 à 15 m2/ha de surface terrière) » | 135 ; 15 ; 90 ; 10 | sous-classes des moyens à riches |
| D-06 | BM p1 | « bois moyens (30 à 45 cm de diamètre) » | 30–45 cm | **AMB-3** : DIAG p3 donne BM de 27,5 à 47,5 cm (bornes de classes vs diamètres centraux) |
| D-07 | PAUV p1-p4 (en-tête) | « Moins de 30 chênes/ha » ; « Surface terrière inférieure à 10 m²/ha » | 30 chênes/ha ; 10 m²/ha | **AMB-4** : 30 chênes/ha (une essence) vs 45 tiges/ha toutes futaies (D-03, D-04) |
| D-08 | PAUV p2 | gros bois « rares (moins de 15 tiges à l'hectare, surface terrière inférieure à 5 m2 par hectare) » : plantation après coupe rase | 15 t/ha ; 5 m²/ha | orientation, pas une classe |
| D-09 | PAUV p2 | « plus d'une quinzaine de chênes par hectare » : éclaircie de taillis | ~15 chênes/ha | « une quinzaine » : valeur approximative telle qu'écrite |

## 3. Catégories de diamètre

| Id | Source | Énoncé (extrait) | Valeurs |
|---|---|---|---|
| C-01 | DIAG p3 | tableau (vu ; texte extrait en colonnes) : Petit Bois PB, de 17,5 cm à 27,5 cm (classes 20 et 25) | 17,5–27,5 cm |
| C-02 | DIAG p3 | tableau (vu) : Bois Moyen BM, de 27,5 cm à 47,5 cm (classes 30 à 45) | 27,5–47,5 cm |
| C-03 | DIAG p3 | tableau (vu) : Gros Bois GB, de 47,5 cm à 67,5 cm (classes 50 à 65) | 47,5–67,5 cm |

Les très gros bois sont cités (DIAG p1) sans borne dans ce tableau : **AMB-5**.

## 4. Prélèvements et rotations (orientations, pas des seuils de diagnostic)

| Id | Source | Énoncé (extrait) | Valeurs |
|---|---|---|---|
| R-01 | DIAG p4 | moyens à riches : « tous les 10 à 12 ans » ; coupes « autour de 10 m3 par ha » | 10–12 ans ; ~10 m³/ha |
| R-02 | DIAG p4 | dégagements si « surface terrière inférieure à 12 m2 à l'hectare » | 12 m²/ha |
| R-03 | DIAG p4 | G « proche ou supérieure à 20 m2 » : coupes « tous les 5 à 8 ans » | 20 ; 5–8 ans |
| R-04 | BM p1 | riches : prélèvement qui « ne dépassera jamais 25 % du volume sur pied » ; coupes « tous les 5 à 8 ans » | 25 % ; 5–8 ans |
| R-05 | BM p2 | moyens à riches : coupes « légères (15 à 20 % du volume sur pied) » ; 8 à 10 ans (> 135 t/ha) ou 12 à 15 ans (90–135 t/ha) | 15–20 % ; 8–10 / 12–15 ans |
| R-06 | BM p2 / PAUV p2 | éclaircie de taillis « à rotation de 8 à 15 ans » | 8–15 ans |
| R-07 | TI p23 | coupe jardinatoire tous les 8 à 12 ans, « entre 10 et 25 % du volume de bois d'œuvre » ; G < 12 : coupe repoussée ; 12 à 15 : ~10 % ; > 15 : « 15 à 25 % maximum » | 12 ; 15 m²/ha ; 10–25 % |
| R-08 | TI p37 | « inférieur à 13 m2/ ha » : capitalisation ; « de l'ordre de 15 m2/ ha » : maintien ; « supérieur à 17 m2/ ha » : prélèvement > accroissement | 13 ; 15 ; 17 m²/ha |
| R-09 | TI p22 | éclaircie de taillis : « Rotation : 8 à 12 ans - Prélèvements : au moins 50 % du volume, au premier passage » | 8–12 ans ; 50 % |

**AMB-6** : TI donne deux seuils de capitalisation différents (12 m²/ha p23, 13 m²/ha p37).

## 5. Peuplement repère du traitement irrégulier (TI)

| Id | Source | Énoncé (extrait) | Valeurs |
|---|---|---|---|
| T-01 | TI p18 | « Peuplement repère, données indicatives 15 m2 /ha 6/10 ou 7/10e 100 à 120 tiges/ha 1/3 de petits bois 1/3 de bois moyens 1/3 de gros bois » | 15 m²/ha ; couvert 6–7/10 ; 100–120 t/ha ; 1/3-1/3-1/3 |
| T-02 | TI p18 | avant coupe G « peut raisonnablement atteindre 17 à 18 m2/ha » ; « au-delà de 20 à 21 m2/ha » les jeunes chênes sous couvert ne se développent plus (phrase coupée à l'extraction, à relire) | 17–18 ; 20–21 m²/ha |
| T-03 | TI p18 | gros bois « au maximum 30 % » avant coupe, « moins de 20 % » après | 30 % ; 20 % |
| T-04 | TI p7 / p38 | couvert de la futaie « idéalement entre 6/10° et 8/10° » ; « au moins 6/10e » | 6/10–8/10 |
| T-05 | TI p37 | à ~15 m²/ha : croissance « 0,25 à 0,5 m2 / ha / an », « 2 à 3,5 m3 / ha / an », « 2,5 % » | valeurs moyennes indicatives |
| T-06 | TI p4 | taillis avec réserves : capital « de l'ordre de 50 à 100 m3 /ha » ; taillis « Jusqu'à 250 stères /ha » | ordres de grandeur |

## Ambiguïtés à trancher par l'utilisateur (aucune n'est tranchée ici)

| Code | Objet | Constat |
|---|---|---|
| AMB-1 | borne « riche » | DIAG : > 20 m²/ha (libellé) mais barre à 18 ; BM : > 18 m²/ha |
| AMB-2 | origine des classes | figure DIAG attribuée à une typologie du CRPF Centre-Île-de-France |
| AMB-3 | bornes BM | 30–45 cm (BM p1) vs 27,5–47,5 cm (DIAG p3) : probablement diamètres de classe vs bornes, non confirmé |
| AMB-4 | critère de densité | chênes/ha (PAUV) vs tiges de futaie/ha (BM) |
| AMB-5 | très gros bois | catégorie citée sans borne |
| AMB-6 | seuil de capitalisation | 12 m²/ha (TI p23) vs 13 m²/ha (TI p37) |
| AMB-7 | bornes ouvertes ou fermées | « 5 < G < 10 », « de 10 à 15 » : appartenance des valeurs exactes (10, 15…) non écrite |

## Suite proposée (non commencée)

1. Relecture par l'utilisateur de ce relevé et décision sur AMB-1 à AMB-7.
2. Si accord : inventaire machine-vérifié (extraits retrouvés sur leur page par l'outillage, comme 5D-A2), puis
   proposition de seuils candidats DRAFT pour 5D-D3, toujours sans activation.
