# Étape 5D-A2 ter — Inventaire des références CNPF : pin laricio et pin noir

Date : 2026-12-09. Document généré par `tooling/corpus/inventory_5da.py render` depuis `sources/corpus/inventory/fr-cnpf-pins-noirs-2020.inventory.json` — ne pas modifier à la main.

**Inventaire documentaire. Aucune règle, aucune recommandation, aucun seuil n'est transcrit en base ; rien n'est ACTIVE ni validé.**

- Clés d'inventaire provisoires (DOC.ITINÉRAIRE.PAGE.LIGNE.COLONNE…), jamais des identifiants métier ; D = page Description, R = page Recommandations ; A / B = sous-lignes de contexte ou d'itinéraire quand la fiche en présente deux, AB = cellule commune.
- Extraits exacts de la couche texte du PDF (≤ 300 caractères) ; « […] » sépare des morceaux consécutifs coupés par la mise en page ou une puce de liste, sans mot omis sauf mention contraire. Vérification : pdftotext -bbox, mots dont le centre est dans bbox (points PDF, origine en haut à gauche).
- repeat_of : même énoncé ou variante rédactionnelle d'un énoncé déjà relevé ; chaque relevé garde son propre extrait. L'égalité exacte est calculée par le contrôle.
- Les extraits reproduisent l'essentiel du texte des fiches : ce fichier reste privé (dépôt et ZIP non publics), comme le PDF (data/, hors ZIP).

## 1. Documents

| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |
| --- | --- | --- | --- | --- | --- | --- |
| PN | `fr-cnpf-pins-noirs-2020` | `cnpf-pins-noirs-2020` | 8 | Lot Pins noirs | Pinus nigra | 181 |

Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : manifeste `sources/corpus/lots/fr-cnpf-pins-noirs-2020.json`.

## 2. Itinéraires tels qu’écrits

| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| PN | I1 | 1-2 | Pinus nigra | en futaie régulière | France hors zone méditerranéenne | Installation → Éducation → Amélioration → Récolte | 65 | 56 |
| PN | I1M | 3-4 | Pinus nigra | en futaie régulière | Zone méditerranéenne | Installation → Éducation → Amélioration → Récolte | 58 | 52 |
| PN | I2 | 5-6 | Pinus nigra | Futaie régulière vers futaie irrégulière | France entière | Futaie régulière → Conversion → Futaie irrégulière | 34 | 19 |
| PN | I12 | 7-8 | Pinus nigra | Renouvellement | France entière | Préparation → Installation → Premiers entretiens | 24 | 12 |

- PN.I1 : Deux contextes (A milieux riches, B milieux pauvres) ; sous-lignes A / B des valeurs. Les densités, placées entre les sous-lignes, sont relevées « A + B » (rattachement non tranché). Repères d’âge sur les flèches entre phases. Cartes légendées « Pin laricio » et « Pin noir » en p. 1.
- PN.I1M : Contexte unique (pas de sous-lignes A / B). Repères d’âge sur les flèches entre phases ; « 80-110 » sans unité en p. 3, « 80-110 ans » en p. 4. Catégories de grosseur définies en bas de la p. 4.
- PN.I2 : Catégories de grosseur définies en bas de la p. 5. Coquilles telles qu’écrites (« gros gois et gois moyens »).
- PN.I12 : En p. 8, une sous-ligne par situation de départ. En p. 7, le PDF contient sous l’illustration un texte minuscule invisible à l’affichage (vignettes d’autres fiches, dupliquées) : zone déclarée, aucun relevé. « Pin laricio et Pin noir » (majuscule) tel qu’écrit.
- PN.I12 : situations de départ Terrain nu, Avec accrus, Reboisement

## 3. Classes de relevé

