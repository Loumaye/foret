# Étape 5D-A2 ter — Inventaire des références CNPF : pin sylvestre

Date : 2026-12-09. Document généré par `tooling/corpus/inventory_5da.py render` depuis `sources/corpus/inventory/fr-cnpf-pin-sylvestre-2020.inventory.json` — ne pas modifier à la main.

**Inventaire documentaire. Aucune règle, aucune recommandation, aucun seuil n'est transcrit en base ; rien n'est ACTIVE ni validé.**

- Clés d'inventaire provisoires (DOC.ITINÉRAIRE.PAGE.LIGNE.COLONNE…), jamais des identifiants métier ; D = page Description, R = page Recommandations ; A / B = sous-lignes de contexte ou d'itinéraire quand la fiche en présente deux, AB = cellule commune.
- Extraits exacts de la couche texte du PDF (≤ 300 caractères) ; « […] » sépare des morceaux consécutifs coupés par la mise en page ou une puce de liste, sans mot omis sauf mention contraire. Vérification : pdftotext -bbox, mots dont le centre est dans bbox (points PDF, origine en haut à gauche).
- repeat_of : même énoncé ou variante rédactionnelle d'un énoncé déjà relevé ; chaque relevé garde son propre extrait. L'égalité exacte est calculée par le contrôle.
- Les extraits reproduisent l'essentiel du texte des fiches : ce fichier reste privé (dépôt et ZIP non publics), comme le PDF (data/, hors ZIP).

## 1. Documents

| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |
| --- | --- | --- | --- | --- | --- | --- |
| PS | `fr-cnpf-pin-sylvestre-2020` | `cnpf-pin-sylvestre-2020` | 10 | Lot Pin sylvestre | Pinus sylvestris | 220 |

Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : manifeste `sources/corpus/lots/fr-cnpf-pin-sylvestre-2020.json`.

## 2. Itinéraires tels qu’écrits

| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| PS | I1 | 1-2 | Pinus sylvestris | en futaie régulière | France hors zone méditerranéenne | Installation → Éducation → Amélioration → Récolte | 53 | 44 |
| PS | I1M | 3-4 | Pinus sylvestris | en futaie régulière | Zone méditerranéenne | Installation → Éducation → Amélioration → Récolte | 60 | 49 |
| PS | I2 | 5-6 | Pinus sylvestris | Futaie régulière vers futaie irrégulière | France hors zone méditerranéenne | Futaie régulière → Conversion → Futaie irrégulière | 37 | 14 |
| PS | I2M | 7-8 | Pinus sylvestris | Futaie régulière vers futaie irrégulière | en zone méditerranéenne | Futaie régulière → Conversion → Futaie irrégulière | 37 | 15 |
| PS | I12 | 9-10 | Pinus sylvestris | en renouvellement et boisement | France entière | Préparation → Installation → Premiers entretiens | 33 | 20 |

- PS.I1 : Deux contextes (« Contexte A : plantation », « Contexte B : régénération naturelle ») : sous-lignes A / B des valeurs ; les valeurs des colonnes Amélioration et Récolte sont communes aux deux contextes.
- PS.I1M : Deux contextes définis par la station et la hauteur dominante à 50 ans, ou l’état sanitaire (contexte B) : sous-lignes A / B des valeurs ; repères écrits sur les flèches entre phases (hauteur, âge).
- PS.I2 : Catégories de grosseur définies en bas de la p. 5 (P, PB, BM, GB, TGB ; diamètres à 1,30 m sur écorce).
- PS.I2M : Contexte unique (stations moyennes et riches) défini en tête de la p. 7.
- PS.I12 : En p. 10, une sous-ligne par situation de départ. « d’’essences » (double apostrophe) et « de plus 50 cm » tels qu’écrits.
- PS.I12 : situations de départ Terrain nu, Avec accrus, Régénération naturelle, Reboisement

## 3. Classes de relevé

