# Étape 5D-A2 bis — Inventaire des références CNPF : hêtre

Date : 2026-12-08. Document généré par `tooling/corpus/inventory_5da.py render` depuis `sources/corpus/inventory/fr-cnpf-hetre-2020.inventory.json` — ne pas modifier à la main.

**Inventaire documentaire (en cours, par fiches). Aucune règle, aucune recommandation, aucun seuil n'est transcrit en base ; rien n'est ACTIVE ni validé.**

- Clés d'inventaire provisoires (DOC.ITINÉRAIRE.PAGE.LIGNE.COLONNE…), jamais des identifiants métier ; D = page Description, R = page Recommandations ; A / B = sous-lignes « Itinéraire A » / « Itinéraire B » quand la fiche en présente deux, AB = cellule commune.
- Extraits exacts de la couche texte du PDF (≤ 300 caractères) ; « […] » sépare des morceaux consécutifs coupés par la mise en page ou une puce de liste, sans mot omis sauf mention contraire. Vérification : pdftotext -bbox, mots dont le centre est dans bbox (points PDF, origine en haut à gauche).
- repeat_of : même énoncé ou variante rédactionnelle d'un énoncé déjà relevé ; chaque relevé garde son propre extrait. L'égalité exacte est calculée par le contrôle.
- Les extraits reproduisent l'essentiel du texte des fiches : ce fichier reste privé (dépôt et ZIP non publics), comme le PDF (data/, hors ZIP).

## 1. Documents

| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |
| --- | --- | --- | --- | --- | --- | --- |
| HE | `fr-cnpf-hetre-2020` | `cnpf-hetre-2020` | 34 | Lot Hêtre | Fagus sylvatica | 205 |

**Inventaire partiel** : HE, 8 pages sur 34 inventoriées ; pages 9 à 34 non encore inventoriées (aucun relevé, aucune conclusion).

Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : manifeste `sources/corpus/lots/fr-cnpf-hetre-2020.json`.

## 2. Itinéraires tels qu’écrits

| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| HE | I1 | 1-2 | Fagus sylvatica | en futaie régulière | France hors zone méditerranéenne | Installation → Éducation → Amélioration → Récolte et renouvellement | 87 | 68 |
| HE | I1M | 3-4 | Fagus sylvatica | en futaie régulière | en zone méditerranéenne et sud des Alpes | Installation → Éducation → Amélioration → Récolte | 50 | 29 |
| HE | I2 | 5-6 | Fagus sylvatica | Futaie régulière vers futaie irrégulière | France entière | Futaie régulière → Conversion → Futaie irrégulière | 31 | 13 |
| HE | I2M | 7-8 | Fagus sylvatica | de la futaie régulière vers la futaie irrégulière | en zone méditerranéenne et sud des Alpes | Futaie régulière → Irrégularisation → Futaie irrégulière | 37 | 16 |

- HE.I1 : Deux itinéraires dans la même fiche (« Itinéraire A », « Itinéraire B ») : sous-lignes A / B des valeurs ; le choix appartient au gestionnaire. Territoire hors référentiel COG (voir DA-09 de 5D-A2), non rattaché.
- HE.I1M : Deux contextes (A : station riche ; B : stations moyennes et pauvres), définis par la hauteur dominante à 50 ans (DA-17). Intitulé « Itinéraires techniques du » en p. 4 (« de » en p. 3).
- HE.I2M : Phase centrale « Irrégularisation » en p. 7 et « Conversion » en p. 8 (DA-29).

## 3. Classes de relevé

| Classe | Définition | HE |
| --- | --- | --- |
| `objectif` | But d'une phase ou de l'itinéraire, tel qu'écrit (« L'objectif est… », « Obtenir… »). | 14 |
| `repere_de_phase` | Valeur ou état qui caractérise une phase (hauteur, densité, âge, diamètre atteints) ; statut descriptif ou cible non tranché (DA-02). | 36 |
| `valeur_de_reference` | Valeur chiffrée de gestion (prélèvement, rotation, densité, diamètre recommandé…) écrite par la source. | 28 |
| `recommandation` | Conseil de gestion non chiffré ou formulé comme préférence (« Maintenir… », « Préserver… », « Privilégier… »). | 26 |
| `etape_itineraire` | Opération ou séquence d'opérations de l'itinéraire (« Réaliser… », « Effectuer… »). | 38 |
| `methode` | Manière de diagnostiquer, de choisir ou de conduire une opération ; critère de diagnostic. | 14 |
| `exigence_stationnelle` | Condition de station écrite comme exigence de l'essence ou de l'itinéraire. | 0 |
| `attention_risque` | Mise en garde : risque, effet indésirable, situation à éviter. | 9 |
| `consigne_execution` | Consigne pratique d'exécution (cloisonnements, désignation, saison, mise en terre…). | 7 |
| `definition` | Définition ou critère de distinction donné par la source (catégories, structures, contextes). | 21 |
| `contexte` | Phrase explicative ou de contexte, sans consigne. | 8 |
| `option` | Possibilité offerte par la source (« Possibilité de… », « ou se reporter à… »), sans préférence. | 4 |
| `rappel_reglementaire` | Mention par la source technique d'une obligation extérieure (texte réglementaire) : jamais transcrite depuis cette source ; à sourcer dans le texte réglementaire (DA-16). | 0 |

Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » reste une référence technique, jamais une obligation ni un seuil de conformité.