| Classe | Définition | PN |
| --- | --- | --- |
| `objectif` | But d'une phase ou de l'itinéraire, tel qu'écrit (« L'objectif est… », « Obtenir… »). | 9 |
| `repere_de_phase` | Valeur ou état qui caractérise une phase (hauteur, densité, âge, diamètre atteints) ; statut descriptif ou cible non tranché (DA-02). | 21 |
| `valeur_de_reference` | Valeur chiffrée de gestion (prélèvement, rotation, densité, diamètre recommandé…) écrite par la source. | 46 |
| `recommandation` | Conseil de gestion non chiffré ou formulé comme préférence (« Maintenir… », « Préserver… », « Privilégier… »). | 30 |
| `etape_itineraire` | Opération ou séquence d'opérations de l'itinéraire (« Réaliser… », « Effectuer… »). | 11 |
| `methode` | Manière de diagnostiquer, de choisir ou de conduire une opération ; critère de diagnostic. | 11 |
| `exigence_stationnelle` | Condition de station écrite comme exigence de l'essence ou de l'itinéraire. | 0 |
| `attention_risque` | Mise en garde : risque, effet indésirable, situation à éviter. | 2 |
| `consigne_execution` | Consigne pratique d'exécution (cloisonnements, désignation, saison, mise en terre…). | 16 |
| `definition` | Définition ou critère de distinction donné par la source (catégories, structures, contextes). | 12 |
| `contexte` | Phrase explicative ou de contexte, sans consigne. | 14 |
| `option` | Possibilité offerte par la source (« Possibilité de… », « ou se reporter à… »), sans préférence. | 9 |
| `rappel_reglementaire` | Mention par la source technique d'une obligation extérieure (texte réglementaire) : jamais transcrite depuis cette source ; à sourcer dans le texte réglementaire (DA-16). | 0 |

Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » reste une référence technique, jamais une obligation ni un seuil de conformité.

## 4. Dimensions d’entrée dont dépendent les références

Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.

| Dimension | Origine | Relevés PN | Disponibilité dans le modèle actuel | Étape qui la fournira |
| --- | --- | --- | --- | --- |
| `essence` (essence / groupe) | utilisateur | 23 | Référentiel provisoire ref.species (nomenclature DEV_PROVISIONAL) ; TAXREF et groupes sourcés à venir (5D-A3). | 5D-A3 |
| `stade_structure` (stade / structure) | utilisateur | 10 | Absent (aucun modèle de peuplement). | 5D-D |
| `densite` (densité) | utilisateur | 45 | N/ha calculable sur l’inventaire des Combes (4C). | 4C / 5D-D |
| `diametre_dg` (diamètre / Dg) | utilisateur | 29 | Dg non calculable sur les Combes (4C : aucune convention de classes validée). | 4C / 5D-D |
| `surface_terriere` (surface terrière) | utilisateur | 8 | G/ha non calculable sur les Combes (4C). | 4C / 5D-D |
| `hauteur_hdom` (hauteur / Hdom) | utilisateur | 15 | Non calculable : aucune hauteur relevée (4C). | 5D-D / 5D-F |
| `regeneration` (régénération) | utilisateur | 38 | Absent. | 5D-D / 5D-F |
| `qualite` (qualité) | utilisateur | 27 | Absent. | 5D-D / 5D-F |
| `etat_sanitaire` (état sanitaire) | utilisateur | 7 | Absent. | 5D-F |
| `station` (station) | utilisateur | 8 | Absent (aucun modèle de station). | 5D-C |
| `sol` (sol) | utilisateur | 13 | Absent. | 5D-C |
| `eau_hydromorphie` (eau / hydromorphie) | utilisateur | 0 | Absent. | 5D-C |
| `climat` (climat) | utilisateur | 6 | Absent. | 5D-C / 5D-E |
| `flore_indicatrice` (flore indicatrice) | utilisateur | 0 | Absent. | 5D-B |
| `pression_gibier` (pression du gibier) | utilisateur | 5 | Absent (pression pastorale rattachée provisoirement, DA-18). | 5D-F |
| `objectif` (objectif propriétaire / gestionnaire) | utilisateur | 10 | Absent (décision du gestionnaire ou choix du propriétaire, jamais déduit). | hors 5D-A |
| `intervention_precedente` (intervention précédente) | utilisateur | 20 | Absent (historique des coupes et travaux). | 5D-D / 5D-F |
| `age` (âge) | complémentaire, relevée dans les sources | 15 | Absent. | 5D-D |
| `volume` (volume) | complémentaire, relevée dans les sources | 0 | Non calculable : aucun tarif (4C). | 4C / 5D-D |
| `couvert_eclairement` (couvert / éclairement) | complémentaire, relevée dans les sources | 8 | Absent. | 5D-D / 5D-F |
| `vegetation_concurrente` (végétation concurrente) | complémentaire, relevée dans les sources | 25 | Absent. | 5D-B / 5D-F |
| `topographie` (topographie / érosion) | complémentaire, relevée dans les sources | 3 | Non qualifiée. | 5D-C |
| `materiel_vegetal` (matériel végétal (plants, provenances)) | complémentaire, relevée dans les sources | 36 | Absent. | 5D-E |
| `exploitation_desserte` (exploitation / cloisonnements / desserte) | complémentaire, relevée dans les sources | 17 | Absent. | 5D-F |
| `milieu_paysage` (milieu, biodiversité, paysage) | complémentaire, relevée dans les sources | 10 | Absent. | 5D-F |
| `saison` (saison d’intervention) | complémentaire, relevée dans les sources | 4 | Contexte d’exécution, pas une donnée de peuplement. | scénarios |
| `surface_unite` (surface (trouées, îlots, vides)) | complémentaire, relevée dans les sources | 6 | Géométries des unités disponibles ; surfaces de trouées, îlots, vides absentes. | 5D-F |