| Classe | Définition | PS |
| --- | --- | --- |
| `objectif` | But d'une phase ou de l'itinéraire, tel qu'écrit (« L'objectif est… », « Obtenir… »). | 18 |
| `repere_de_phase` | Valeur ou état qui caractérise une phase (hauteur, densité, âge, diamètre atteints) ; statut descriptif ou cible non tranché (DA-02). | 18 |
| `valeur_de_reference` | Valeur chiffrée de gestion (prélèvement, rotation, densité, diamètre recommandé…) écrite par la source. | 53 |
| `recommandation` | Conseil de gestion non chiffré ou formulé comme préférence (« Maintenir… », « Préserver… », « Privilégier… »). | 38 |
| `etape_itineraire` | Opération ou séquence d'opérations de l'itinéraire (« Réaliser… », « Effectuer… »). | 12 |
| `methode` | Manière de diagnostiquer, de choisir ou de conduire une opération ; critère de diagnostic. | 13 |
| `exigence_stationnelle` | Condition de station écrite comme exigence de l'essence ou de l'itinéraire. | 3 |
| `attention_risque` | Mise en garde : risque, effet indésirable, situation à éviter. | 5 |
| `consigne_execution` | Consigne pratique d'exécution (cloisonnements, désignation, saison, mise en terre…). | 14 |
| `definition` | Définition ou critère de distinction donné par la source (catégories, structures, contextes). | 14 |
| `contexte` | Phrase explicative ou de contexte, sans consigne. | 12 |
| `option` | Possibilité offerte par la source (« Possibilité de… », « ou se reporter à… »), sans préférence. | 20 |
| `rappel_reglementaire` | Mention par la source technique d'une obligation extérieure (texte réglementaire) : jamais transcrite depuis cette source ; à sourcer dans le texte réglementaire (DA-16). | 0 |

Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » reste une référence technique, jamais une obligation ni un seuil de conformité.

## 4. Dimensions d’entrée dont dépendent les références

Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.

| Dimension | Origine | Relevés PS | Disponibilité dans le modèle actuel | Étape qui la fournira |
| --- | --- | --- | --- | --- |
| `essence` (essence / groupe) | utilisateur | 27 | Référentiel provisoire ref.species (nomenclature DEV_PROVISIONAL) ; TAXREF et groupes sourcés à venir (5D-A3). | 5D-A3 |
| `stade_structure` (stade / structure) | utilisateur | 26 | Absent (aucun modèle de peuplement). | 5D-D |
| `densite` (densité) | utilisateur | 57 | N/ha calculable sur l’inventaire des Combes (4C). | 4C / 5D-D |
| `diametre_dg` (diamètre / Dg) | utilisateur | 33 | Dg non calculable sur les Combes (4C : aucune convention de classes validée). | 4C / 5D-D |
| `surface_terriere` (surface terrière) | utilisateur | 20 | G/ha non calculable sur les Combes (4C). | 4C / 5D-D |
| `hauteur_hdom` (hauteur / Hdom) | utilisateur | 22 | Non calculable : aucune hauteur relevée (4C). | 5D-D / 5D-F |
| `regeneration` (régénération) | utilisateur | 69 | Absent. | 5D-D / 5D-F |
| `qualite` (qualité) | utilisateur | 31 | Absent. | 5D-D / 5D-F |
| `etat_sanitaire` (état sanitaire) | utilisateur | 14 | Absent. | 5D-F |
| `station` (station) | utilisateur | 17 | Absent (aucun modèle de station). | 5D-C |
| `sol` (sol) | utilisateur | 16 | Absent. | 5D-C |
| `eau_hydromorphie` (eau / hydromorphie) | utilisateur | 1 | Absent. | 5D-C |
| `climat` (climat) | utilisateur | 12 | Absent. | 5D-C / 5D-E |
| `flore_indicatrice` (flore indicatrice) | utilisateur | 0 | Absent. | 5D-B |
| `pression_gibier` (pression du gibier) | utilisateur | 3 | Absent (pression pastorale rattachée provisoirement, DA-18). | 5D-F |
| `objectif` (objectif propriétaire / gestionnaire) | utilisateur | 21 | Absent (décision du gestionnaire ou choix du propriétaire, jamais déduit). | hors 5D-A |
| `intervention_precedente` (intervention précédente) | utilisateur | 32 | Absent (historique des coupes et travaux). | 5D-D / 5D-F |
| `age` (âge) | complémentaire, relevée dans les sources | 17 | Absent. | 5D-D |
| `volume` (volume) | complémentaire, relevée dans les sources | 0 | Non calculable : aucun tarif (4C). | 4C / 5D-D |
| `couvert_eclairement` (couvert / éclairement) | complémentaire, relevée dans les sources | 15 | Absent. | 5D-D / 5D-F |
| `vegetation_concurrente` (végétation concurrente) | complémentaire, relevée dans les sources | 15 | Absent. | 5D-B / 5D-F |
| `topographie` (topographie / érosion) | complémentaire, relevée dans les sources | 3 | Non qualifiée. | 5D-C |
| `materiel_vegetal` (matériel végétal (plants, provenances)) | complémentaire, relevée dans les sources | 24 | Absent. | 5D-E |
| `exploitation_desserte` (exploitation / cloisonnements / desserte) | complémentaire, relevée dans les sources | 15 | Absent. | 5D-F |
| `milieu_paysage` (milieu, biodiversité, paysage) | complémentaire, relevée dans les sources | 14 | Absent. | 5D-F |
| `saison` (saison d’intervention) | complémentaire, relevée dans les sources | 2 | Contexte d’exécution, pas une donnée de peuplement. | scénarios |
| `surface_unite` (surface (trouées, îlots, vides)) | complémentaire, relevée dans les sources | 3 | Géométries des unités disponibles ; surfaces de trouées, îlots, vides absentes. | 5D-F |