## 4. Dimensions d’entrée dont dépendent les références

Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.

| Dimension | Origine | Relevés HE | Disponibilité dans le modèle actuel | Étape qui la fournira |
| --- | --- | --- | --- | --- |
| `essence` (essence / groupe) | utilisateur | 27 | Référentiel provisoire ref.species (nomenclature DEV_PROVISIONAL) ; TAXREF et groupes sourcés à venir (5D-A3). | 5D-A3 |
| `stade_structure` (stade / structure) | utilisateur | 45 | Absent (aucun modèle de peuplement). | 5D-D |
| `densite` (densité) | utilisateur | 31 | N/ha calculable sur l’inventaire des Combes (4C). | 4C / 5D-D |
| `diametre_dg` (diamètre / Dg) | utilisateur | 50 | Dg non calculable sur les Combes (4C : aucune convention de classes validée). | 4C / 5D-D |
| `surface_terriere` (surface terrière) | utilisateur | 14 | G/ha non calculable sur les Combes (4C). | 4C / 5D-D |
| `hauteur_hdom` (hauteur / Hdom) | utilisateur | 22 | Non calculable : aucune hauteur relevée (4C). | 5D-D / 5D-F |
| `regeneration` (régénération) | utilisateur | 43 | Absent. | 5D-D / 5D-F |
| `qualite` (qualité) | utilisateur | 49 | Absent. | 5D-D / 5D-F |
| `etat_sanitaire` (état sanitaire) | utilisateur | 10 | Absent. | 5D-F |
| `station` (station) | utilisateur | 19 | Absent (aucun modèle de station). | 5D-C |
| `sol` (sol) | utilisateur | 4 | Absent. | 5D-C |
| `eau_hydromorphie` (eau / hydromorphie) | utilisateur | 0 | Absent. | 5D-C |
| `climat` (climat) | utilisateur | 4 | Absent. | 5D-C / 5D-E |
| `flore_indicatrice` (flore indicatrice) | utilisateur | 0 | Absent. | 5D-B |
| `pression_gibier` (pression du gibier) | utilisateur | 5 | Absent (pression pastorale rattachée provisoirement, DA-18). | 5D-F |
| `objectif` (objectif propriétaire / gestionnaire) | utilisateur | 15 | Absent (décision du gestionnaire ou choix du propriétaire, jamais déduit). | hors 5D-A |
| `intervention_precedente` (intervention précédente) | utilisateur | 35 | Absent (historique des coupes et travaux). | 5D-D / 5D-F |
| `age` (âge) | complémentaire, relevée dans les sources | 25 | Absent. | 5D-D |
| `volume` (volume) | complémentaire, relevée dans les sources | 6 | Non calculable : aucun tarif (4C). | 4C / 5D-D |
| `couvert_eclairement` (couvert / éclairement) | complémentaire, relevée dans les sources | 12 | Absent. | 5D-D / 5D-F |
| `vegetation_concurrente` (végétation concurrente) | complémentaire, relevée dans les sources | 10 | Absent. | 5D-B / 5D-F |
| `topographie` (topographie / érosion) | complémentaire, relevée dans les sources | 2 | Non qualifiée. | 5D-C |
| `materiel_vegetal` (matériel végétal (plants, provenances)) | complémentaire, relevée dans les sources | 0 | Absent. | 5D-E |
| `exploitation_desserte` (exploitation / cloisonnements / desserte) | complémentaire, relevée dans les sources | 12 | Absent. | 5D-F |
| `milieu_paysage` (milieu, biodiversité, paysage) | complémentaire, relevée dans les sources | 12 | Absent. | 5D-F |
| `saison` (saison d’intervention) | complémentaire, relevée dans les sources | 0 | Contexte d’exécution, pas une donnée de peuplement. | scénarios |
| `surface_unite` (surface (trouées, îlots, vides)) | complémentaire, relevée dans les sources | 7 | Géométries des unités disponibles ; surfaces de trouées, îlots, vides absentes. | 5D-F |

Sur 205 relevés, 5 ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois l’itinéraire et la phase connus, qui ne sont jamais déduits. 200 dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.

## 5. Ambiguïtés et divergences (aucune n’est résolue)