Sur 181 relevés, 12 ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois l’itinéraire et la phase connus, qui ne sont jamais déduits. 169 dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.

## 5. Ambiguïtés et divergences (aucune n’est résolue)

| Code | Intitulé | Description | Documents | Relevés |
| --- | --- | --- | --- | --- |
| DA-01 | Légende des pictogrammes absente | Les pictogrammes (hache, euro, oiseau, cerf, danger, globe-thermomètre, arbre-mouton…) ne sont légendés dans aucun des deux documents. Leur nom dans l'inventaire est une description visuelle, pas une catégorie de la source. | PN | 50 |
| DA-02 | Statut de la ligne « valeurs » | La ligne « valeurs » mêle des repères descriptifs de phase (hauteur, densité, âge atteints) et des cibles de gestion. La source ne dit pas si une densité « supérieure à » est un état constaté ou un minimum à maintenir. | PN | 53 |
| DA-08 | « diamètre d'exploitabilité » non défini | Notion utilisée sans définition ni mode de mesure ; aucune référence SRGS correspondante. | PN | 8 |
| DA-10 | Catégories de grosseur CNPF / SRGS | Bornes CNPF (7,5 / 17,5 / 27,5 / 47,5 / 67,5 cm) différentes de l'expression de la figure 14 du SRGS ; deux vocabulaires distincts, non fusionnés. | PN | 14 |
| DA-11 | Abréviation « t/ha » | Lue comme « tiges/ha » d'après le contexte ; l'abréviation n'est pas définie dans la source. | PN | 2 |
| DA-35 | Contextes A / B définis par la seule « station moyenne » / « station productive » | Le cèdre (et d'autres guides) distingue deux contextes par un seul qualificatif de station (« station moyenne », « station productive ») sans critère mesurable (hauteur dominante à un âge, réserve utile…) : l'affectation d'un peuplement à A ou B n'est pas définie par le document. Pin laricio et pin noir : « milieux riches » / « milieux pauvres ». | PN | 2 |
| DA-42 | Pin laricio et pin noir, I1 : densités placées entre les sous-lignes A et B | Dans la ligne « Valeurs » de l'itinéraire I1 (p. 1-2), les densités de chaque phase sont imprimées à cheval sur les sous-lignes A et B (ou centrées dans une cellule commune), alors que hauteurs, diamètres et âges sont placés dans l'une ou l'autre : le document ne dit pas si ces densités valent pour les deux contextes. Elles sont relevées « A + B », sans trancher. | PN | 8 |

## 6. Pictogrammes

Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée (ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.

| Code | Description visuelle | Relevés |
| --- | --- | --- |
| `hache` | hache | 17 |
| `hache_euro` | hache et symbole euro (pictogramme unique) | 1 |
| `euro` | symbole euro | 7 |
| `oiseau` | oiseau (pic) | 15 |
| `cerf` | tête de cerf | 5 |
| `danger` | triangle de danger | 12 |
| `globe_thermometre` | globe terrestre et thermomètre | 2 |
| `arbre_mouton` | arbre et mouton | 0 |

## 7. Formulations de force relevées (telles qu’écrites)

Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).

| Formulation | Relevés |
| --- | --- |
| « nécessaire » | 9 |
| « doit » | 4 |
| « indispensable » | 2 |
| « faut » | 2 |

## 8. Mentions réglementaires dans les sources techniques


Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte réglementaire (lot distinct), jamais déduite d’un document CNPF.

## 9. Pertinence pour les Combes (sans évaluation)

- Aucun peuplement des Combes n’est rattaché à un itinéraire du pin laricio et du pin noir : ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.
- Les repères de phase (hauteur, diamètre, âge) dépendent de dimensions non calculables aujourd’hui (4C) : aucune phase n’est attribuée.
- Le choix entre les contextes A et B appartient au gestionnaire ; aucun critère d’affectation n’est déduit.

## 10. Vers 5D-A3 (aucune migration proposée ici)

- Inventaire documentaire seul (5D_A2TER_INVENTAIRE_LOT2.md) ; aucune proposition de schéma (5D-A3) avant ta relecture.
- Vocabulaire hérité de l’inventaire 5D-A2 ; ambiguïtés propres numérotées à partir de DA-42 (suite du lot 1).

Registre détaillé des 181 relevés : `5D_A2TER_PINS_NOIRS_REGISTRE.md`.
