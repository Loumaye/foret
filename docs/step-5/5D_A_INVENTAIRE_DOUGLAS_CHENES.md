# Étape 5D-A2 — Inventaire des références CNPF : Douglas et chênes blancs

Date : 2026-10-05. Document généré par `tooling/corpus/inventory_5da.py render` depuis `sources/corpus/inventory/fr-cnpf-5da.inventory.json` — ne pas modifier à la main.

**Inventaire documentaire. Aucune règle, aucune recommandation, aucun seuil n'est transcrit en base ; rien n'est ACTIVE ni validé.**

- Clés d'inventaire provisoires (DOC.ITINÉRAIRE.PAGE.LIGNE.COLONNE…), jamais des identifiants métier ; D = page Description, R = page Recommandations, A / B = pages 1 et 2 des fiches I12.
- Extraits exacts de la couche texte du PDF (≤ 300 caractères) ; « […] » sépare des morceaux consécutifs coupés par la mise en page, sans mot omis sauf mention contraire. Vérification : pdftotext -bbox, mots dont le centre est dans bbox (points PDF, origine en haut à gauche).
- repeat_of : même énoncé ou variante rédactionnelle d'un énoncé déjà relevé ; chaque relevé garde son propre extrait. L'égalité exacte est calculée par le contrôle.
- Les extraits reproduisent l'essentiel du texte des fiches : ce fichier reste privé (dépôt et ZIP non publics), comme les PDF (data/, hors ZIP).

## 1. Documents

| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |
| --- | --- | --- | --- | --- | --- | --- |
| DG | `fr-cnpf-douglas-2020` | `cnpf-douglas-2020` | 6 | Lot Douglas | Pseudotsuga menziesii | 141 |
| CB | `fr-cnpf-chenes-blancs-2020` | `cnpf-chenes-blancs-2020` | 30 | Lot Chênes blancs | Quercus petraea, Quercus robur, Quercus pubescens | 491 |

Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : manifestes `sources/corpus/lots/fr-cnpf-douglas-2020.json` et `fr-cnpf-chenes-blancs-2020.json`.

## 2. Itinéraires tels qu’écrits

| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| DG | I1 | 1-2 | Pseudotsuga menziesii | en futaie régulière | France entière | Installation → Éducation → Amélioration → Récolte | 63 | 62 |
| DG | I2 | 3-4 | Pseudotsuga menziesii | Futaie régulière vers futaie irrégulière | France entière | Futaie régulière → Conversion → Futaie irrégulière | 49 | 28 |
| DG | I12 | 5-6 | Pseudotsuga menziesii | Boisement et reboisement | France entière | Préparation → Installation → Premiers entretiens | 29 | 17 |
| CB | I1 | 1-2 | Quercus petraea, robur et pubescens | en futaie régulière | France entière | Installation → Éducation → Amélioration → Récolte | 55 | 39 |
| CB | I2 | 3-4 | Quercus petraea, robur et pubescens | Futaie régulière vers futaie irrégulière | France entière | Futaie régulière → Irrégularisation → Futaie irrégulière | 29 | 18 |
| CB | I3 | 5-6 | Quercus petraea, robur et pubescens | en futaie irrégulière | France entière | Renouvellement → Éducation → Amélioration → Récolte | 38 | 28 |
| CB | I5 | 7-8 | Quercus petraea, robur, pubescens | en taillis simple | France hors zone méditerranéenne | Renouvellement → Croissance → Récolte | 20 | 7 |
| CB | I5M | 9-10 | Quercus pubescens | en taillis simple | Zone Méditéranéenne | Renouvellement → Croissance → Récolte | 32 | 19 |
| CB | I6 | 11-12 | Quercus petraea, robur, pubescens | du taillis simple à la futaie régulière | France hors zone méditerranéenne | Taillis simple → Conversion → Futaie régulière | 34 | 13 |
| CB | I6M | 13-14 | Quercus pubescens | du taillis simple à la futaie régulière | Zone méditéranéenne | Taillis simple → Conversion → Futaie régulière | 34 | 18 |
| CB | I7 | 15-16 | Quercus petraea, robur, pubescens | du taillis simple à la futaie irrégulière | France entière | Taillis simple → Conversion → Futaie irrégulière | 26 | 12 |
| CB | I8 | 17-18 | Quercus petraea, robur et pubescens | En mélange futaie-taillis | France hors zone méditerranéenne | Mélange futaie-taillis → Coupe de mélange futaie-taillis → Mélange futaie-taillis | 26 | 13 |
| CB | I8M | 19-20 | Quercus pubescens | en mélange futaie-taillis | Zone méditerranéenne | Mélange futaie-taillis → Coupe de mélange futaie-taillis → Mélange futaie-taillis | 44 | 26 |
| CB | I9 | 21-22 | Quercus petraea, robur et pubescens | Mélange futaie-taillis vers futaie régulière | France entière | Mélange futaie-taillis → Conversion → Futaie régulière | 36 | 15 |
| CB | I10 | 23-24 | Quercus petraea, robur et pubescens | du mélange futaie-taillis à la futaie irrégulière | France entière | Mélange futaie-taillis → Conversion → Futaie irrégulière | 36 | 16 |
| CB | I12 | 25-26 | Quercus petraea, robur et pubescent | Renouvellement | France entière | Préparation → Installation → Premiers entretiens | 30 | 7 |
| CB | I13 | 27-28 | Quercus petraea, robur, et pubescens | du taillis simple vers le mélange futaie-taillis | France hors zone méditérranéenne | Taillis simple → Coupe de conversion → Mélange futaie-taillis | 21 | 9 |
| CB | I13M | 29-30 | Quercus pubescens | du taillis simple vers le mélange futaie-taillis | Zone méditerranéenne | Taillis simple → Conversion → Mélange futaie-taillis | 30 | 19 |

