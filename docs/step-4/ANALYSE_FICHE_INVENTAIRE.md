# Analyse de « Fiche d'inventaire.xlsx » — Domaine des Combes

Analyse seule : rien n'a été chargé en base, aucun code d'étape 4 n'a été écrit.

- **Fichier.** `Fiche dinventaire.xlsx`, SHA-256 `5a87782011e8b8204cfaa999fb6f7b0219d4452114e9f610fd59326a385260dd`.
- **Métadonnées.** Créé le 2015-06-05 (auteur « Quentin », un modèle réutilisé) ; dernière modification le 2025-06-08.
- **Contenu.** 9 feuilles, une par strate de peuplement.
- **Extraction.** Lecture cellule par cellule, formules et valeurs en cache comprises (`parse_fiche.py`). Chaque comptage exporté garde sa feuille et sa cellule d'origine (`out/comptages.csv`, `out/placettes.csv`).

## 1. Ce que contient le fichier

| Nature | Contenu | Quantité |
| --- | --- | --- |
| **Mesures terrain** (saisies, non calculées) | Comptages de tiges par placette × essence × classe de diamètre de 5 cm | 53 placettes, 753 cellules non vides, **2 702 tiges** |
| Métadonnées terrain | Date, n° de fiche, commune, « section (n° parcelle) », remarque | Par placette, incomplètes (§ 4) |
| Paramètres de placette | Rayon 17,84 m, pente (colonne sans libellé), « Perte de surface » | Seulement sur 4 feuilles (Futaie adulte de chêne n° 10 et 11, Aulnaie, Robinier) |
| Observations qualitatives | Régénération, état sanitaire, couvert, gibier, 2 surfaces terrières relascopiques notées dans les remarques | 16 remarques non vides |
| **Valeurs calculées dans le classeur** | Surfaces de placette par formule, colonnes « Totale », récapitulatifs par strate, extrapolations à la surface de la strate, taux de sondage | 14 blocs récapitulatifs + 2 blocs d'extrapolation |
| **Valeurs déclarées** (saisies, non mesurées) | Surfaces de strate utilisées pour extrapoler : 1,6204 ; 1,965 ; 2,486 ; 6,2298 ; 1,5181 ; 1,3453 ; 1,2293 ; 0,5467 ; 0,9444 ha | 9 |

Seules les cellules de comptage saisies sont des mesures. Les totaux, récapitulatifs et extrapolations sont des valeurs calculées. Ils servent uniquement au contrôle et ne seraient jamais chargés comme mesures.

Les placettes datent toutes de 2024 : du 30 mars au 22 septembre, sur 9 jours de terrain.

## 2. Protocole qui semble avoir été utilisé (déduit, non documenté)

| Élément | Constat | Certitude |
| --- | --- | --- |
| Type d'inventaire | Échantillonnage par placettes, stratifié par type de peuplement (une feuille par strate) | Forte (structure du classeur) |
| Placette | Circulaire, à surface fixe : rayon 17,84 m, soit environ 0,1 ha (π × 17,84² ≈ 1 000 m²) | Forte où le rayon est écrit ; supposée ailleurs (surface 0,1 saisie) |
| Mesure | Comptage (« pointage ») des tiges par essence et par classe de diamètre de 5 cm | Forte |
| Hauteur de mesure du diamètre | Non indiquée (1,30 m probable) | Inconnue |
| Bornes des classes | Classes notées 10, 15… 90, ou 5… 85 ; convention centre / borne non indiquée | Inconnue |
| Diamètre minimal | Mars à mai : 1re classe = 10 ; août et septembre (Aulnaie, Robinier, n° 10, 11) : 1re classe = 5. **Seuil changé en cours de campagne** | Constaté |
| Placettes incomplètes | Fraction de surface (« Perte de surface » 0,8 / 0,85 / 0,9, ou surface 0,05 et 0,025 saisie) | Constaté |
| Pente | Surface = π × (R × (1 + pente %/100))² × fraction. Le rayon est **augmenté du pourcentage de pente**, ce qui n'est pas une correction de pente usuelle : à 15 %, la surface augmente d'environ 32 %. Cellule de pente sans libellé | Formule constatée ; convention à confirmer |
| Hauteurs, qualité, volume | **Aucune** hauteur, aucune qualité par tige, aucun tarif de cubage | Constaté |
| Estimateur des récapitulatifs | Moyenne pondérée par la surface : Σ tiges / Σ surfaces de placettes, puis multiplication par la surface de strate. C'est l'estimateur « moyenne par placette » | Constaté |
| Plan d'échantillonnage | Position, coordonnées et grille des placettes **non fournies** | Inconnue |

Taux de sondage calculés : Futaie adulte de Douglas 0,52 / 1,62 ha = 32 % ; Futaie adulte de chêne 2,39 / 6,23 ha = 38 %.

## 3. Rattachement aux parcelles cadastrales, parcelles forestières et UG

