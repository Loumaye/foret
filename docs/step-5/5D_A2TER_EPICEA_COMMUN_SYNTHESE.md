# Étape 5D-A2 ter — Inventaire des références CNPF : épicéa commun

Date : 2026-12-09. Document généré par `tooling/corpus/inventory_5da.py render` depuis `sources/corpus/inventory/fr-cnpf-epicea-commun-2020.inventory.json` — ne pas modifier à la main.

**Inventaire documentaire. Aucune règle, aucune recommandation, aucun seuil n'est transcrit en base ; rien n'est ACTIVE ni validé.**

- Clés d'inventaire provisoires (DOC.ITINÉRAIRE.PAGE.LIGNE.COLONNE…), jamais des identifiants métier ; D = page Description, R = page Recommandations ; A / B = sous-lignes de contexte ou d'itinéraire quand la fiche en présente deux, AB = cellule commune.
- Extraits exacts de la couche texte du PDF (≤ 300 caractères) ; « […] » sépare des morceaux consécutifs coupés par la mise en page ou une puce de liste, sans mot omis sauf mention contraire. Vérification : pdftotext -bbox, mots dont le centre est dans bbox (points PDF, origine en haut à gauche).
- repeat_of : même énoncé ou variante rédactionnelle d'un énoncé déjà relevé ; chaque relevé garde son propre extrait. L'égalité exacte est calculée par le contrôle.
- Les extraits reproduisent l'essentiel du texte des fiches : ce fichier reste privé (dépôt et ZIP non publics), comme le PDF (data/, hors ZIP).

## 1. Documents

| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |
| --- | --- | --- | --- | --- | --- | --- |
| EC | `fr-cnpf-epicea-commun-2020` | `cnpf-epicea-commun-2020` | 6 | Lot Épicéa commun | Picea abies | 151 |

Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : manifeste `sources/corpus/lots/fr-cnpf-epicea-commun-2020.json`.

## 2. Itinéraires tels qu’écrits

| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| EC | I1 | 1-2 | Picea abies | en futaie régulière | France entière | Installation → Éducation → Amélioration → Récolte et renouvellement | 60 | 41 |
| EC | I2 | 3-4 | Picea abies | de la futaie régulière vers la futaie irrégulière | France entière | Futaie régulière → Conversion → Futaie irrégulière | 41 | 18 |
| EC | I3 | 5-6 | Picea abies | en futaie irrégulière | France entière | Un peuplement d’allure → Par des coupes → Et des travaux → Tendre vers un équilibre | 50 | 16 |

- EC.I1 : Facteur d’élancement défini en note de bas de page (p. 1).
- EC.I2 : Conversion de la futaie régulière vers la futaie irrégulière ; en p. 4, la colonne Conversion est organisée par âge du peuplement de départ. Surface terrière visée en futaie irrégulière différente entre p. 3 et p. 4 (DA-53).
- EC.I3 : Colonnes intitulées sur deux lignes : « Un peuplement d’allure / constante », « Par des coupes / jardinatoires » (repères 3 et 4 des dessins), « Et des travaux / jardinatoires » (repères 1 et 2), « Tendre vers un équilibre » ; chaque colonne est nommée par sa première ligne. Ce ne sont pas des phases successives. Valeurs écrites sur toute la largeur du tableau. Surface terrière visée différente entre p. 5 et p. 6 (DA-53).

## 3. Classes de relevé

| Classe | Définition | EC |
| --- | --- | --- |
| `objectif` | But d'une phase ou de l'itinéraire, tel qu'écrit (« L'objectif est… », « Obtenir… »). | 13 |
| `repere_de_phase` | Valeur ou état qui caractérise une phase (hauteur, densité, âge, diamètre atteints) ; statut descriptif ou cible non tranché (DA-02). | 23 |
| `valeur_de_reference` | Valeur chiffrée de gestion (prélèvement, rotation, densité, diamètre recommandé…) écrite par la source. | 19 |
| `recommandation` | Conseil de gestion non chiffré ou formulé comme préférence (« Maintenir… », « Préserver… », « Privilégier… »). | 25 |
| `etape_itineraire` | Opération ou séquence d'opérations de l'itinéraire (« Réaliser… », « Effectuer… »). | 0 |
| `methode` | Manière de diagnostiquer, de choisir ou de conduire une opération ; critère de diagnostic. | 25 |
| `exigence_stationnelle` | Condition de station écrite comme exigence de l'essence ou de l'itinéraire. | 1 |
| `attention_risque` | Mise en garde : risque, effet indésirable, situation à éviter. | 6 |
| `consigne_execution` | Consigne pratique d'exécution (cloisonnements, désignation, saison, mise en terre…). | 6 |
| `definition` | Définition ou critère de distinction donné par la source (catégories, structures, contextes). | 14 |
| `contexte` | Phrase explicative ou de contexte, sans consigne. | 13 |
| `option` | Possibilité offerte par la source (« Possibilité de… », « ou se reporter à… »), sans préférence. | 6 |
| `rappel_reglementaire` | Mention par la source technique d'une obligation extérieure (texte réglementaire) : jamais transcrite depuis cette source ; à sourcer dans le texte réglementaire (DA-16). | 0 |

Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » reste une référence technique, jamais une obligation ni un seuil de conformité.

