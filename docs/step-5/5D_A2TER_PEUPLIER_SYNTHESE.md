# Étape 5D-A2 ter — Inventaire des références CNPF : peuplier

Date : 2026-12-09. Document généré par `tooling/corpus/inventory_5da.py render` depuis `sources/corpus/inventory/fr-cnpf-peuplier-2020.inventory.json` — ne pas modifier à la main.

**Inventaire documentaire. Aucune règle, aucune recommandation, aucun seuil n'est transcrit en base ; rien n'est ACTIVE ni validé.**

- Clés d'inventaire provisoires (DOC.ITINÉRAIRE.PAGE.LIGNE.COLONNE…), jamais des identifiants métier ; D = page Description, R = page Recommandations ; A / B = sous-lignes de contexte ou d'itinéraire quand la fiche en présente deux, AB = cellule commune.
- Extraits exacts de la couche texte du PDF (≤ 300 caractères) ; « […] » sépare des morceaux consécutifs coupés par la mise en page ou une puce de liste, sans mot omis sauf mention contraire. Vérification : pdftotext -bbox, mots dont le centre est dans bbox (points PDF, origine en haut à gauche).
- repeat_of : même énoncé ou variante rédactionnelle d'un énoncé déjà relevé ; chaque relevé garde son propre extrait. L'égalité exacte est calculée par le contrôle.
- Les extraits reproduisent l'essentiel du texte des fiches : ce fichier reste privé (dépôt et ZIP non publics), comme le PDF (data/, hors ZIP).

## 1. Documents

| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |
| --- | --- | --- | --- | --- | --- | --- |
| PE | `fr-cnpf-peuplier-2020` | `cnpf-peuplier-2020` | 2 | Lot Peuplier | Populus sp. | 72 |

Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : manifeste `sources/corpus/lots/fr-cnpf-peuplier-2020.json`.

## 2. Itinéraires tels qu’écrits

| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| PE | I1 | 1-2 | Populus sp. | en futaie régulière | France entière | Installation → Éducation → Maturation → Récolte | 72 | 28 |

- PE.I1 : Trois contextes (A : conditions productives ; B : moyennement productives ; C : faiblement productives) : sous-lignes A / B / C des âges (DA-35) ; le choix appartient au gestionnaire. Circonférences de passage de phase (DA-43).

## 3. Classes de relevé

| Classe | Définition | PE |
| --- | --- | --- |
| `objectif` | But d'une phase ou de l'itinéraire, tel qu'écrit (« L'objectif est… », « Obtenir… »). | 4 |
| `repere_de_phase` | Valeur ou état qui caractérise une phase (hauteur, densité, âge, diamètre atteints) ; statut descriptif ou cible non tranché (DA-02). | 25 |
| `valeur_de_reference` | Valeur chiffrée de gestion (prélèvement, rotation, densité, diamètre recommandé…) écrite par la source. | 0 |
| `recommandation` | Conseil de gestion non chiffré ou formulé comme préférence (« Maintenir… », « Préserver… », « Privilégier… »). | 14 |
| `etape_itineraire` | Opération ou séquence d'opérations de l'itinéraire (« Réaliser… », « Effectuer… »). | 0 |
| `methode` | Manière de diagnostiquer, de choisir ou de conduire une opération ; critère de diagnostic. | 5 |
| `exigence_stationnelle` | Condition de station écrite comme exigence de l'essence ou de l'itinéraire. | 0 |
| `attention_risque` | Mise en garde : risque, effet indésirable, situation à éviter. | 5 |
| `consigne_execution` | Consigne pratique d'exécution (cloisonnements, désignation, saison, mise en terre…). | 12 |
| `definition` | Définition ou critère de distinction donné par la source (catégories, structures, contextes). | 4 |
| `contexte` | Phrase explicative ou de contexte, sans consigne. | 1 |
| `option` | Possibilité offerte par la source (« Possibilité de… », « ou se reporter à… »), sans préférence. | 0 |
| `rappel_reglementaire` | Mention par la source technique d'une obligation extérieure (texte réglementaire) : jamais transcrite depuis cette source ; à sourcer dans le texte réglementaire (DA-16). | 2 |

Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » reste une référence technique, jamais une obligation ni un seuil de conformité.