| Code | Intitulé | Description | Documents | Relevés |
| --- | --- | --- | --- | --- |
| DA-01 | Légende des pictogrammes absente | Les pictogrammes (hache, euro, oiseau, cerf, danger, globe-thermomètre, arbre-mouton…) ne sont légendés dans aucun des deux documents. Leur nom dans l'inventaire est une description visuelle, pas une catégorie de la source. | HE | 43 |
| DA-02 | Statut de la ligne « valeurs » | La ligne « valeurs » mêle des repères descriptifs de phase (hauteur, densité, âge atteints) et des cibles de gestion. La source ne dit pas si une densité « supérieure à » est un état constaté ou un minimum à maintenir. | HE | 52 |
| DA-07 | « Diamètre » non qualifié / « Diamètre moyen » | Certaines cellules écrivent « Diamètre » sans préciser (moyen, dominant, quadratique, d'exploitabilité). | HE | 6 |
| DA-08 | « diamètre d'exploitabilité » non défini | Notion utilisée sans définition ni mode de mesure ; aucune référence SRGS correspondante. | HE | 18 |
| DA-09 | Territoires hors référentiel | « zone méditerranéenne » et « France hors zone méditerranéenne » ne correspondent à aucun territoire du référentiel (COG) ; aucune limite n'est donnée par la source. | HE | 2 |
| DA-10 | Catégories de grosseur CNPF / SRGS | Bornes CNPF (7,5 / 17,5 / 27,5 / 47,5 / 67,5 cm) différentes de l'expression de la figure 14 du SRGS ; deux vocabulaires distincts, non fusionnés. | HE | 19 |
| DA-17 | Contextes méditerranéens A/B | Contextes définis par la hauteur dominante à 50 ans (classes de fertilité) : descripteur station × peuplement non disponible dans le modèle actuel. | HE | 14 |
| DA-18 | Pression pastorale | La pression du bétail (pastoralisme) n'est pas une dimension de la liste ; rattachée provisoirement à « pression_gibier ». | HE | 2 |
| DA-19 | Renvois vers des fiches absentes | Renvois écrits vers des fiches qui ne figurent pas dans le document fourni (ex. « I2M_CB »). | HE | 1 |
| DA-26 | « Diamètre optimal » non défini | La fiche écrit « diamètre optimal » sans le définir ni dire s'il se confond avec le diamètre d'exploitabilité (DA-08). | HE | 2 |
| DA-27 | Hêtre I1M : dépressage à réaliser / « non recommandé » | Les Objectifs (Éducation, p. 3) prévoient un dépressage réservé aux stations riches et aux régénérations denses, et la page Recommandations (p. 4) un dépressage localisé entre 6 et 8 m ; la ligne « valeurs » des deux pages écrit « Dépressage non recommandé ». | HE | 5 |
| DA-28 | Hêtre I1M : hauteur en Installation inférieure / supérieure à 3 m | La même cellule (Installation, contextes A et B) écrit « Hauteur inférieure à 3 m » en p. 3 et « Hauteur supérieure à 3 m » en p. 4. | HE | 2 |
| DA-29 | Hêtre I2M : phase « Irrégularisation » / « Conversion » | La colonne centrale de la fiche I2M s'intitule « Irrégularisation » en p. 7 (Description) et « Conversion » en p. 8 (Recommandations de gestion) ; les deux pages décrivent la même phase. | HE | 2 |

## 6. Pictogrammes

Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée (ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.

| Code | Description visuelle | Relevés |
| --- | --- | --- |
| `hache` | hache | 21 |
| `hache_euro` | hache et symbole euro (pictogramme unique) | 1 |
| `euro` | symbole euro | 3 |
| `oiseau` | oiseau (pic) | 13 |
| `cerf` | tête de cerf | 1 |
| `danger` | triangle de danger | 2 |
| `globe_thermometre` | globe terrestre et thermomètre | 5 |
| `arbre_mouton` | arbre et mouton | 2 |

## 7. Formulations de force relevées (telles qu’écrites)

Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).

| Formulation | Relevés |
| --- | --- |
| « doit » | 4 |
| « exigeantes » | 2 |
| « doivent » | 2 |
| « possible » | 1 |
| « il est possible » | 1 |
| « Il est possible » | 1 |

## 8. Mentions réglementaires dans les sources techniques


Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte réglementaire (lot distinct), jamais déduite d’un document CNPF.

## 9. Pertinence pour les Combes (sans évaluation)

- Aucun peuplement des Combes n’est rattaché à un itinéraire du hêtre : ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.
- Les repères de phase (hauteur, diamètre, âge) dépendent de dimensions non calculables aujourd’hui (4C) : aucune phase n’est attribuée.
- Le choix entre les itinéraires A et B d’une même fiche appartient au gestionnaire ; aucun critère d’affectation n’est déduit.

## 10. Vers 5D-A3 (aucune migration proposée ici)

- Inventaire en cours, fiche par fiche (5D_A2BIS_INVENTAIRE_HETRE.md) ; aucune proposition de schéma (5D-A3) avant ta relecture.
- Vocabulaire (classes, dimensions, pictogrammes) hérité de l’inventaire 5D-A2 ; ambiguïtés propres au hêtre numérotées à partir de DA-26.

Registre détaillé des 205 relevés : `5D_A2BIS_HETRE_REGISTRE.md`.