- CB.I3 : « pédondulé » tel qu’écrit (p. 5-6).
- CB.I8 : Première et troisième colonnes de même intitulé : position portée par « colpos ».
- CB.I8M : Contexte A : 12 à 18 m (12 à 16 m dans I5M, I6M, I13M) — DA-20.
- CB.I12 : Pas de pied de page « Avril 2020 » sur ces deux pages.
- CB.I13 : Taxons écrits « robur, et pubescens » p. 27 et « robur et pubescens » p. 28.
- CB.I5M : contextes A = « stations riches ; hauteur dominante de 12 à 16 m à 50 ans. »; B = « stations moyennes et pauvres ; hauteur dominante de 5 à 12 m à 50 ans. »
- CB.I6M : contextes A = « stations riches ; hauteur dominante de 12 à 16 m à 50 ans. »; B = « stations moyennes et pauvres ; hauteur dominante de 5 à 12 m à 50 ans. »
- CB.I8M : contextes A = « stations riches ; hauteur dominante de 12 à 18 m à 50 ans. »; B = « stations moyennes et pauvres ; hauteur dominante de 5 à 12 m à 50 ans. »
- CB.I13M : contextes A = « stations riches ; hauteur dominante de 12 à 16 m à 50 ans. »; B = « stations moyennes et pauvres ; hauteur dominante de 5 à 12 m à 50 ans. »
- CB.I12 : situations de départ Terrain nu, Avec accrus, Régénération naturelle, Reboisement

## 3. Classes de relevé

| Classe | Définition | DG | CB |
| --- | --- | --- | --- |
| `objectif` | But d'une phase ou de l'itinéraire, tel qu'écrit (« L'objectif est… », « Obtenir… »). | 12 | 40 |
| `repere_de_phase` | Valeur ou état qui caractérise une phase (hauteur, densité, âge, diamètre atteints) ; statut descriptif ou cible non tranché (DA-02). | 28 | 46 |
| `valeur_de_reference` | Valeur chiffrée de gestion (prélèvement, rotation, densité, diamètre recommandé…) écrite par la source. | 13 | 98 |
| `recommandation` | Conseil de gestion non chiffré ou formulé comme préférence (« Maintenir… », « Préserver… », « Privilégier… »). | 26 | 72 |
| `etape_itineraire` | Opération ou séquence d'opérations de l'itinéraire (« Réaliser… », « Effectuer… »). | 22 | 67 |
| `methode` | Manière de diagnostiquer, de choisir ou de conduire une opération ; critère de diagnostic. | 19 | 52 |
| `exigence_stationnelle` | Condition de station écrite comme exigence de l'essence ou de l'itinéraire. | 2 | 0 |
| `attention_risque` | Mise en garde : risque, effet indésirable, situation à éviter. | 5 | 13 |
| `consigne_execution` | Consigne pratique d'exécution (cloisonnements, désignation, saison, mise en terre…). | 3 | 29 |
| `definition` | Définition ou critère de distinction donné par la source (catégories, structures, contextes). | 2 | 27 |
| `contexte` | Phrase explicative ou de contexte, sans consigne. | 2 | 22 |
| `option` | Possibilité offerte par la source (« Possibilité de… », « ou se reporter à… »), sans préférence. | 7 | 24 |
| `rappel_reglementaire` | Mention par la source technique d'une obligation extérieure (texte réglementaire) : jamais transcrite depuis cette source ; à sourcer dans le texte réglementaire (DA-16). | 0 | 1 |

Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » reste une référence technique, jamais une obligation ni un seuil de conformité.

