# Préparation 5D-D3 — Inventaire contrôlé des énoncés chiffrés de 3 brochures douglas (10/12/2026)

Statut : **UNREVIEWED — relevé de l'assistant (lecture IA, non relue), `human_validation: false`, `activation: NONE`.**
Aucun seuil n'est activé, aucune règle n'est créée, aucune question ouverte n'est tranchée. Le douglas n'est pas, à ce
stade, une essence retenue pour les Combes : ce relevé ne dit rien de son adéquation à la propriété.

## Périmètre

- `fr-cnpf-brochure-douglas-quand-recolter-2010` (CRPF de Bourgogne, avril 2010) : 9 énoncés.
- `fr-cnpf-brochure-douglas-sur-calcaire-2014` (CRPF de Bourgogne, novembre 2014) : 11 énoncés.
- `fr-cnpf-brochure-douglas-itineraires` (CNPF, document **national**, forêt privée) : 16 énoncés ; portée déclarée dans
  son inventaire comme non propre à la Bourgogne.

Volontairement non relevés : prix et prix unitaires (tarifs), volumes de récolte régionaux, classes de résistance des
sciages (hors gestion sylvicole). Les fiches douglas 2023 (1 à 5), l'élagage, la futaie irrégulière 2013 et la
régénération Morvan ne sont pas inventoriées (les trois dernières sont des scans).

Contrôle : `tooling/corpus/inventory_brochures.py` (B01 à B07), thèmes `station` et `climat` ajoutés à la liste
fermée des thèmes le 10/12 pour ces brochures. Inventaires : `sources/corpus/inventory/fr-cnpf-brochure-douglas-*.statements.json`.

### `fr-cnpf-brochure-douglas-quand-recolter-2010` (9 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| DQR-01 | 1 | méthode | « Au-delà de 60 - 70 ans, exportations et restitutions s'équilibrent » | 60 (ans) ; 70 ans (ans) |  | fertilité des sols (exportations minérales) |
| DQR-02 | 1 | climat | « pluviosité < 750 mm - 800 mm suivant capacité de rétention du sol » | 750 mm (mm) ; 800 mm (mm) | AMB-9 | contexte de la ligne non relevé (mise en page en encadré) |
| DQR-03 | 1 | diamètre | « Avec une coupe rase à un diamètre moyen de 40 - 50 cm » | 40 (cm) ; 50 cm (cm) |  |  |
| DQR-04 | 1 | diamètre | « La récolte de peuplements de moins de 40 cm de diamètre n'est pas justifiée » | 40 cm (cm) |  | « sauf situation tout à fait exceptionnelle » |
| DQR-05 | 1 | diamètre | « une récolte de bois moyens (diamètre de 40 à 50 cm) » | 40 (cm) ; 50 cm (cm) | AMB-10 |  |
| DQR-06 | 1 | diamètre | « viser des diamètres de 55 ou 60 cm » | 55 (cm) ; 60 cm (cm) |  | peuplements de bonne qualité |
| DQR-07 | 2 | croissance | « La croissance en diamètre est relativement constante jusqu'à plus de 80 ans. » | 80 ans (ans) |  |  |
| DQR-08 | 2 | croissance | « Il faut de 35 à 40 ans à un douglas pour atteindre 1 m3 » | 35 (ans) ; 40 ans (ans) ; 1 m3 (m³) |  |  |
| DQR-09 | 2 | diamètre | « très gros bois (diamètre 65 cm et plus) » | 65 cm (cm) | AMB-10 |  |

