# 5D-N24 — Synthèse des divergences ouvertes entre sources (relevés de la nuit du 11/12/2026)

## Objet

Tableau de lecture, pour l'utilisateur, des valeurs qui diffèrent d'une source à l'autre dans les relevés
`sources/corpus/inventory/*.statements.json`. **Rien n'est tranché ici** : aucune valeur n'est retenue, activée ou
appliquée aux Combes ; chaque ligne renvoie à la clé de l'énoncé tel qu'écrit (UNREVIEWED). Le choix d'une référence
reste une décision humaine. Ce document n'ajoute aucun relevé.

## 1. Seuil des très gros bois (TGB) et catégories de grosseur

| Source (fichier d'inventaire, clé) | Seuil des TGB écrit |
|---|---|
| IFC, description des peuplements (`fr-web-ifc-description-orientations`, G06-08) ; clé des types IFC (`fr-web-ifc-cle-types-peuplement`, TYP5-C-1) | au-delà de 57,5 cm |
| eforOwn, futaie irrégulière (`fr-web-eforown-futaie-irreguliere`, FI-03 / FI-04) | 67,5 cm et plus (feuillus) ; plus de 62,5 cm (résineux) |
| Typologie feuillus irréguliers de Franche-Comté 2003 (TYP-34) | 67,5 cm |
| IBP v3.2 (`fr-web-ibp-fr-v3-2`, IBP-E-02) | plus de 67,5 cm (cas 1), 57,5 cm (cas 3 et 4), 37,5 cm (cas 2) |
| Guide ARCHI (`fr-web-cnpf-archi-guide-vitalite`, ARC-03) | plus de 67,5 cm (57,5 cm en région méditerranéenne) |
| Forêt-entreprise n°189 (FE-02) ; plaquette douglas irrégulier 2013 (DFI-10) ; chêne irrégulier travaux 2017 (TRAV-11) | 70 cm et plus (centres de classe) |
| Douglas, quand récolter 2010 (DQR-09) | 65 cm et plus |

Les autres catégories suivent la même divergence de convention : bornes de classes (17,5 / 27,5 / 47,5 cm) dans les
sources IFC et eforOwn, centres de classes de 5 cm (20-25 / 30-45 / 50 et plus) en Bourgogne 2006 (FIB-02) et dans
Forêt-entreprise n°189 (FE-02). Le diamètre de précomptage des perches vaut 7,5 cm (IFC) ou 12,5 cm dans le bilan des
marteloscopes du Centre (MAR-03, MAR-07).

Ajout 5D-N35 : la méthode du label Bas-Carbone « reconstitution de peuplements forestiers dégradés » (CNPF, v3 2025 ;
`fr-web-cnpf-lbc-methode-reconstitution-2025`, REC-02 / REC-03) écrit la même convention de bornes : gaulis 2,5 à 7,5 cm,
perchis 7,5 à 17,5 cm, petits bois 17,5 à 27,5 cm, bois moyens à partir de 27,5 cm.

## 2. Seuil d'obligation du plan simple de gestion

| Source | Énoncé |
|---|---|
| Fiche CNPF IFC « documents de gestion durable » (`fr-web-ifc-documents-gestion-durable`, DGD-01, DGD-02) | 20 ha ou plus (d'un seul tenant, ou en cumul des parcelles de plus de 4 ha) |
| Même fiche, tableau page 1 (DGD-03) | « Entre 10 et 25 ha » pour les autres documents (borne de 25 ha probablement héritée de l'ancien seuil) |
| Guide de l'équilibre forêt-gibier, FDC 22, 2016 (`fr-web-fdc22-equilibre-foret-gibier-2016`, EFG-01) | obligatoire au-delà de 25 ha, volontaire entre 10 et 25 ha |
| Ajout 5D-N40 : loi n° 2023-580 du 10 juillet 2023, article 30 (`fr-web-jorf-loi-2023-580-incendie`, LOI-01, LOI-02) | à l'article L. 312-1 du code forestier, « 25 » remplacé par « 20 » ; seuil régional possible « compris entre 10 et 20 hectares » ; décret 2023-1281 sur la mise en œuvre (5D-N40). Explique probablement l'écart (le guide de 2016 est antérieur), sans conclusion juridique : texte consolidé et seuil régional BFC non vérifiés |
| Ajout 5D-N43 : « Dire de l'État » forêt-bois BFC, novembre 2025 (`fr-web-draaf-bfc-dire-etat-foret-bois-2025`, DET-01) | « propriétés privées de plus de 20 ha pour lesquelles la rédaction d'un document de gestion durable est obligatoire » (document d'orientation, pas un texte réglementaire) |

Question ouverte de portée réglementaire : aucune conclusion juridique n'est tirée ici.

## 3. Capital conseillé du douglas en futaie irrégulière ou à couvert continu (surface terrière)

| Source | Fourchette écrite |
|---|---|
| Fiches Douglas BFC 2023 (DR-01, DC-04) | 25 à 35 m²/ha |
| Vers la futaie irrégulière de douglas, Bourgogne 2013 (DFI-05) | 30 à 35 m²/ha avant coupe |
| Régénération naturelle du douglas en Morvan, vers 2008 (DMV-06) | 35 à 40 m²/ha |
| Forêt-entreprise n°189, repères du nord-est (FE-03 à FE-05) | 25 à 40 m²/ha après coupe selon le type ; 35 à 45 m²/ha au maximum |
| Bilan irrégulier Bretagne 2022 (BZH-01) | 20 à 35 m²/ha (résineux à couvert dense) |

## 4. Capital des chênaies irrégulières et taillis d'accompagnement

| Source | Futaie | Taillis ou sous-étage |
|---|---|---|
| Futaie irrégulière en Bourgogne 2006 (FIB-03, FIB-08) | 12 à 15 m²/ha (feuillus) | 2 à 4 m²/ha |
| Chênaies bourguignonnes, Forêt-entreprise n°195 (FE2-01) | 15 m²/ha en moyenne (17 avant, 13 après coupe) | non écrit |
| Feuillus irréguliers de Franche-Comté 2017 (SFI-09, SFI-10, SFI-05) | chêne sessile 12 à 15, pédonculé 10 à 13 m²/ha | 2 à 3 m²/ha (chênes) ; « limité à 5 m²/ha environ » |
| Repères du nord-est, Forêt-entreprise n°189 (FE-07 à FE-11, FE-01) | chêne 11 à 23 m²/ha selon le type et le renouvellement recherché | autour de 2, à abaisser au-delà de 3 m²/ha |
| eforOwn, mélange futaie-taillis (MFT-07) | non écrit | 2 ou 3 m²/ha |
| Marteloscopes du Centre 2014 (MAR-02, MAR-06) | surface terrière totale (taillis compris) limitante au-delà d'environ 20 m²/ha | (compris dans le total) |
| Base AFI 2020, réseau de dispositifs (AFI-02 ; ajout 5D-N25) | chêne « satisfaisant » 14 à 19 m²/ha de précomptables ; hêtre 16 à 20 | perches 1 à 2, taillis 2 à 3 m²/ha |

Accroissements en surface terrière écrits : 0,25 à 0,5 m²/ha/an (FE2-03), 0,4 à 0,5 (MAR-06), 0,6 à 1,2 selon le type
(FE-07, FE-08).

## 5. Pluviométrie exigée par le douglas

| Source | Énoncé |
|---|---|
| Plantation de résineux 2011 (RP-05) | 700 à 1 000 mm par an, dont 250 mm en juin, juillet et août |
| Guide des habitats du Centre 2023 (HAB-01) | plus de 700 mm |
| Douglas, quand récolter 2010 (DQR-02) | « pluviosité < 750 mm - 800 mm suivant capacité de rétention du sol » (contexte de l'encadré non relevé, sens non interprété) |
| Régénération naturelle du douglas en Morvan (DMV-09) | au moins 800 mm par an |
| Douglas sur calcaire 2014 (DSC-02, DSC-03) | 850 mm et plus ; au minimum 250 mm de juin à août |
| Fiche Douglas BFC n°3, 2023 (DC-01, DC-06, DC-07) | grille de vigilance (altitude, réserve utile, BioClimSol, été) plutôt qu'un seuil de pluie annuelle |
| Douglas en Bretagne 2019 (DBZ-02, DBZ-03 ; ajout 5D-N25) | 800 à 1 200 mm par an, 700 au minimum si conditions favorables ; au moins 200 mm en été |
| Fiche ministérielle MFR douglas 2025 (FCU-PME-01 ; ajout 5D-N26) | au moins 700 mm par an, 200 mm en été, optimum à plus de 400 mm |

## 6. Pluviosité et concurrence chênes / hêtre (ajout 5D-N26)

| Source | Énoncé |
|---|---|
| Fiche MFR chêne sessile 2022 (FCU-QPE-02) | plus de 600 mm par an ; concurrencé par le hêtre au-delà de 700-750 mm |
| Fiche MFR chêne pédonculé 2023 (FCU-QRO-02) | plus de 600 mm « pendant la saison de végétation » ; hêtraie de plaine au-delà de 700 à 750 mm |
| Fiche MFR hêtre 2023 (FCU-FSY-01) | plus de 750-800 mm par an ; 250-300 mm pendant la saison de végétation |
| Fiche MFR chêne pubescent 2022 (FCU-QPU-02) | 500 à 1 200 mm par an |

Ces fiches nationales ne sont pas comparées ici aux catalogues de stations de Bourgogne ; la différence « annuelle /
saison de végétation » entre les deux fiches de chênes est écrite telle quelle.

## 7. Âge de la coupe rase du taillis simple (ajout 5D-N34)

| Source (fichier d'inventaire, clé) | Énoncé écrit |
|---|---|
| Fiches de gestion IFC 2023 (`fr-web-ifc-description-orientations`, G06-06) | taillis simple « coupé à ras tous les 20 à 50 ans » selon l'essence |
| eforOwn, le taillis (`fr-web-eforown-taillis`, TAI-09) | coupes rases tous les 15 à 50 ans selon la croissance |
| Méthode label Bas-Carbone balivage (`fr-web-cnpf-lbc-methode-balivage-2020`, BAL-05) | révolutions de référence : charme 40 ans, châtaignier 25 ans, chênes sessile et pédonculé 50 ans, chêne pubescent 40 ans, hêtre 40 ans, robinier 25 ans (plus ou moins 10 ans si justifié) |
| Fiche IFC châtaignier 2023 (`fr-web-ifc-essence-chataignier`, CHI-06) | taillis de châtaignier coupé à ras tous les 25 à 30 ans |
| Fiche châtaignier BFC, Morvan (`fr-web-bfc-chataignier-morvan`, CHA-07, lecture visuelle) | « difficile de valoriser un taillis de plus de 25 ans » |
| Fiche IFC robinier 2023 (`fr-web-ifc-essence-robinier`, ROB-04) | récolte périodique tous les 20 à 30 ans |
| Fiches de gestion IFC 2023 (G06-09) | taillis sous futaie : coupe du taillis tous les 25-30 ans |

Les fourchettes générales (15 ou 20 à 50 ans) englobent les valeurs par essence ; pour le châtaignier, 25 ans est
une révolution de référence (label), une limite de valorisation (Morvan) ou la borne basse d'une fourchette (IFC).
Ces énoncés ne sont pas comparés ici aux rotations du SRGS de BFC ; rien n'est retenu.

## Suite

Chaque divergence reste une question ouverte. Le choix d'une référence (par source, par région ou par contexte de
station) relève de l'utilisateur ou d'un forestier habilité ; aucune valeur n'est utilisée par l'application d'ici là.

## 8. Définition du peuplement dépérissant (méthode DEPERIS) — ajout 5D-N44

| Source | Énoncé |
|---|---|
| Présentation DSF, juillet 2018 (`fr-web-dsf-deperis-methode-simplifiee-2018`, DEPMS-01) | dépérissant s'il a plus de 20 % d'arbres « très dépérissants » |
| Fiche DSF hêtre hiver, non datée (`fr-web-dsf-deperis-fiche-hetre-hiver`, DEPHE-01) | plus de 20 % d'arbres « dépérissants » |
| Mémento DSF, janvier 2025 (lot `fr-web-other-dsf-deperis-notation-houppiers`, une page, non relevé) | « dégradé » si plus de 20 % d'arbres D, E, F ; « très dégradé » si plus de 20 % d'arbres E, F |
| Note de service 2018-433 (DEPNS-01) et présentation 2018 (DEPMS-02) | 20 arbres par placette (10 à 30) ; « entre 20 et 50 » arbres répartis en placettes |

Le seuil de 20 % est commun ; la catégorie d'arbres comptés diffère selon le document. Rien n'est tranché.