## 4. Dimensions d’entrée dont dépendent les références

Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.

| Dimension | Origine | Relevés DG | Relevés CB | Disponibilité dans le modèle actuel | Étape qui la fournira |
| --- | --- | --- | --- | --- | --- |
| `essence` (essence / groupe) | utilisateur | 9 | 67 | Référentiel provisoire ref.species (nomenclature DEV_PROVISIONAL) ; TAXREF et groupes sourcés à venir (5D-A3). | 5D-A3 |
| `stade_structure` (stade / structure) | utilisateur | 17 | 113 | Absent (aucun modèle de peuplement). | 5D-D |
| `densite` (densité) | utilisateur | 30 | 72 | N/ha calculable sur l’inventaire des Combes (4C). | 4C / 5D-D |
| `diametre_dg` (diamètre / Dg) | utilisateur | 23 | 65 | Dg non calculable sur les Combes (4C : aucune convention de classes validée). | 4C / 5D-D |
| `surface_terriere` (surface terrière) | utilisateur | 4 | 38 | G/ha non calculable sur les Combes (4C). | 4C / 5D-D |
| `hauteur_hdom` (hauteur / Hdom) | utilisateur | 12 | 24 | Non calculable : aucune hauteur relevée (4C). | 5D-D / 5D-F |
| `regeneration` (régénération) | utilisateur | 24 | 94 | Absent. | 5D-D / 5D-F |
| `qualite` (qualité) | utilisateur | 24 | 87 | Absent. | 5D-D / 5D-F |
| `etat_sanitaire` (état sanitaire) | utilisateur | 10 | 11 | Absent. | 5D-F |
| `station` (station) | utilisateur | 12 | 95 | Absent (aucun modèle de station). | 5D-C |
| `sol` (sol) | utilisateur | 9 | 15 | Absent. | 5D-C |
| `eau_hydromorphie` (eau / hydromorphie) | utilisateur | 1 | 7 | Absent. | 5D-C |
| `climat` (climat) | utilisateur | 10 | 14 | Absent. | 5D-C / 5D-E |
| `flore_indicatrice` (flore indicatrice) | utilisateur | 2 | 1 | Absent. | 5D-B |
| `pression_gibier` (pression du gibier) | utilisateur | 5 | 14 | Absent (pression pastorale rattachée provisoirement, DA-18). | 5D-F |
| `objectif` (objectif propriétaire / gestionnaire) | utilisateur | 27 | 51 | Absent (décision du gestionnaire ou choix du propriétaire, jamais déduit). | hors 5D-A |
| `intervention_precedente` (intervention précédente) | utilisateur | 16 | 48 | Absent (historique des coupes et travaux). | 5D-D / 5D-F |
| `age` (âge) | complémentaire, relevée dans les sources | 16 | 52 | Absent. | 5D-D |
| `volume` (volume) | complémentaire, relevée dans les sources | 11 | 29 | Non calculable : aucun tarif (4C). | 4C / 5D-D |
| `couvert_eclairement` (couvert / éclairement) | complémentaire, relevée dans les sources | 9 | 17 | Absent. | 5D-D / 5D-F |
| `vegetation_concurrente` (végétation concurrente) | complémentaire, relevée dans les sources | 16 | 23 | Absent. | 5D-B / 5D-F |
| `topographie` (topographie / érosion) | complémentaire, relevée dans les sources | 3 | 5 | Non qualifiée. | 5D-C |
| `materiel_vegetal` (matériel végétal (plants, provenances)) | complémentaire, relevée dans les sources | 4 | 5 | Absent. | 5D-E |
| `exploitation_desserte` (exploitation / cloisonnements / desserte) | complémentaire, relevée dans les sources | 8 | 27 | Absent. | 5D-F |
| `milieu_paysage` (milieu, biodiversité, paysage) | complémentaire, relevée dans les sources | 8 | 27 | Absent. | 5D-F |
| `saison` (saison d’intervention) | complémentaire, relevée dans les sources | 1 | 7 | Contexte d’exécution, pas une donnée de peuplement. | scénarios |
| `surface_unite` (surface (trouées, îlots, vides)) | complémentaire, relevée dans les sources | 1 | 7 | Géométries des unités disponibles ; surfaces de trouées, îlots, vides absentes. | 5D-F |

Sur 632 relevés, 21 ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois l’itinéraire et la phase connus, qui ne sont jamais déduits. 611 dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.

## 5. Ambiguïtés et divergences (aucune n’est résolue)