## 4. Dimensions d’entrée dont dépendent les références

Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.

| Dimension | Origine | Relevés PE | Disponibilité dans le modèle actuel | Étape qui la fournira |
| --- | --- | --- | --- | --- |
| `essence` (essence / groupe) | utilisateur | 2 | Référentiel provisoire ref.species (nomenclature DEV_PROVISIONAL) ; TAXREF et groupes sourcés à venir (5D-A3). | 5D-A3 |
| `stade_structure` (stade / structure) | utilisateur | 1 | Absent (aucun modèle de peuplement). | 5D-D |
| `densite` (densité) | utilisateur | 1 | N/ha calculable sur l’inventaire des Combes (4C). | 4C / 5D-D |
| `diametre_dg` (diamètre / Dg) | utilisateur | 13 | Dg non calculable sur les Combes (4C : aucune convention de classes validée). | 4C / 5D-D |
| `surface_terriere` (surface terrière) | utilisateur | 0 | G/ha non calculable sur les Combes (4C). | 4C / 5D-D |
| `hauteur_hdom` (hauteur / Hdom) | utilisateur | 0 | Non calculable : aucune hauteur relevée (4C). | 5D-D / 5D-F |
| `regeneration` (régénération) | utilisateur | 4 | Absent. | 5D-D / 5D-F |
| `qualite` (qualité) | utilisateur | 7 | Absent. | 5D-D / 5D-F |
| `etat_sanitaire` (état sanitaire) | utilisateur | 2 | Absent. | 5D-F |
| `station` (station) | utilisateur | 5 | Absent (aucun modèle de station). | 5D-C |
| `sol` (sol) | utilisateur | 5 | Absent. | 5D-C |
| `eau_hydromorphie` (eau / hydromorphie) | utilisateur | 6 | Absent. | 5D-C |
| `climat` (climat) | utilisateur | 3 | Absent. | 5D-C / 5D-E |
| `flore_indicatrice` (flore indicatrice) | utilisateur | 0 | Absent. | 5D-B |
| `pression_gibier` (pression du gibier) | utilisateur | 1 | Absent (pression pastorale rattachée provisoirement, DA-18). | 5D-F |
| `objectif` (objectif propriétaire / gestionnaire) | utilisateur | 8 | Absent (décision du gestionnaire ou choix du propriétaire, jamais déduit). | hors 5D-A |
| `intervention_precedente` (intervention précédente) | utilisateur | 0 | Absent (historique des coupes et travaux). | 5D-D / 5D-F |
| `age` (âge) | complémentaire, relevée dans les sources | 12 | Absent. | 5D-D |
| `volume` (volume) | complémentaire, relevée dans les sources | 4 | Non calculable : aucun tarif (4C). | 4C / 5D-D |
| `couvert_eclairement` (couvert / éclairement) | complémentaire, relevée dans les sources | 0 | Absent. | 5D-D / 5D-F |
| `vegetation_concurrente` (végétation concurrente) | complémentaire, relevée dans les sources | 11 | Absent. | 5D-B / 5D-F |
| `topographie` (topographie / érosion) | complémentaire, relevée dans les sources | 0 | Non qualifiée. | 5D-C |
| `materiel_vegetal` (matériel végétal (plants, provenances)) | complémentaire, relevée dans les sources | 11 | Absent. | 5D-E |
| `exploitation_desserte` (exploitation / cloisonnements / desserte) | complémentaire, relevée dans les sources | 5 | Absent. | 5D-F |
| `milieu_paysage` (milieu, biodiversité, paysage) | complémentaire, relevée dans les sources | 5 | Absent. | 5D-F |
| `saison` (saison d’intervention) | complémentaire, relevée dans les sources | 5 | Contexte d’exécution, pas une donnée de peuplement. | scénarios |
| `surface_unite` (surface (trouées, îlots, vides)) | complémentaire, relevée dans les sources | 1 | Géométries des unités disponibles ; surfaces de trouées, îlots, vides absentes. | 5D-F |

Sur 72 relevés, 0 ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois l’itinéraire et la phase connus, qui ne sont jamais déduits. 72 dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.

## 5. Ambiguïtés et divergences (aucune n’est résolue)