## 4. Dimensions d’entrée dont dépendent les références

Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.

| Dimension | Origine | Relevés EC | Disponibilité dans le modèle actuel | Étape qui la fournira |
| --- | --- | --- | --- | --- |
| `essence` (essence / groupe) | utilisateur | 18 | Référentiel provisoire ref.species (nomenclature DEV_PROVISIONAL) ; TAXREF et groupes sourcés à venir (5D-A3). | 5D-A3 |
| `stade_structure` (stade / structure) | utilisateur | 20 | Absent (aucun modèle de peuplement). | 5D-D |
| `densite` (densité) | utilisateur | 15 | N/ha calculable sur l’inventaire des Combes (4C). | 4C / 5D-D |
| `diametre_dg` (diamètre / Dg) | utilisateur | 34 | Dg non calculable sur les Combes (4C : aucune convention de classes validée). | 4C / 5D-D |
| `surface_terriere` (surface terrière) | utilisateur | 14 | G/ha non calculable sur les Combes (4C). | 4C / 5D-D |
| `hauteur_hdom` (hauteur / Hdom) | utilisateur | 13 | Non calculable : aucune hauteur relevée (4C). | 5D-D / 5D-F |
| `regeneration` (régénération) | utilisateur | 30 | Absent. | 5D-D / 5D-F |
| `qualite` (qualité) | utilisateur | 32 | Absent. | 5D-D / 5D-F |
| `etat_sanitaire` (état sanitaire) | utilisateur | 9 | Absent. | 5D-F |
| `station` (station) | utilisateur | 14 | Absent (aucun modèle de station). | 5D-C |
| `sol` (sol) | utilisateur | 5 | Absent. | 5D-C |
| `eau_hydromorphie` (eau / hydromorphie) | utilisateur | 0 | Absent. | 5D-C |
| `climat` (climat) | utilisateur | 15 | Absent. | 5D-C / 5D-E |
| `flore_indicatrice` (flore indicatrice) | utilisateur | 1 | Absent. | 5D-B |
| `pression_gibier` (pression du gibier) | utilisateur | 3 | Absent (pression pastorale rattachée provisoirement, DA-18). | 5D-F |
| `objectif` (objectif propriétaire / gestionnaire) | utilisateur | 4 | Absent (décision du gestionnaire ou choix du propriétaire, jamais déduit). | hors 5D-A |
| `intervention_precedente` (intervention précédente) | utilisateur | 30 | Absent (historique des coupes et travaux). | 5D-D / 5D-F |
| `age` (âge) | complémentaire, relevée dans les sources | 14 | Absent. | 5D-D |
| `volume` (volume) | complémentaire, relevée dans les sources | 7 | Non calculable : aucun tarif (4C). | 4C / 5D-D |
| `couvert_eclairement` (couvert / éclairement) | complémentaire, relevée dans les sources | 14 | Absent. | 5D-D / 5D-F |
| `vegetation_concurrente` (végétation concurrente) | complémentaire, relevée dans les sources | 8 | Absent. | 5D-B / 5D-F |
| `topographie` (topographie / érosion) | complémentaire, relevée dans les sources | 4 | Non qualifiée. | 5D-C |
| `materiel_vegetal` (matériel végétal (plants, provenances)) | complémentaire, relevée dans les sources | 6 | Absent. | 5D-E |
| `exploitation_desserte` (exploitation / cloisonnements / desserte) | complémentaire, relevée dans les sources | 5 | Absent. | 5D-F |
| `milieu_paysage` (milieu, biodiversité, paysage) | complémentaire, relevée dans les sources | 9 | Absent. | 5D-F |
| `saison` (saison d’intervention) | complémentaire, relevée dans les sources | 0 | Contexte d’exécution, pas une donnée de peuplement. | scénarios |
| `surface_unite` (surface (trouées, îlots, vides)) | complémentaire, relevée dans les sources | 2 | Géométries des unités disponibles ; surfaces de trouées, îlots, vides absentes. | 5D-F |