### `fr-cnpf-brochure-douglas-sur-calcaire-2014` (11 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| DSC-01 | 1 | croissance | « la production du douglas peut atteindre 16 m3/ha/an » | 16 m3/ha/an (m³/ha/an) |  | sur plateau calcaire |
| DSC-02 | 2 | climat | « Il est recommandé 850 mm et plus bien répartis » | 850 mm (mm/an) | AMB-9 |  |
| DSC-03 | 2 | climat | « au minimum,250 mm en période de végétation (juin à août) » | 250 mm (mm) | AMB-9 |  |
| DSC-04 | 2 | station | « Acides (pH 4,5-6,5) » | 4,5 (pH) ; 6,5 (pH) |  |  |
| DSC-05 | 2 | station | « Cette profondeur doit être au moins de 40 cm sans dalle compacte et sans hydromorphie. » | 40 cm (cm) |  |  |
| DSC-06 | 2 | station | « Les 30 premiers centimètres de sol doivent être sans calcaire actif » | 30 (cm) |  |  |
| DSC-07 | 3 | station | « Sols carbonatés, sols superficiels (< 30 cm) et secs » | 30 cm (cm) |  |  |
| DSC-08 | 3 | station | « Absence de carbonatation sur au moins 30 cm » | 30 cm (cm) |  |  |
| DSC-09 | 3 | station | « Profondeur prospectable par les racines d'au moins 40 cm » | 40 cm (cm) |  |  |
| DSC-10 | 4 | densité | « plantation en plein à forte densité (> 1 000 tiges /ha) » | 1 000 tiges (tiges/ha) |  | comporte des risques sous les seuils de précipitations (tel qu'écrit) |
| DSC-11 | 4 | diamètre | « on le récoltera vers 45 cm de diamètre » | 45 cm (cm) |  | sols les moins fertiles, stations non favorables au douglas |

### `fr-cnpf-brochure-douglas-itineraires` (16 énoncés)

| Clé | Page | Thème | Extrait tel qu'écrit | Valeurs (unité) | Ambiguïtés | Note |
|---|---:|---|---|---|---|---|
| DIT-01 | 4 | densité | « Plantation à 600 - 800 plants/ha » | 600 (plants/ha) ; 800 plants/ha (plants/ha) |  | itinéraire 1 (faibles densités) |
| DIT-02 | 4 | densité | « Plantation à 1 000 - 1 200 plants/ha avec dépressage ou éclaircie précoce » | 1 000 (plants/ha) ; 1 200 plants/ha (plants/ha) |  | itinéraire 2 (dynamique) |
| DIT-03 | 4 | densité | « Plantation à 1 200 - 1 500 plants/ha avec éclaircies d'intensité moyenne » | 1 200 (plants/ha) ; 1 500 plants/ha (plants/ha) |  | itinéraire 3 (éclaircies modérées) |
| DIT-04 | 4 | densité | « Plantation à 1 500 - 1 600 plants/ha avec 1 ou 2 éclaircies à partir de 20 m de hauteur » | 1 500 (plants/ha) ; 1 600 plants/ha (plants/ha) ; 20 m (m de hauteur) |  | itinéraire 4 |
| DIT-05 | 6 | diamètre | « gros bois de qualité (à partir de 50 cm de diamètre) » | 50 cm (cm) | AMB-10 |  |
| DIT-06 | 8 | densité | « Les plantations installées à densité inférieure à 1 200 tiges/ha ne sont actuellement pas éligibles aux aides publiques » | 1 200 tiges/ha (tiges/ha) |  | règle d'aide citée par la brochure, non vérifiée, date non écrite à cet endroit |
| DIT-07 | 8 | prélèvement | « de 15-20 % du volume tous les 5-7 ans » | 15 (% du volume) ; 20 % (% du volume) ; 5 (ans) ; 7 ans (ans) |  | cycle long (70 ans et plus) |
| DIT-08 | 10 | densité | « vers 6-8 m de haut et conservant 600 tiges/ha » | 6 (m de hauteur) ; 8 m (m de hauteur) ; 600 tiges/ha (tiges/ha) |  | dépressage sélectif, itinéraire 2 |
| DIT-09 | 10 | prélèvement | « (>30 % du volume, conservant 600 tiges/ha) » | 30 % (% du volume) ; 600 tiges/ha (tiges/ha) |  | première éclaircie forte vers 12 m de haut si pas de dépressage |
| DIT-10 | 10 | rotation | « éclaircies suivantes (3 à 4) en bois d'œuvre, tous les 5 à 10 ans » | 3 (éclaircies) ; 4 (éclaircies) ; 5 (ans) ; 10 ans (ans) |  |  |
| DIT-11 | 13 | prélèvement | « Première éclaircie modérée (25 à 30 % du volume) » | 25 (% du volume) ; 30 % (% du volume) |  | itinéraire 3, à 16 m de hauteur |
| DIT-12 | 13 | rotation | « Plusieurs éclaircies possibles (3 à 6) tous les 5 à 8 ans » | 3 (éclaircies) ; 6 (éclaircies) ; 5 (ans) ; 8 ans (ans) |  |  |
| DIT-13 | 15 | diamètre | « production d'arbres de diamètre moyen (40-45 cm) » | 40 (cm) ; 45 cm (cm) |  | itinéraire 4, cycle de l'ordre de 45 ans |
| DIT-14 | 19 | surface terrière | « inférieure à 40 m2 » | 40 m2 (m²/ha (unité de surface non écrite à cet endroit)) | AMB-11 | ligne précédente : peuplements de plus de 50 ans (régénération naturelle) |
| DIT-15 | 23 | surface terrière | « 30 à 35  m²/ha) » | 30 (m²/ha) ; 35  m²/ha (m²/ha) | AMB-11 | futaie irrégulière : capital sur pied idéal, coupes tous les 4 à 8 ans |
| DIT-16 | 23 | surface terrière | « maintenir le capital sur pied inférieur à 35 m2/ha » | 35 m2/ha (m²/ha) | AMB-11 |  |

## Ambiguïtés ouvertes (aucune n'est tranchée)

| Code | Objet | Constat |
|---|---|---|
| AMB-9 | Seuils de pluviométrie du douglas | Douglas sur calcaire 2014 : 850 mm/an et plus dont 250 mm de juin à août ; Quand récolter 2010 : 750–800 mm selon la rétention du sol ; contextes différents (sol calcaire, sensibilité à la sécheresse), aucune correspondance écrite, pas de source climatique pour les Combes. |
| AMB-10 | Catégories de diamètre du douglas | Bois moyens 40–50 cm, très gros bois 65 cm et plus (Quand récolter 2010) ; classes différentes de celles des brochures chêne (BM 30–45 ou 27,5–47,5) : les catégories dépendent de l'essence et ne sont pas définies ailleurs dans la brochure. |
| AMB-11 | Unité de surface terrière du douglas | Itinéraires douglas : « inférieure à 40 m2 » (p. 19, sans « /ha ») et capital de 30 à 35 m²/ha en futaie irrégulière (p. 23) ; valeurs nationales, sans correspondance écrite avec les classes des brochures chêne de Bourgogne. |

## Suite proposée (décisions de l'utilisateur)

1. Relire les énoncés et les ambiguïtés AMB-9 à AMB-11.
2. Dire si le douglas est une essence à étudier pour les Combes ; sinon ce relevé reste documentaire.
3. Les seuils de pluviométrie (AMB-9) n'ont de sens qu'avec une source climatique validée pour la propriété, absente à ce jour.
