# Étape 5D-A2 ter — Inventaire des références CNPF : châtaignier

Date : 2026-12-09. Document généré par `tooling/corpus/inventory_5da.py render` depuis `sources/corpus/inventory/fr-cnpf-chataignier-2020.inventory.json` — ne pas modifier à la main.

**Inventaire documentaire. Aucune règle, aucune recommandation, aucun seuil n'est transcrit en base ; rien n'est ACTIVE ni validé.**

- Clés d'inventaire provisoires (DOC.ITINÉRAIRE.PAGE.LIGNE.COLONNE…), jamais des identifiants métier ; D = page Description, R = page Recommandations ; A / B = sous-lignes de contexte ou d'itinéraire quand la fiche en présente deux, AB = cellule commune.
- Extraits exacts de la couche texte du PDF (≤ 300 caractères) ; « […] » sépare des morceaux consécutifs coupés par la mise en page ou une puce de liste, sans mot omis sauf mention contraire. Vérification : pdftotext -bbox, mots dont le centre est dans bbox (points PDF, origine en haut à gauche).
- repeat_of : même énoncé ou variante rédactionnelle d'un énoncé déjà relevé ; chaque relevé garde son propre extrait. L'égalité exacte est calculée par le contrôle.
- Les extraits reproduisent l'essentiel du texte des fiches : ce fichier reste privé (dépôt et ZIP non publics), comme le PDF (data/, hors ZIP).

## 1. Documents

| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |
| --- | --- | --- | --- | --- | --- | --- |
| CA | `fr-cnpf-chataignier-2020` | `cnpf-chataignier-2020` | 16 | Lot Châtaignier | Castanea sativa, Châtaignier hybride | 390 |

Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : manifeste `sources/corpus/lots/fr-cnpf-chataignier-2020.json`.

## 2. Itinéraires tels qu’écrits

| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| CA | I1 | 1-2 | Castenea sativa | en futaie régulière | France entière | Installation → Éducation → Amélioration → Récolte | 68 | 50 |
| CA | I1H | 3-4 | Châtaignier hybride | en futaie régulière | France entière | Installation → Éducation → Amélioration → Récolte | 58 | 47 |
| CA | I2 | 5-6 | Castanea sativa | Futaie régulière vers futaie irrégulière | France entière | Futaie régulière → Conversion → Futaie irrégulière | 46 | 28 |
| CA | I3 | 7-8 | Castanea sativa | en futaie irrégulière | France entière | Renouvellement → Éducation → Amélioration → Récolte | 44 | 26 |
| CA | I5 | 9-10 | Castanea sativa | en taillis simple | France entière | Renouvellement → Croissance → Récolte | 44 | 25 |
| CA | I6 | 11-12 | Castanea sativa | du taillis simple à la futaie régulière | France entière | Taillis simple → Conversion → Futaie régulière | 45 | 40 |
| CA | I7 | 13-14 | Castanea sativa | du taillis simple à la futaie irrégulière | France entière | Taillis simple → Conversion → Futaie irrégulière | 47 | 20 |
| CA | I12 | 15-16 | Castanea sativa | Renouvellement et boisement | France entière | Préparation → Installation → Premiers entretiens | 38 | 21 |

- CA.I1 : Nom scientifique écrit « Castenea sativa » en p. 1 et « Castanea sativa » en p. 2. Deux contextes (A : plantation à densité classique ou régénération naturelle suffisamment dense ; B : plantation à basse densité dans un recru ligneux) : sous-lignes A / B des valeurs ; le choix appartient au gestionnaire.
- CA.I1H : Fiche « I1 » du sigle CAH (châtaignier hybride) ; clé I1H pour la distinguer de la fiche I1 du châtaignier. Taxon écrit seulement « Châtaignier hybride » (aucun nom scientifique ni cultivar). Repères en circonférence à 1,30 m, pas en diamètre. Bornes d’âge différentes entre p. 3 et p. 4 (DA-38).
- CA.I2 : Catégories de grosseur définies en bas de la p. 5 (DA-10) ; pas de « Très Gros Bois » dans cette définition.
- CA.I3 : Phases numérotées 1 à 4 (chiffres repris sur les dessins). Catégories de grosseur définies en bas de la p. 7, différentes de celles de la p. 5 (DA-39).
- CA.I5 : Deux contextes (« Contexte A : milieux pauvres », « Contexte B : milieux riches ») : sous-lignes A / B des valeurs (DA-40) ; le choix appartient au gestionnaire.
- CA.I6 : Trois objectifs de production (« petites grumes et grumes », « billes et billons », « rattrapage ») ; en p. 12, deux situations de départ (taillis améliorable de moins de 15 ans, ou de 16 à 25 ans) écrites en bandeau sur toute la largeur. Accroissements en circonférence.
- CA.I7 : Ligne de la p. 14 intitulée « Gestion recomandée » (orthographe du document). Catégories de grosseur en bas de la p. 13 identiques à celles de la fiche I3 (DA-39).
- CA.I12 : En p. 16, « Regénération » sans accent et « Avec Accrus » avec majuscule, tels qu’écrits.
- CA.I12 : situations de départ Terrain nu, Avec Accrus, Regénération naturelle, Reboisement

