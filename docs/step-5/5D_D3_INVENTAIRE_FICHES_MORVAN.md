# Préparation 5D-D3 — Transcription contrôlée des fiches chêne du « Guide du sylviculteur en Morvan » (10/12/2026)

Statut : **UNREVIEWED — transcription visuelle de l'assistant sur des scans, `human_validation: false`, `activation: NONE`.**
Ces deux fiches n'ont pas de couche texte : chaque énoncé est déclaré `VISUAL`, avec une note, et **la machine ne peut
pas vérifier que l'extrait figure sur la page** (B05 les compte comme lus visuellement). Elle vérifie le reste : manifeste
et empreinte du fichier, statuts, pages, valeurs présentes dans l'extrait transcrit, unités, ambiguïtés. Une relecture
humaine contre le scan est indispensable avant tout usage.

## Périmètre

- `fr-cnpf-brochure-chene-sessile-fiche-morvan` (CRPF de Bourgogne, guide du sylviculteur en Morvan) : 31 énoncés.
- `fr-cnpf-brochure-chene-rouge-fiche-morvan` (même guide) : 22 énoncés.

Le contrôleur `tooling/corpus/inventory_brochures.py` accepte depuis le 10/12 une brochure `text_layer: scan` **à la
seule condition que tous ses énoncés soient `VISUAL`** (B02) ; l'auto-contrôle remplace pour ces fichiers les altérations
d'extrait (M11, M12, sans objet) par M20 (un énoncé déclaré vérifié par la machine sur un scan doit échouer).

Portée : ces fiches concernent le Morvan. **Les Combes ne figurent pas dans la liste des communes du guide du Morvan**
(DC3-01 ouverte) : aucune de ces valeurs ne s'applique à la propriété sans décision de l'utilisateur. Les numéros
d'unités stationnelles cités (7, 8, 9, 10) renvoient au « guide simplifié du choix des essences dans le Morvan », sans
correspondance écrite avec le catalogue Morvan 2015 (AMB-14).

### `fr-cnpf-brochure-chene-sessile-fiche-morvan` (31 énoncés, tous VISUAL)