Aucune fiche ne nomme de parcelle forestière ni d'UG. Le seul indice écrit est la « Section (n° parcelle) » cadastrale. J'ai croisé :

- la parcelle cadastrale écrite ;
- les parcelles forestières qui la contiennent (tableau p.5 du PSG) ;
- les parcelles forestières où le type de peuplement de la feuille existe (tableau p.8).

| Strate (feuille) | Type PSG correspondant (nom) | Placettes | Cadastre écrit | Parcelle forestière candidate |
| --- | --- | --- | --- | --- |
| Futaie douglas adulte | T7 Futaie adulte de Douglas | 1 + 4 | H 4 ; H 50 | **2** ; **8** |
| Jeune futaie douglas | T6 Jeune futaie de Douglas | 7 | H 11 | **3** |
| Taillis feuillus | T11 Taillis | 1 + 2 | H 4 ; rien | **1** ; 1, 8 ou 9 |
| Futaie adulte de chêne | T3 Futaie adulte de Chêne | 15 + 8 | H 4 ; « 51 » | **1 ou 2 (ambigu)** ; **7** |
| Aulnaie | T12 Taillis d'Aulne (nom différent) | 5 | « 50 », « 51 » | **8** |
| Haut-perchis de robinier | T8 Haut perchis de Robinier | 3 + 1 | H 51 ; « 18, 17 et 40 » | **8** ; **6** |
| Jeune futaie de chêne | T1 | 1 | rien | 7 (seul emplacement du type) |
| Jeune futaie de chêne chétif | T2 | 4 | « 51 » | **7** |
| Jeune futaie de frêne | T10 | 1 | rien | 6 (seul emplacement du type) |

Statut proposé :

- **Rattachement certain à une parcelle forestière : aucun.** Ce rattachement suppose toujours que le nom de la feuille correspond au type du PSG ; ce n'est écrit nulle part.
- **Candidat unique, déduit :** 34 placettes.
- **Ambigu :** 15 placettes de Futaie adulte de chêne sur H 4, partagée entre les parcelles forestières 1 et 2, qui contiennent toutes deux le type 3.
- **Sans parcelle écrite :** 4 placettes.
- **Rattachement à une UG :** même statut que la parcelle forestière, puisqu'une UG = parcelle forestière × type.
- **Rattachement cadastral :** certain seulement quand la section et le numéro sont écrits (« 0H 4 », « 0H 50 », « 0H 11 », « 0H 51 » ; « 0H » = section H, préfixe 0 ou 000). « 51 », « 50 », « 4 » sans section ne correspondent qu'à H 51, H 50, H 4 dans la propriété, mais la section reste absente de la source.
- **Placette n° 74** (Robinier) sur « 18, 17 et 40 » : elle touche **H 40**, que le PSG ne rattache à aucune parcelle forestière. C'est un indice en faveur du lien H 40 ↔ parcelle forestière 6, pas une preuve.
- **Sans fiche d'inventaire dans ce fichier :** T4 Gaulis de Douglas, T5 Haut perchis de Douglas, T9 Jeune futaie de Robinier, T13 Friche.

## 4. Incohérences et anomalies (signalées, rien corrigé)

**Saisie terrain**

1. Deux placettes de « Taillis feuillus » n'ont ni date, ni n° de fiche, ni section (14 et 59 tiges). La feuille porte la mention « A changer » ; l'une a pour remarque « Répartition Bo équilibré, détourage et lot de bois de chauffage ». Elles sont comptées dans la surface du récapitulatif.
2. Fiches n° 20 et n° 78 sans date. Jeune futaie de chêne n° 44 et frêne n° 78 sans parcelle.
3. Surfaces de placette saisies 0,12 / 0,11 / 0,105 ha (11 placettes) sans rayon, pente ni explication. N° 20 : 0,05 ha sans remarque.
4. Placette n° 65 : « proche chemin, résultats à déduire ». Les comptages sont pourtant utilisés tels quels.
5. Le libellé « Perte de surface : 0,8 » est employé comme surface **conservée** (multiplication par 0,8).
6. Les remarques renvoient aux tiges sèches, avec deux cas :
   - n° 4 (« 1 douglas sec (10) ») : la tige est comptée dans la colonne « Douglas sec » ;
   - n° 22 (« 2 sec de 40 et 45 ») : rien n'est compté dans « Douglas sec », et ces 2 tiges sont peut-être incluses dans « Doulgas ».
7. Essences :
   - libellés incohérents : « Doulgas », « Meurisier » / « Merisier », « Chataîgner » ;
   - « Merisier BE » / « Merisier BO » : sens inconnu ;
   - « BOULOT » (1 placette, n° 12), additionné à « Feuillus divers » dans le récapitulatif ;
   - « Feuillus divers » en double colonne (feuilles chêne et frêne) ;
   - « Douglas sec » est un état de la tige, pas une essence.
8. « Surface (respectivement) 50940 m3 » : c'est la surface cadastrale de H 4 en m², pas une surface de strate.
9. N° de fiche absents de la série 1–78 : 1–3, 26–32, 35, 36, 38, 40, 59, 62, 66–73, 75–77 (27 numéros). Ils correspondent peut-être aux autres fichiers annoncés.