| Code | Intitulé | Description | Documents | Relevés |
| --- | --- | --- | --- | --- |
| DA-01 | Légende des pictogrammes absente | Les pictogrammes (hache, euro, oiseau, cerf, danger, globe-thermomètre, arbre-mouton…) ne sont légendés dans aucun des deux documents. Leur nom dans l'inventaire est une description visuelle, pas une catégorie de la source. | PE | 16 |
| DA-02 | Statut de la ligne « valeurs » | La ligne « valeurs » mêle des repères descriptifs de phase (hauteur, densité, âge atteints) et des cibles de gestion. La source ne dit pas si une densité « supérieure à » est un état constaté ou un minimum à maintenir. | PE | 18 |
| DA-08 | « diamètre d'exploitabilité » non défini | Notion utilisée sans définition ni mode de mesure ; aucune référence SRGS correspondante. | PE | 1 |
| DA-16 | Obligation légale citée par un document technique | Le document mentionne une obligation de reconstitution (arrêté préfectoral/départemental) : elle relève d'un texte réglementaire à sourcer, pas de ce document. | PE | 2 |
| DA-35 | Contextes A / B définis par la seule « station moyenne » / « station productive » | Le cèdre (et d'autres guides) distingue deux contextes par un seul qualificatif de station (« station moyenne », « station productive ») sans critère mesurable (hauteur dominante à un âge, réserve utile…) : l'affectation d'un peuplement à A ou B n'est pas définie par le document. Peuplier : trois contextes A / B / C (« Conditions productives », « moyennement productives », « faiblement productives »), avec « Condition = station (climat) x cultivar x entretiens », sans critère mesurable. | PE | 19 |
| DA-43 | Peuplier I1 : circonférences de passage de phase placées sur la seule sous-ligne B | Dans la ligne « valeurs » de la p. 1, les encadrés « Circonférence à 1,30 m égale à 30 / 60 / 130 cm » sont imprimés entre deux phases, dans la sous-ligne B, alors que les âges sont donnés pour A, B et C ; en p. 2 ils occupent une ligne « valeurs » sans contexte. Le document ne dit pas s'ils valent pour les trois contextes : relevés « A + B + C », sans trancher. | PE | 6 |

## 6. Pictogrammes

Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée (ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.

| Code | Description visuelle | Relevés |
| --- | --- | --- |
| `hache` | hache | 4 |
| `hache_euro` | hache et symbole euro (pictogramme unique) | 0 |
| `euro` | symbole euro | 5 |
| `oiseau` | oiseau (pic) | 4 |
| `cerf` | tête de cerf | 0 |
| `danger` | triangle de danger | 2 |
| `globe_thermometre` | globe terrestre et thermomètre | 2 |
| `arbre_mouton` | arbre et mouton | 0 |

## 7. Formulations de force relevées (telles qu’écrites)

Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).

| Formulation | Relevés |
| --- | --- |
| « doivent » | 3 |
| « nécessaires » | 2 |
| « doit » | 2 |
| « obligatoire » | 1 |

## 8. Mentions réglementaires dans les sources techniques

- `PE.I1.R.ATT.INS.6` (p. 2) — Réglementations non citées.
- `PE.I1.R.ATT.INS.7` (p. 2) — Distances non chiffrées.

Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte réglementaire (lot distinct), jamais déduite d’un document CNPF.

## 9. Pertinence pour les Combes (sans évaluation)

- Aucun peuplement des Combes n’est rattaché à l’itinéraire du peuplier : ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.
- Les repères de phase (âge, circonférence) dépendent de dimensions non calculables aujourd’hui (4C) : aucune phase n’est attribuée.
- Le choix entre les contextes A, B et C appartient au gestionnaire ; aucun critère d’affectation n’est déduit.

## 10. Vers 5D-A3 (aucune migration proposée ici)

- Inventaire documentaire seul (5D_A2TER_INVENTAIRE_LOT3.md) ; aucune proposition de schéma (5D-A3) avant ta relecture.
- Vocabulaire hérité de l’inventaire 5D-A2 ; ambiguïtés propres numérotées à partir de DA-43 (suite du lot 2).

Registre détaillé des 72 relevés : `5D_A2TER_PEUPLIER_REGISTRE.md`.