| Clé | Page | Thème | Transcription | Valeurs (unité) | Ambiguïtés | Note (après la mention de lecture) |
|---|---:|---|---|---|---|---|
| CSM-01 | 1 | diamètre | « Le peuplement atteint 7 cm de diamètre » | 7 cm (cm) |  | taillis jeune et vigoureux : balivage intensif |
| CSM-02 | 1 | densité | « sélection précoce de 800 à 1000 brins et baliveaux à l'hectare » | 800 (brins/ha) ; 1000 brins (brins/ha) |  |  |
| CSM-03 | 1 | densité | « 8 à 12 ans plus tard, désignation de 50 à 100 arbres-objectifs par hectare. » | 8 (ans) ; 12 ans (ans) ; 50 (arbres/ha) ; 100 arbres-objectifs (arbres/ha) |  |  |
| CSM-04 | 1 | prélèvement | « Prélèvement de 20 à 30 % des tiges. » | 20 (% des tiges) ; 30 % (% des tiges) |  |  |
| CSM-05 | 1 | rotation | « puis éclaircies tous les 8 à 15 ans. » | 8 (ans) ; 15 ans (ans) |  |  |
| CSM-06 | 1 | densité | « repérage de 50 à 100 baliveaux à l'hectare accompagnés de 300 brins de bourrage au maximum par hectare. » | 50 (baliveaux/ha) ; 100 baliveaux (baliveaux/ha) ; 300 brins (brins/ha) |  | peuplement de plus de 7 cm de diamètre |
| CSM-07 | 1 | densité | « Désignation de 150 à 200 arbres d'avenir par ha pour atteindre l'objectif de 50 à 100 arbres objectifs par hectare. » | 150 (arbres/ha) ; 200 arbres (arbres/ha) ; 50 (arbres/ha) ; 100 arbres objectifs (arbres/ha) |  | taillis vieillissant : détourage |
| CSM-08 | 1 | rotation | « À renouveler tous les 8-12 ans, selon la réaction du peuplement. » | 8 (ans) ; 12 ans (ans) |  |  |
| CSM-09 | 1 | prélèvement | « Prélèvement inférieur à 20 % du volume. » | 20 % (% du volume) |  | TSF, conversion en futaie régulière (réserve jeune) |
| CSM-10 | 1 | rotation | « Renouveler ces éclaircies (rotation 5 à 15 ans) jusqu'à la maturité des chênes. » | 5 (ans) ; 15 ans (ans) |  |  |
| CSM-11 | 1 | densité | « Recruter 70 à 80 arbres par hectare, susceptibles de produire une régénération de qualité. » | 70 (arbres/ha) ; 80 arbres (arbres/ha) |  | TSF, régénération naturelle : réserves à maturité |
| CSM-12 | 1 | surface terrière | « L'objectif est d'obtenir 12 à 15 m2 de surface terrière » | 12 (m²/ha) ; 15 m2 (m²/ha (« /ha » non écrit à cet endroit)) | AMB-6, AMB-12 | futaie irrégulière, dans la futaie ; « m2 » transcrit pour l'exposant |
| CSM-13 | 1 | rotation | « Rotation de 7 à 15 ans. » | 7 (ans) ; 15 ans (ans) |  | futaie irrégulière |
| CSM-14 | 1 | prélèvement | « le prélèvement ne doit pas excéder 30 % du volume du peuplement » | 30 % (% du volume) | AMB-12 |  |
| CSM-15 | 1 | prélèvement | « 10 % maximum si la surface terrière du peuplement est inférieure à 10 m2/ha » | 10 % (% du volume) ; 10 m2/ha (m²/ha) | AMB-7, AMB-12 |  |
| CSM-16 | 1 | prélèvement | « 20 % maximum si elle est comprise entre 10 et 15 m2/ha » | 20 % (% du volume) ; 10 (m²/ha) ; 15 m2/ha (m²/ha) | AMB-7, AMB-12 |  |
| CSM-17 | 1 | prélèvement | « 30 % maximum si elle est supérieure à 15 m2/ha » | 30 % (% du volume) ; 15 m2/ha (m²/ha) | AMB-7, AMB-12 |  |
| CSM-18 | 2 | densité | « Densité : 800 à 1100 tiges par hectare. » | 800 (tiges/ha) ; 1100 tiges (tiges/ha) |  | plantation |
| CSM-19 | 2 | méthode | « Plants : 1 à 2 ans, de 30 à 50 cm avec un bon système racinaire. » | 1 (ans) ; 2 ans (ans) ; 30 (cm) ; 50 cm (cm) |  |  |
| CSM-20 | 2 | méthode | « Dégagements réguliers : 3 à 5 dégagements » | 3 (dégagements) ; 5 dégagements (dégagements) |  |  |
| CSM-21 | 2 | diamètre | « intervient lorsque le diamètre est compris entre 10 et 15 cm. » | 10 (cm) ; 15 cm (cm) |  | désignation des arbres d'avenir |
| CSM-22 | 2 | densité | « Les 150 à 200 plus beaux chênes par hectare sont repérés puis élagués. » | 150 (chênes/ha) ; 200 plus beaux chênes (chênes/ha) |  |  |
| CSM-23 | 2 | rotation | « se succèdent tous les 10 à 15 ans selon la vigueur du peuplement. » | 10 (ans) ; 15 ans (ans) |  | éclaircies au profit des arbres d'avenir |
| CSM-24 | 2 | croissance | « un accroissement annuel moyen sur la circonférence d'au moins 1 à 1,6 cm » | 1 (cm/an de circonférence) ; 1,6 cm (cm/an de circonférence) |  | « sur station adaptée » |
| CSM-25 | 2 | croissance | « une largeur de cerne comprise entre 3 et 5 mm » | 3 (mm) ; 5 mm (mm) |  |  |
| CSM-26 | 2 | croissance | « produire du chêne de 60 cm de diamètre en 120 à 140 ans. » | 60 cm (cm) ; 120 (ans) ; 140 ans (ans) |  | « sur bonne station » |
| CSM-27 | 2 | station | « Profondeur minimum 50 cm, frais mais bien drainé. » | 50 cm (cm) |  |  |
| CSM-28 | 2 | climat | « Température moyenne annuelle supérieure à 8°C. » | 8°C (°C) | AMB-13 |  |
| CSM-29 | 2 | station | « Chênaie-charmaie assez riche de fond de vallon et bas de versant : Unité N°7 » | N°7 (numéro d'unité stationnelle) | AMB-14 | unités stationnelles à privilégier (guide simplifié du choix des essences dans le Morvan) |
| CSM-30 | 2 | station | « Chênaie mixte-charmaie peu acide sur sol sain : Unité N°8 » | N°8 (numéro d'unité stationnelle) | AMB-14 |  |
| CSM-31 | 2 | station | « Chênaie mixte peu acide sur sol temporairement engorgé : Unité N°9 » | N°9 (numéro d'unité stationnelle) | AMB-14 |  |

### `fr-cnpf-brochure-chene-rouge-fiche-morvan` (22 énoncés, tous VISUAL)

| Clé | Page | Thème | Transcription | Valeurs (unité) | Ambiguïtés | Note (après la mention de lecture) |
|---|---:|---|---|---|---|---|
| CRM-01 | 1 | croissance | « l'accroissement annuel sur la circonférence atteint 2 cm et la hauteur est proche de 23 à 25 m à 50 ans. » | 2 cm (cm/an de circonférence) ; 23 (m) ; 25 m (m) ; 50 ans (ans) |  | « sur bonne station » |
| CRM-02 | 1 | croissance | « il atteint 20 m à 50 ans, avec un accroissement annuel sur la circonférence de 1,5 à 2 cm. » | 20 m (m) ; 50 ans (ans) ; 1,5 (cm/an de circonférence) ; 2 cm (cm/an de circonférence) |  | « sur station plus pauvre » |
| CRM-03 | 1 | volume | « une récolte de 150 à 200 m3 de bois d'œuvre par hectare vers l'âge de 60/70 ans pour un diamètre à 1,30 m du sol de 55 à 60 cm. » | 150 (m³/ha) ; 200 m3 (m³/ha) ; 60 (ans) ; 70 ans (ans) ; 55 (cm) ; 60 cm (cm) |  | « m3 » transcrit pour l'exposant |
| CRM-04 | 1 | station | « acide (pH 4,5/6), non hydromorphe, profondeur minimale de 50 cm. » | 4,5 (pH) ; 6 (pH) ; 50 cm (cm) | AMB-15 | texture sableuse et limoneuse |
| CRM-05 | 1 | station | « situation de versant ou plateau, moins de 700 m d'altitude. » | 700 m (m d'altitude) |  |  |
| CRM-06 | 1 | station | « Chênaie mixte-charmaie peu acide sur sol sain ou à hydromorphie profonde : Unité N°8 » | N°8 (numéro d'unité stationnelle) | AMB-14 | unités stationnelles à privilégier (guide simplifié du choix des essences dans le Morvan) |
| CRM-07 | 1 | station | « Chênaie-hêtraie-charmaie acide sur sol sain : Unité N°10 » | N°10 (numéro d'unité stationnelle) | AMB-14 |  |
| CRM-08 | 2 | méthode | « Plants de 1 an, de 30 à 50 cm de hauteur avec un bon système racinaire. » | 1 an (ans) ; 30 (cm) ; 50 cm (cm) |  |  |
| CRM-09 | 2 | densité | « Densité : 625 à 1100 tiges par hectare avec une distance minimum de 4 m entre les lignes. » | 625 (tiges/ha) ; 1100 tiges (tiges/ha) ; 4 m (m) |  |  |
| CRM-10 | 2 | méthode | « Entretiens indispensables : 3 à 5 dégagements dans les 10 premières années. » | 3 (dégagements) ; 5 dégagements (dégagements) ; 10 premières années (ans) |  |  |
| CRM-11 | 2 | densité | « Élagage à 6 m sur 100 à 150 arbres désignés. » | 6 m (m) ; 100 (arbres/ha (« /ha » non écrit à cet endroit)) ; 150 arbres (arbres/ha (« /ha » non écrit à cet endroit)) |  |  |
| CRM-12 | 2 | structure | « 1 à 15 ans » | 1 (ans) ; 15 ans (ans) | AMB-16 | tableau « exemple de conduite d'un peuplement de 800 à 1000 tiges par hectare », ligne 1 : dégagements 1 ligne sur 2, tailles de formation vers 5/6 ans |
| CRM-13 | 2 | densité | « Désignation d'environ 100 arbres d'avenir par ha. » | 100 arbres (arbres/ha) |  | tableau « exemple de conduite d'un peuplement de 800 à 1000 tiges par hectare », ligne 13 à 15 ans, hauteur 11–13 m, diamètre 12–15 cm |
| CRM-14 | 2 | densité | « 1er éclaircie ou dépressage (densité après éclaircie 420 à 550 t/ha). » | 420 (tiges/ha) ; 550 t/ha (tiges/ha) | AMB-16 | tableau « exemple de conduite d'un peuplement de 800 à 1000 tiges par hectare », 13 à 15 ans |
| CRM-15 | 2 | densité | « 2e éclaircie (densité après éclaircie ≈ 230 à 300 t/ha). » | 230 (tiges/ha) ; 300 t/ha (tiges/ha) |  | tableau « exemple de conduite d'un peuplement de 800 à 1000 tiges par hectare », 17 à 20 ans, hauteur 14–15 m, diamètre 15–20 cm |
| CRM-16 | 2 | densité | « 3e éclaircie (densité après éclaircie ≈ 130 à 180 t/ha). » | 130 (tiges/ha) ; 180 t/ha (tiges/ha) |  | tableau « exemple de conduite d'un peuplement de 800 à 1000 tiges par hectare », 26 à 30 ans, hauteur 15–17 m, diamètre 25–30 cm |
| CRM-17 | 2 | densité | « 4e éclaircie (densité après éclaircie ≈ 80 à 115 t/ha). » | 80 (tiges/ha) ; 115 t/ha (tiges/ha) |  | tableau « exemple de conduite d'un peuplement de 800 à 1000 tiges par hectare », 36 à 40 ans, hauteur 17–19 m, diamètre 35–40 cm |
| CRM-18 | 2 | densité | « 5e éclaircie (densité après éclaircie ≈ - à 80 t/ha). » | 80 t/ha (tiges/ha) | AMB-16 | tableau « exemple de conduite d'un peuplement de 800 à 1000 tiges par hectare », 48 à 50 ans, hauteur 19–20 m, diamètre 45–50 cm |
| CRM-19 | 2 | diamètre | « 65 à 70 ans 22 – 26 50 – 60 » | 65 (ans) ; 70 ans (ans) ; 22 (m) ; 26 (m) ; 50 (cm) ; 60 (cm) |  | tableau « exemple de conduite d'un peuplement de 800 à 1000 tiges par hectare », dernière ligne : exploitation et reboisement ou régénération naturelle ; cellules de la ligne jointes |
| CRM-20 | 2 | méthode | « en enrichissement (trouées > 15 ares). » | 15 ares (ares) |  |  |
| CRM-21 | 2 | densité | « Densité : 400 plants par hectare. » | 400 plants (plants/ha) |  | enrichissement ; plants de 2 ans, 80 à 120 cm |
| CRM-22 | 2 | méthode | « Plantation soignée à 10/12 m des arbres restants. » | 10 (m) ; 12 m (m) |  |  |

## Ambiguïtés ouvertes (aucune n'est tranchée)

| Code | Objet | Constat |
|---|---|---|
| AMB-6 | Seuil de capitalisation | Traitement irrégulier : 12 m²/ha (p. 23) et 13 m²/ha (p. 37) pour la même phase de capitalisation. |
| AMB-7 | Bornes ouvertes ou fermées | « 5 < G < 10 », « de 10 à 18 », « de 12 à 15 » : l'appartenance des valeurs exactes aux bornes n'est pas écrite. |
| AMB-12 | Barème de prélèvement selon la surface terrière | Fiche chêne sessile du Morvan : 10 % si G < 10 m²/ha, 20 % entre 10 et 15, 30 % au-delà de 15, plafond de 30 % du volume ; objectif 12 à 15 m² ; lu sur un scan (non vérifiable par la machine) ; aucune correspondance écrite avec le traitement irrégulier de Bourgogne (12 ou 13 m²/ha, AMB-6) ; le volume de référence (futaie seule ou peuplement) n'est pas précisé. |
| AMB-13 | Seuil de température du chêne sessile | Fiche du Morvan : température moyenne annuelle supérieure à 8 °C ; aucune source climatique validée pour les Combes ; période de référence non écrite. |
| AMB-14 | Numéros d'unités stationnelles | Unités 7, 8 et 9 du guide simplifié du choix des essences dans le Morvan : correspondance avec les unités du catalogue Morvan 2015 non écrite ; les Combes ne sont pas dans la liste des communes du guide du Morvan (DC3-01 ouverte). |
| AMB-15 | Bornes de pH du chêne rouge | « pH 4,5/6 » : lu comme un intervalle de 4,5 à 6, la barre oblique n'est pas expliquée. |
| AMB-16 | Tableau de conduite du chêne rouge | Les lignes « 1 à 15 ans » et « 13 à 15 ans » se chevauchent ; « 1er éclaircie ou dépressage » ; la 5e éclaircie n'a pas de borne basse (« ≈ - à 80 t/ha ») ; « t/ha » lu comme tiges par hectare (non écrit en toutes lettres). |

## À l'attention de l'utilisateur

1. Le barème de prélèvement de la fiche chêne sessile (10, 20 ou 30 % selon la surface terrière, CSM-14 à CSM-17) est
   le premier barème explicite du corpus brochures ; il est **relevé, pas activé** (AMB-12).
2. Relire chaque transcription contre le scan (page de fichier indiquée).
3. Dire si ces fiches du Morvan peuvent servir de référence pour les Combes, ce qui dépend de DC3-01.