**Formules du classeur**

10. Récapitulatif Futaie adulte de Douglas : les colonnes Châtaignier, Merisier, Hêtre, Frêne et Bouleau lisent la ligne de la classe suivante (décalage d'une ligne). Sans effet sur les valeurs actuelles, car ces cellules sont vides.
11. Récapitulatif Futaie adulte de chêne : les placettes n° 10 et n° 11 (classes 5 → 85) sont additionnées ligne à ligne avec les autres (classes 10 → 90). **Leurs tiges sont décalées d'une classe de 5 cm.**
12. Extrapolation de la Jeune futaie de Douglas : **soustractions codées en dur** dans la colonne Douglas (−5, −21, −25, −12, −15, −4 ; cellules O41–O49), sans explication.
13. Récapitulatif Taillis : certaines cellules sont des valeurs saisies à la main (Merisier BE / BO, Frêne) au lieu de formules.
14. Récapitulatif de la Futaie adulte de Douglas : section « 0H 50 et 4 » dans le premier bloc, « 0H 11 » dans le second (copie probable).

**Écarts avec le PSG**

15. Surfaces de strate utilisées pour extrapoler, comparées au PSG :

    | Strate | Classeur | PSG |
    | --- | --- | --- |
    | Futaie adulte de chêne | 6,2298 ha | T3 = 6,34 ha |
    | Jeune futaie de Douglas | 1,965 ha (= surface boisée de H 11) | T6 = 2,27 ha |
    | Jeune futaie de chêne | 0,5467 ha | T1 = 0,57 ha |
    | Robinier | 1,3453 ha | T8 = 1,26 ha (correspond plutôt à T9 Jeune futaie de Robinier = 1,34 ha) |

16. Densités du PSG recalculées à partir des comptages (simple contrôle, non chargé) :

    | Type | Valeur du PSG | Comptages | Résultat |
    | --- | --- | --- | --- |
    | T3 Chêne | ≈ 115 tiges/ha | 115 tiges/ha | concorde |
    | T3 accompagnement | ≈ 134 tiges/ha | 134 tiges/ha | concorde |
    | T7 Douglas | 280 tiges/ha | 281 tiges/ha | concorde |
    | T2 Chêne | 175 tiges/ha | 176 tiges/ha | concorde |
    | T1 Chêne | « 120 tiges » | 22 tiges × 0,5467 / 0,1 | **total sur la strate, pas une densité** |
    | **T12 Taillis d'Aulne** | « 444 tiges/ha » | 444 = **total extrapolé** sur 1,5181 ha ; densité recalculée 292 tiges/ha | **unité fausse dans le PSG** |
    | T8 Robinier | 978 tiges/ha | 1 146 tiges/ha | **non reproduit** |
    | T6 Douglas ≥ 20 cm | 113 tiges/ha | 162 tiges/ha | **non reproduit** (peut-être à cause des corrections codées en dur, n° 12) |

## 5. Ce qui est exploitable

- **Exploitable comme mesure brute :** les 2 702 comptages des 53 placettes, avec date, n° de fiche, parcelle cadastrale écrite, surface de placette (saisie ou paramètres), remarques et cellule source.
- **Calculable par le moteur :**
  - N/ha et G/ha par placette et par strate, à partir des centres de classe, sous réserve de la convention de classe ;
  - composition ;
  - Dg ;
  - classes de diamètre.
- **Non calculable :**
  - Hdom (aucune hauteur) ;
  - volume (aucun tarif choisi, aucune hauteur) ;
  - qualité ;
  - accroissement ;
  - toute précision statistique liée à la position des placettes.
- **Utilisable comme référence de contrôle, non comme mesure :** récapitulatifs et extrapolations du classeur, densités du PSG.

## 6. Informations manquantes, à fournir ou à confirmer

1. Les autres fichiers d'inventaire (fiches n° manquantes, types T4, T5, T9, T13).
2. Le protocole écrit :
   - hauteur de mesure du diamètre ;
   - bornes des classes et diamètre minimal ;
   - signification de la colonne de pente et de « Perte de surface » ;
   - correction de pente voulue ;
   - origine des surfaces 0,12 / 0,11 / 0,105.
3. La position des placettes : coordonnées GPS, plan ou carte.
4. Le sens de « Merisier BE / BO » et de « BOULOT » ; « Douglas sec » compté ou non dans « Doulgas ».
5. Le statut des deux placettes Taillis sans date ni numéro (réelles ou modèle) et de la placette n° 65 (« résultats à déduire »).
6. L'origine des soustractions codées en dur de la Jeune futaie de Douglas.
7. Une confirmation de la correspondance feuille → type du PSG, en particulier Aulnaie → T12 et Robinier → T8 ou T9.
8. Pour Hdom et volume : des hauteurs mesurées, ou à défaut le tarif de cubage retenu, avec sa source.