## 3. Classes de relevé

| Classe | Définition | CA |
| --- | --- | --- |
| `objectif` | But d'une phase ou de l'itinéraire, tel qu'écrit (« L'objectif est… », « Obtenir… »). | 28 |
| `repere_de_phase` | Valeur ou état qui caractérise une phase (hauteur, densité, âge, diamètre atteints) ; statut descriptif ou cible non tranché (DA-02). | 79 |
| `valeur_de_reference` | Valeur chiffrée de gestion (prélèvement, rotation, densité, diamètre recommandé…) écrite par la source. | 62 |
| `recommandation` | Conseil de gestion non chiffré ou formulé comme préférence (« Maintenir… », « Préserver… », « Privilégier… »). | 55 |
| `etape_itineraire` | Opération ou séquence d'opérations de l'itinéraire (« Réaliser… », « Effectuer… »). | 41 |
| `methode` | Manière de diagnostiquer, de choisir ou de conduire une opération ; critère de diagnostic. | 11 |
| `exigence_stationnelle` | Condition de station écrite comme exigence de l'essence ou de l'itinéraire. | 14 |
| `attention_risque` | Mise en garde : risque, effet indésirable, situation à éviter. | 15 |
| `consigne_execution` | Consigne pratique d'exécution (cloisonnements, désignation, saison, mise en terre…). | 27 |
| `definition` | Définition ou critère de distinction donné par la source (catégories, structures, contextes). | 21 |
| `contexte` | Phrase explicative ou de contexte, sans consigne. | 22 |
| `option` | Possibilité offerte par la source (« Possibilité de… », « ou se reporter à… »), sans préférence. | 15 |
| `rappel_reglementaire` | Mention par la source technique d'une obligation extérieure (texte réglementaire) : jamais transcrite depuis cette source ; à sourcer dans le texte réglementaire (DA-16). | 0 |

Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » reste une référence technique, jamais une obligation ni un seuil de conformité.

## 4. Dimensions d’entrée dont dépendent les références

Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.