| Code | Intitulé | Description | Documents | Relevés |
| --- | --- | --- | --- | --- |
| DA-01 | Légende des pictogrammes absente | Les pictogrammes (hache, euro, oiseau, cerf, danger, globe-thermomètre, arbre-mouton…) ne sont légendés dans aucun des deux documents. Leur nom dans l'inventaire est une description visuelle, pas une catégorie de la source. | CB, DG | 167 |
| DA-02 | Statut de la ligne « valeurs » | La ligne « valeurs » mêle des repères descriptifs de phase (hauteur, densité, âge atteints) et des cibles de gestion. La source ne dit pas si une densité « supérieure à » est un état constaté ou un minimum à maintenir. | CB, DG | 80 |
| DA-03 | Douglas I1, densité en Éducation : p. 1 / p. 2 | La page Description et la page Recommandations du même itinéraire donnent deux plages différentes (600–1 000 et 800–1 100 tiges/ha). | DG | 2 |
| DA-04 | « 2 000 tiges/ha » / « 2 000 semis/ha » | Même valeur exprimée avec deux unités de comptage différentes entre p. 1 et p. 2. | DG | 2 |
| DA-05 | Dépressage : I1 600–800 / I12 600–1 000 | Deux plages de densité après dépressage pour la même essence selon l'itinéraire. | DG | 2 |
| DA-06 | « au moins 400 à 600 Douglas/ha » | Formulation combinant un minimum et une plage ; le minimum effectif (400 ou 600) n'est pas déterminable. | DG | 1 |
| DA-07 | « Diamètre » non qualifié / « Diamètre moyen » | Certaines cellules écrivent « Diamètre » sans préciser (moyen, dominant, quadratique, d'exploitabilité). | CB, DG | 9 |
| DA-08 | « diamètre d'exploitabilité » non défini | Notion utilisée sans définition ni mode de mesure ; aucune référence SRGS correspondante. | CB, DG | 30 |
| DA-09 | Territoires hors référentiel | « zone méditerranéenne » et « France hors zone méditerranéenne » ne correspondent à aucun territoire du référentiel (COG) ; aucune limite n'est donnée par la source. | CB | 8 |
| DA-10 | Catégories de grosseur CNPF / SRGS | Bornes CNPF (7,5 / 17,5 / 27,5 / 47,5 / 67,5 cm) différentes de l'expression de la figure 14 du SRGS ; deux vocabulaires distincts, non fusionnés. | CB, DG | 25 |
| DA-11 | Abréviation « t/ha » | Lue comme « tiges/ha » d'après le contexte ; l'abréviation n'est pas définie dans la source. | CB | 12 |
| DA-12 | Choix du ou des chênes | « le(s) chêne(s) à favoriser » : le choix de l'espèce dépend d'un diagnostic stationnel ; le document regroupe trois taxons (et emploie aussi « chêne blanc ») sans règle d'affectation. | CB | 12 |
| DA-13 | Classes de qualité A/B/C non définies | Les classes de qualité citées ne sont pas définies dans le document. | CB | 1 |
| DA-14 | Base des « 20 à 30 % de gros bois » | La base du pourcentage (nombre de tiges, surface terrière, volume) n'est pas écrite. | CB | 1 |
| DA-15 | Unité « stères/ha » | Volume en stères (bois empilé) ; aucune conversion vers un volume plein n'est donnée. | CB | 6 |
| DA-16 | Obligation légale citée par un document technique | Le document mentionne une obligation de reconstitution (arrêté préfectoral/départemental) : elle relève d'un texte réglementaire à sourcer, pas de ce document. | CB | 2 |
| DA-17 | Contextes méditerranéens A/B | Contextes définis par la hauteur dominante à 50 ans (classes de fertilité) : descripteur station × peuplement non disponible dans le modèle actuel. | CB | 40 |
| DA-18 | Pression pastorale | La pression du bétail (pastoralisme) n'est pas une dimension de la liste ; rattachée provisoirement à « pression_gibier ». | CB | 4 |
| DA-19 | Renvois vers des fiches absentes | Renvois écrits vers des fiches qui ne figurent pas dans le document fourni (ex. « I2M_CB »). | CB | 1 |
| DA-20 | Contexte A méditerranéen : 12–16 m / 12–18 m | Le contexte A est défini par une hauteur dominante de 12 à 16 m à 50 ans (I5M, I6M) et de 12 à 18 m à 50 ans (I8M) ; la borne haute diffère selon la fiche. | CB | 3 |
| DA-21 | Chênes I13 : diamètre d'exploitabilité p. 27 / p. 28 | La page Description écrit « supérieur à 45 cm » et la page Recommandations « entre 45 et 60 cm », pour le même itinéraire et la même phase. | CB | 2 |
| DA-22 | Chênes I8 : rotation 30–50 ans / plus de 30 ans | La page Description écrit « Rotation entre coupes 30-50 ans » (3e colonne) et la page Recommandations « rotation de plus de 30 ans » (colonne Coupe) : borne haute présente d'un côté, absente de l'autre. | CB | 2 |
| DA-23 | Chênes I8 : 30 tiges/ha / 30 baliveaux recrutés/ha | La page Description écrit « plus de 30 tiges/ha » (futaie) et la page Recommandations « au moins 30 baliveaux recrutés/ha » : objet compté et borne (stricte / incluse) différents. | CB | 2 |
| DA-24 | Chênes I1 : limite Éducation / Amélioration | La page Description situe l'Éducation entre 6 et 15 m de hauteur totale ; la page Recommandations place la première éclaircie (Amélioration) entre 12 et 18 m : de 12 à 15 m, la phase n'est pas déterminable. | CB | 2 |
| DA-25 | Chêne pubescent I5M : « tiges ou cépées » / « tiges de franc pied/ha ou cépées » | La page Description écrit « 50 à 100 tiges ou cépées » (sans unité de surface) et la page Recommandations « 50 à 100 tiges de franc pied/ha ou cépées » : objet compté et unité non identiques. | CB | 2 |

## 6. Pictogrammes

Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée (ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.

| Code | Description visuelle | Relevés |
| --- | --- | --- |
| `hache` | hache | 82 |
| `hache_euro` | hache et symbole euro (pictogramme unique) | 4 |
| `euro` | symbole euro | 4 |
| `oiseau` | oiseau (pic) | 64 |
| `cerf` | tête de cerf | 11 |
| `danger` | triangle de danger | 9 |
| `globe_thermometre` | globe terrestre et thermomètre | 23 |
| `arbre_mouton` | arbre et mouton | 4 |

## 7. Formulations de force relevées (telles qu’écrites)

Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).

| Formulation | Relevés |
| --- | --- |
| « doit » | 15 |
| « il est possible » | 8 |
| « peuvent » | 6 |
| « peut » | 5 |
| « il faut » | 4 |
| « éviter » | 3 |
| « possible » | 3 |
| « exigent » | 2 |
| « peut aussi » | 2 |
| « indispensables » | 2 |
| « Possibilité » | 1 |
| « impératif » | 1 |
| « doivent » | 1 |
| « peut donc être prudent » | 1 |
| « il peut être bénéfique » | 1 |
| « éventuels » | 1 |
| « convient » | 1 |
| « il est impératif » | 1 |
| « doit également être envisagé » | 1 |
| « conseillé » | 1 |
| « Il est aussi possible » | 1 |
| « il ne faut pas » | 1 |
| « ne doivent pas » | 1 |

## 8. Mentions réglementaires dans les sources techniques

- `CB.I5.R.GES.REN` (p. 8) — Rappel d'une obligation légale extérieure au document (surface fixée par arrêté départemental, non fournie). N'est PAS une règle transcriptible depuis cette source : la règle devra venir du texte réglementaire lui-même (lot réglementaire futur).
- `CB.I5M.R.GES.REN` (p. 10) — Formulation impérative dans un document technique, sans renvoi à un texte : reste une recommandation ; voir DA-16 (obligation légale de reconstitution, à sourcer dans un texte réglementaire).

Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte réglementaire (lot distinct), jamais déduite d’un document CNPF.

## 9. Pertinence pour les Combes (sans évaluation)

- Les libellés d’inventaire des Combes (futaies et jeunes futaies de Douglas et de chêne) ne sont rattachés à aucun itinéraire : ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.
- Les repères de phase (hauteur, Dg, G/ha, âge) dépendent de dimensions non calculables aujourd’hui (4C) : aucune phase n’est attribuée.
- La densité (N/ha) est la seule dimension calculable ; sans itinéraire ni phase, elle ne permet d’évaluer aucune référence.

## 10. Vers 5D-A3 (aucune migration proposée ici)

- L’inventaire est terminé pour ces deux documents ; la proposition de schéma (5D-A3) n’est pas faite tant que tu ne l’as pas relu.
- Points à trancher avant 5D-A3 : DA-02 (statut des valeurs), DA-09 (territoires hors référentiel), DA-17/DA-20 (contextes méditerranéens), DA-12 (choix du chêne), classes et dimensions proposées ici, codes documentaires.

Registre détaillé des 632 relevés : `5D_A_REGISTRE_REFERENCES_CNPF.md`.