Sur 151 relevés, 7 ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois l’itinéraire et la phase connus, qui ne sont jamais déduits. 144 dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.

## 5. Ambiguïtés et divergences (aucune n’est résolue)

| Code | Intitulé | Description | Documents | Relevés |
| --- | --- | --- | --- | --- |
| DA-01 | Légende des pictogrammes absente | Les pictogrammes (hache, euro, oiseau, cerf, danger, globe-thermomètre, arbre-mouton…) ne sont légendés dans aucun des deux documents. Leur nom dans l'inventaire est une description visuelle, pas une catégorie de la source. | EC | 30 |
| DA-02 | Statut de la ligne « valeurs » | La ligne « valeurs » mêle des repères descriptifs de phase (hauteur, densité, âge atteints) et des cibles de gestion. La source ne dit pas si une densité « supérieure à » est un état constaté ou un minimum à maintenir. | EC | 38 |
| DA-07 | « Diamètre » non qualifié / « Diamètre moyen » | Certaines cellules écrivent « Diamètre » sans préciser (moyen, dominant, quadratique, d'exploitabilité). | EC | 4 |
| DA-08 | « diamètre d'exploitabilité » non défini | Notion utilisée sans définition ni mode de mesure ; aucune référence SRGS correspondante. | EC | 9 |
| DA-10 | Catégories de grosseur CNPF / SRGS | Bornes CNPF (7,5 / 17,5 / 27,5 / 47,5 / 67,5 cm) différentes de l'expression de la figure 14 du SRGS ; deux vocabulaires distincts, non fusionnés. | EC | 13 |
| DA-19 | Renvois vers des fiches absentes | Renvois écrits vers des fiches qui ne figurent pas dans le document fourni (ex. « I2M_CB »). | EC | 1 |
| DA-53 | Épicéa commun : surface terrière visée en futaie irrégulière « entre 20 et 30 » ou « entre 15 et 30 m²/ha après coupe » | Fiche I2 : « entre 20 et 30 m²/ha après coupe » (p. 3, Description) et « entre 15 et 30 m²/ha après coupe » (p. 4, Recommandations de gestion). Fiche I3 : « entre 20 et 30 m²/ha après coupe » (p. 5) et « entre 15 et 30 m²/ha après coupe » (p. 6). La borne basse diffère selon la page ; aucune n’est retenue. | EC | 4 |

## 6. Pictogrammes

Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée (ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.

| Code | Description visuelle | Relevés |
| --- | --- | --- |
| `hache` | hache | 10 |
| `hache_euro` | hache et symbole euro (pictogramme unique) | 0 |
| `euro` | symbole euro | 2 |
| `oiseau` | oiseau (pic) | 8 |
| `cerf` | tête de cerf | 3 |
| `danger` | triangle de danger | 6 |
| `globe_thermometre` | globe terrestre et thermomètre | 2 |
| `arbre_mouton` | arbre et mouton | 0 |

## 7. Formulations de force relevées (telles qu’écrites)

Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).

| Formulation | Relevés |
| --- | --- |
| « doit » | 10 |
| « doivent » | 3 |
| « nécessaire » | 3 |
| « il faut » | 2 |
| « indispensable » | 1 |

## 8. Mentions réglementaires dans les sources techniques


Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte réglementaire (lot distinct), jamais déduite d’un document CNPF.

## 9. Pertinence pour les Combes (sans évaluation)

- Aucun peuplement des Combes n’est rattaché à un itinéraire de l’épicéa commun : ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.
- Les repères de phase (hauteur, diamètre, âge, densité, surface terrière) et le facteur d’élancement (H/D) dépendent de dimensions non calculables aujourd’hui (4C) : aucune phase n’est attribuée, aucun H/D n’est calculé.
- Le choix entre futaie régulière (I1), conversion (I2) et futaie irrégulière (I3) appartient au gestionnaire.

## 10. Vers 5D-A3 (aucune migration proposée ici)

- Inventaire documentaire seul (5D_A2TER_INVENTAIRE_LOT3.md) ; aucune proposition de schéma (5D-A3) avant ta relecture.
- Vocabulaire hérité de l’inventaire 5D-A2 ; ambiguïtés propres numérotées à partir de DA-43.

Registre détaillé des 151 relevés : `5D_A2TER_EPICEA_COMMUN_REGISTRE.md`.