| Dimension | Origine | Relevés CA | Disponibilité dans le modèle actuel | Étape qui la fournira |
| --- | --- | --- | --- | --- |
| `essence` (essence / groupe) | utilisateur | 33 | Référentiel provisoire ref.species (nomenclature DEV_PROVISIONAL) ; TAXREF et groupes sourcés à venir (5D-A3). | 5D-A3 |
| `stade_structure` (stade / structure) | utilisateur | 33 | Absent (aucun modèle de peuplement). | 5D-D |
| `densite` (densité) | utilisateur | 86 | N/ha calculable sur l’inventaire des Combes (4C). | 4C / 5D-D |
| `diametre_dg` (diamètre / Dg) | utilisateur | 62 | Dg non calculable sur les Combes (4C : aucune convention de classes validée). | 4C / 5D-D |
| `surface_terriere` (surface terrière) | utilisateur | 19 | G/ha non calculable sur les Combes (4C). | 4C / 5D-D |
| `hauteur_hdom` (hauteur / Hdom) | utilisateur | 18 | Non calculable : aucune hauteur relevée (4C). | 5D-D / 5D-F |
| `regeneration` (régénération) | utilisateur | 66 | Absent. | 5D-D / 5D-F |
| `qualite` (qualité) | utilisateur | 79 | Absent. | 5D-D / 5D-F |
| `etat_sanitaire` (état sanitaire) | utilisateur | 26 | Absent. | 5D-F |
| `station` (station) | utilisateur | 26 | Absent (aucun modèle de station). | 5D-C |
| `sol` (sol) | utilisateur | 21 | Absent. | 5D-C |
| `eau_hydromorphie` (eau / hydromorphie) | utilisateur | 2 | Absent. | 5D-C |
| `climat` (climat) | utilisateur | 7 | Absent. | 5D-C / 5D-E |
| `flore_indicatrice` (flore indicatrice) | utilisateur | 0 | Absent. | 5D-B |
| `pression_gibier` (pression du gibier) | utilisateur | 14 | Absent (pression pastorale rattachée provisoirement, DA-18). | 5D-F |
| `objectif` (objectif propriétaire / gestionnaire) | utilisateur | 53 | Absent (décision du gestionnaire ou choix du propriétaire, jamais déduit). | hors 5D-A |
| `intervention_precedente` (intervention précédente) | utilisateur | 53 | Absent (historique des coupes et travaux). | 5D-D / 5D-F |
| `age` (âge) | complémentaire, relevée dans les sources | 56 | Absent. | 5D-D |
| `volume` (volume) | complémentaire, relevée dans les sources | 8 | Non calculable : aucun tarif (4C). | 4C / 5D-D |
| `couvert_eclairement` (couvert / éclairement) | complémentaire, relevée dans les sources | 18 | Absent. | 5D-D / 5D-F |
| `vegetation_concurrente` (végétation concurrente) | complémentaire, relevée dans les sources | 31 | Absent. | 5D-B / 5D-F |
| `topographie` (topographie / érosion) | complémentaire, relevée dans les sources | 4 | Non qualifiée. | 5D-C |
| `materiel_vegetal` (matériel végétal (plants, provenances)) | complémentaire, relevée dans les sources | 37 | Absent. | 5D-E |
| `exploitation_desserte` (exploitation / cloisonnements / desserte) | complémentaire, relevée dans les sources | 22 | Absent. | 5D-F |
| `milieu_paysage` (milieu, biodiversité, paysage) | complémentaire, relevée dans les sources | 15 | Absent. | 5D-F |
| `saison` (saison d’intervention) | complémentaire, relevée dans les sources | 3 | Contexte d’exécution, pas une donnée de peuplement. | scénarios |
| `surface_unite` (surface (trouées, îlots, vides)) | complémentaire, relevée dans les sources | 12 | Géométries des unités disponibles ; surfaces de trouées, îlots, vides absentes. | 5D-F |

Sur 390 relevés, 18 ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois l’itinéraire et la phase connus, qui ne sont jamais déduits. 372 dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.

## 5. Ambiguïtés et divergences (aucune n’est résolue)