Sur 220 relevés, 11 ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois l’itinéraire et la phase connus, qui ne sont jamais déduits. 209 dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.

## 5. Ambiguïtés et divergences (aucune n’est résolue)

| Code | Intitulé | Description | Documents | Relevés |
| --- | --- | --- | --- | --- |
| DA-01 | Légende des pictogrammes absente | Les pictogrammes (hache, euro, oiseau, cerf, danger, globe-thermomètre, arbre-mouton…) ne sont légendés dans aucun des deux documents. Leur nom dans l'inventaire est une description visuelle, pas une catégorie de la source. | PS | 50 |
| DA-02 | Statut de la ligne « valeurs » | La ligne « valeurs » mêle des repères descriptifs de phase (hauteur, densité, âge atteints) et des cibles de gestion. La source ne dit pas si une densité « supérieure à » est un état constaté ou un minimum à maintenir. | PS | 62 |
| DA-07 | « Diamètre » non qualifié / « Diamètre moyen » | Certaines cellules écrivent « Diamètre » sans préciser (moyen, dominant, quadratique, d'exploitabilité). | PS | 1 |
| DA-08 | « diamètre d'exploitabilité » non défini | Notion utilisée sans définition ni mode de mesure ; aucune référence SRGS correspondante. | PS | 16 |
| DA-10 | Catégories de grosseur CNPF / SRGS | Bornes CNPF (7,5 / 17,5 / 27,5 / 47,5 / 67,5 cm) différentes de l'expression de la figure 14 du SRGS ; deux vocabulaires distincts, non fusionnés. | PS | 6 |

## 6. Pictogrammes

Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée (ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.

| Code | Description visuelle | Relevés |
| --- | --- | --- |
| `hache` | hache | 19 |
| `hache_euro` | hache et symbole euro (pictogramme unique) | 0 |
| `euro` | symbole euro | 5 |
| `oiseau` | oiseau (pic) | 22 |
| `cerf` | tête de cerf | 1 |
| `danger` | triangle de danger | 3 |
| `globe_thermometre` | globe terrestre et thermomètre | 9 |
| `arbre_mouton` | arbre et mouton | 1 |

## 7. Formulations de force relevées (telles qu’écrites)

Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).

| Formulation | Relevés |
| --- | --- |
| « doit » | 13 |
| « faut » | 3 |
| « nécessaires » | 3 |
| « nécessaire » | 2 |
| « doivent » | 2 |
| « impérativement » | 2 |
| « indispensables » | 1 |
| « indispensable » | 1 |

## 8. Mentions réglementaires dans les sources techniques


Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte réglementaire (lot distinct), jamais déduite d’un document CNPF.

## 9. Pertinence pour les Combes (sans évaluation)

- Aucun peuplement des Combes n’est rattaché à un itinéraire des pin sylvestre : ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.
- Les repères de phase (hauteur, diamètre, âge) dépendent de dimensions non calculables aujourd’hui (4C) : aucune phase n’est attribuée.
- Le choix entre les contextes A et B appartient au gestionnaire ; aucun critère d’affectation n’est déduit.

## 10. Vers 5D-A3 (aucune migration proposée ici)

- Inventaire documentaire seul (5D_A2TER_INVENTAIRE_LOT2.md) ; aucune proposition de schéma (5D-A3) avant ta relecture.
- Vocabulaire hérité de l’inventaire 5D-A2 ; ambiguïtés propres numérotées à partir de DA-42 (suite du lot 1).

Registre détaillé des 220 relevés : `5D_A2TER_PIN_SYLVESTRE_REGISTRE.md`.