| Code | Intitulé | Description | Documents | Relevés |
| --- | --- | --- | --- | --- |
| DA-01 | Légende des pictogrammes absente | Les pictogrammes (hache, euro, oiseau, cerf, danger, globe-thermomètre, arbre-mouton…) ne sont légendés dans aucun des deux documents. Leur nom dans l'inventaire est une description visuelle, pas une catégorie de la source. | CA | 82 |
| DA-02 | Statut de la ligne « valeurs » | La ligne « valeurs » mêle des repères descriptifs de phase (hauteur, densité, âge atteints) et des cibles de gestion. La source ne dit pas si une densité « supérieure à » est un état constaté ou un minimum à maintenir. | CA | 106 |
| DA-07 | « Diamètre » non qualifié / « Diamètre moyen » | Certaines cellules écrivent « Diamètre » sans préciser (moyen, dominant, quadratique, d'exploitabilité). | CA | 13 |
| DA-08 | « diamètre d'exploitabilité » non défini | Notion utilisée sans définition ni mode de mesure ; aucune référence SRGS correspondante. | CA | 17 |
| DA-10 | Catégories de grosseur CNPF / SRGS | Bornes CNPF (7,5 / 17,5 / 27,5 / 47,5 / 67,5 cm) différentes de l'expression de la figure 14 du SRGS ; deux vocabulaires distincts, non fusionnés. | CA | 21 |
| DA-11 | Abréviation « t/ha » | Lue comme « tiges/ha » d'après le contexte ; l'abréviation n'est pas définie dans la source. | CA | 1 |
| DA-15 | Unité « stères/ha » | Volume en stères (bois empilé) ; aucune conversion vers un volume plein n'est donnée. | CA | 4 |
| DA-38 | Châtaignier hybride : bornes d’âge des phases, p. 3 (0-2 ans ; 12-15 ans) / p. 4 (10-15 ans ; 20-30 ans ; 30 ans et +) | La fiche I1_CAH donne en p. 3 (Description) deux bornes d'âge, « 0-2 ans » (Installation → Éducation) et « 12-15 ans » (Éducation → Amélioration), et en p. 4 (Recommandations de gestion) trois bornes, « 10-15 ans », « 20-30 ans » et « 30 ans et + ». Les deux pages ne concordent pas ; aucune n'est retenue. | CA | 6 |
| DA-39 | Châtaignier : catégories de grosseur, p. 5 (PB 17,5-27,5 ; BM 27,5-47,5 ; GB 47,5-67,5 cm) / p. 7 (PB 12,5-27,5 ; BM 27,5-37,5 ; GB > 37,5 cm) | Le même guide définit deux fois les catégories de grosseur en bas de page avec des bornes différentes : fiche I2 (p. 5) P 7,5-17,5, PB 17,5-27,5, BM 27,5-47,5, GB 47,5-67,5 cm ; fiche I3 (p. 7) PB 12,5-27,5, BM 27,5-37,5, GB supérieur à 37,5 cm. Les sigles PB/BM/GB de la fiche I3 (y compris la répartition chiffrée p. 8) ne se lisent pas avec la définition de la p. 5. | CA | 10 |
| DA-40 | Châtaignier taillis : contextes A / B définis par « milieux pauvres » / « milieux riches » | La fiche I5 (taillis simple) distingue deux contextes par un seul qualificatif de milieu (« milieux pauvres », « milieux riches ») sans critère mesurable : l'affectation d'un peuplement à A ou B n'est pas définie par le document (même nature que DA-35 du cèdre). | CA | 17 |
| DA-41 | Châtaignier taillis, contexte B : hauteur en Récolte, 14-22 m (p. 9) / 14-20 m (p. 10) | La hauteur totale de la phase Récolte en contexte B est écrite « entre 14 et 22 m » en p. 9 (Description) et « entre 14 et 20 m » en p. 10 (Recommandations de gestion). | CA | 2 |

## 6. Pictogrammes

Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée (ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.

| Code | Description visuelle | Relevés |
| --- | --- | --- |
| `hache` | hache | 39 |
| `hache_euro` | hache et symbole euro (pictogramme unique) | 1 |
| `euro` | symbole euro | 2 |
| `oiseau` | oiseau (pic) | 28 |
| `cerf` | tête de cerf | 8 |
| `danger` | triangle de danger | 10 |
| `globe_thermometre` | globe terrestre et thermomètre | 5 |
| `arbre_mouton` | arbre et mouton | 0 |

## 7. Formulations de force relevées (telles qu’écrites)

Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).

| Formulation | Relevés |
| --- | --- |
| « doit » | 22 |
| « doivent » | 10 |
| « nécessaire » | 6 |
| « faut » | 5 |
| « nécessaires » | 3 |
| « indispensable » | 2 |
| « requis » | 1 |
| « obligatoire » | 1 |

## 8. Mentions réglementaires dans les sources techniques


Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte réglementaire (lot distinct), jamais déduite d’un document CNPF.

## 9. Pertinence pour les Combes (sans évaluation)

- Aucun peuplement des Combes n’est rattaché à un itinéraire du châtaignier : ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.
- Les repères de phase (hauteur, diamètre, âge) dépendent de dimensions non calculables aujourd’hui (4C) : aucune phase n’est attribuée.
- Le choix entre les contextes A et B appartient au gestionnaire ; aucun critère d’affectation n’est déduit.

## 10. Vers 5D-A3 (aucune migration proposée ici)

- Inventaire documentaire seul (5D_A2TER_INVENTAIRE_LOT1.md) ; aucune proposition de schéma (5D-A3) avant ta relecture.
- Vocabulaire hérité de l’inventaire 5D-A2 ; ambiguïtés propres numérotées à partir de DA-35 (suite du cèdre et du chêne rouge).

Registre détaillé des 390 relevés : `5D_A2TER_CHATAIGNIER_REGISTRE.md`.
