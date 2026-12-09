# Étape 5D-A2 ter — Inventaire des références CNPF : mélèzes

Date : 2026-12-09. Document généré par `tooling/corpus/inventory_5da.py render` depuis `sources/corpus/inventory/fr-cnpf-meleze-2020.inventory.json` — ne pas modifier à la main.

**Inventaire documentaire. Aucune règle, aucune recommandation, aucun seuil n'est transcrit en base ; rien n'est ACTIVE ni validé.**

- Clés d'inventaire provisoires (DOC.ITINÉRAIRE.PAGE.LIGNE.COLONNE…), jamais des identifiants métier ; D = page Description, R = page Recommandations ; A / B = sous-lignes de contexte ou d'itinéraire quand la fiche en présente deux, AB = cellule commune.
- Extraits exacts de la couche texte du PDF (≤ 300 caractères) ; « […] » sépare des morceaux consécutifs coupés par la mise en page ou une puce de liste, sans mot omis sauf mention contraire. Vérification : pdftotext -bbox, mots dont le centre est dans bbox (points PDF, origine en haut à gauche).
- repeat_of : même énoncé ou variante rédactionnelle d'un énoncé déjà relevé ; chaque relevé garde son propre extrait. L'égalité exacte est calculée par le contrôle.
- Les extraits reproduisent l'essentiel du texte des fiches : ce fichier reste privé (dépôt et ZIP non publics), comme le PDF (data/, hors ZIP).

## 1. Documents

| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |
| --- | --- | --- | --- | --- | --- | --- |
| M | `fr-cnpf-meleze-2020` | `cnpf-meleze-2020` | 6 | Lot Mélèzes | Larix sp. | 157 |

Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : manifeste `sources/corpus/lots/fr-cnpf-meleze-2020.json`.

## 2. Itinéraires tels qu’écrits

| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| M | I1 | 1-2 | Larix sp. | en futaie régulière | France hors zone méditerranéenne | Installation → Éducation → Amélioration → Récolte | 68 | 40 |
| M | I1E | 3-4 | Larix decidua | en futaie régulière | Aire naturelle du mélèze d’Europe | Installation → Éducation → Amélioration → Récolte | 54 | 43 |
| M | I12 | 5-6 | Larix sp. | Boisement et reboisement | France entière | Organisation du chantier → Préparation du terrain → Premiers entretiens | 35 | 8 |

- M.I1 : Intitulé complet « Les mélèzes hybride, du Japon et d’Europe hors aire naturelle ». Deux contextes définis par la station (DA-35) : sous-lignes A / B des seules valeurs de Récolte ; densité de Récolte placée entre A et B (DA-50). Diamètres de Récolte écrits en « m » en p. 2 (DA-51).
- M.I1E : Fiche « I1 » du sigle ME (mélèze d’Europe dans son aire naturelle) ; clé I1E pour la distinguer de la fiche I1 du sigle M. Contextes A / B définis par la hauteur dominante à 50 ans ; sous-lignes A / B des valeurs, hauteurs de passage communes (A + B). Case commune de Récolte différente entre p. 3 et p. 4 (DA-52).
- M.I12 : En-tête de la 2e colonne écrit sur deux lignes « Préparation du terrain / et installation des plants » ; phase nommée par sa première ligne. En p. 5 et 6, le PDF contient sous les dessins un texte minuscule invisible à l’affichage (étiquettes d’un autre dessin : « sapin », « amelioration », « sapins.indd »…, 1 200 mots par page) : zones déclarées, aucun relevé.

## 3. Classes de relevé

| Classe | Définition | M |
| --- | --- | --- |
| `objectif` | But d'une phase ou de l'itinéraire, tel qu'écrit (« L'objectif est… », « Obtenir… »). | 12 |
| `repere_de_phase` | Valeur ou état qui caractérise une phase (hauteur, densité, âge, diamètre atteints) ; statut descriptif ou cible non tranché (DA-02). | 40 |
| `valeur_de_reference` | Valeur chiffrée de gestion (prélèvement, rotation, densité, diamètre recommandé…) écrite par la source. | 20 |
| `recommandation` | Conseil de gestion non chiffré ou formulé comme préférence (« Maintenir… », « Préserver… », « Privilégier… »). | 12 |
| `etape_itineraire` | Opération ou séquence d'opérations de l'itinéraire (« Réaliser… », « Effectuer… »). | 4 |
| `methode` | Manière de diagnostiquer, de choisir ou de conduire une opération ; critère de diagnostic. | 6 |
| `exigence_stationnelle` | Condition de station écrite comme exigence de l'essence ou de l'itinéraire. | 5 |
| `attention_risque` | Mise en garde : risque, effet indésirable, situation à éviter. | 14 |
| `consigne_execution` | Consigne pratique d'exécution (cloisonnements, désignation, saison, mise en terre…). | 21 |
| `definition` | Définition ou critère de distinction donné par la source (catégories, structures, contextes). | 4 |
| `contexte` | Phrase explicative ou de contexte, sans consigne. | 14 |
| `option` | Possibilité offerte par la source (« Possibilité de… », « ou se reporter à… »), sans préférence. | 4 |
| `rappel_reglementaire` | Mention par la source technique d'une obligation extérieure (texte réglementaire) : jamais transcrite depuis cette source ; à sourcer dans le texte réglementaire (DA-16). | 1 |

Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » reste une référence technique, jamais une obligation ni un seuil de conformité.

## 4. Dimensions d’entrée dont dépendent les références

Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.

| Dimension | Origine | Relevés M | Disponibilité dans le modèle actuel | Étape qui la fournira |
| --- | --- | --- | --- | --- |
| `essence` (essence / groupe) | utilisateur | 30 | Référentiel provisoire ref.species (nomenclature DEV_PROVISIONAL) ; TAXREF et groupes sourcés à venir (5D-A3). | 5D-A3 |
| `stade_structure` (stade / structure) | utilisateur | 2 | Absent (aucun modèle de peuplement). | 5D-D |
| `densite` (densité) | utilisateur | 34 | N/ha calculable sur l’inventaire des Combes (4C). | 4C / 5D-D |
| `diametre_dg` (diamètre / Dg) | utilisateur | 17 | Dg non calculable sur les Combes (4C : aucune convention de classes validée). | 4C / 5D-D |
| `surface_terriere` (surface terrière) | utilisateur | 4 | G/ha non calculable sur les Combes (4C). | 4C / 5D-D |
| `hauteur_hdom` (hauteur / Hdom) | utilisateur | 20 | Non calculable : aucune hauteur relevée (4C). | 5D-D / 5D-F |
| `regeneration` (régénération) | utilisateur | 17 | Absent. | 5D-D / 5D-F |
| `qualite` (qualité) | utilisateur | 21 | Absent. | 5D-D / 5D-F |
| `etat_sanitaire` (état sanitaire) | utilisateur | 7 | Absent. | 5D-F |
| `station` (station) | utilisateur | 9 | Absent (aucun modèle de station). | 5D-C |
| `sol` (sol) | utilisateur | 11 | Absent. | 5D-C |
| `eau_hydromorphie` (eau / hydromorphie) | utilisateur | 5 | Absent. | 5D-C |
| `climat` (climat) | utilisateur | 11 | Absent. | 5D-C / 5D-E |
| `flore_indicatrice` (flore indicatrice) | utilisateur | 1 | Absent. | 5D-B |
| `pression_gibier` (pression du gibier) | utilisateur | 6 | Absent (pression pastorale rattachée provisoirement, DA-18). | 5D-F |
| `objectif` (objectif propriétaire / gestionnaire) | utilisateur | 14 | Absent (décision du gestionnaire ou choix du propriétaire, jamais déduit). | hors 5D-A |
| `intervention_precedente` (intervention précédente) | utilisateur | 23 | Absent (historique des coupes et travaux). | 5D-D / 5D-F |
| `age` (âge) | complémentaire, relevée dans les sources | 15 | Absent. | 5D-D |
| `volume` (volume) | complémentaire, relevée dans les sources | 4 | Non calculable : aucun tarif (4C). | 4C / 5D-D |
| `couvert_eclairement` (couvert / éclairement) | complémentaire, relevée dans les sources | 10 | Absent. | 5D-D / 5D-F |
| `vegetation_concurrente` (végétation concurrente) | complémentaire, relevée dans les sources | 13 | Absent. | 5D-B / 5D-F |
| `topographie` (topographie / érosion) | complémentaire, relevée dans les sources | 5 | Non qualifiée. | 5D-C |
| `materiel_vegetal` (matériel végétal (plants, provenances)) | complémentaire, relevée dans les sources | 25 | Absent. | 5D-E |
| `exploitation_desserte` (exploitation / cloisonnements / desserte) | complémentaire, relevée dans les sources | 5 | Absent. | 5D-F |
| `milieu_paysage` (milieu, biodiversité, paysage) | complémentaire, relevée dans les sources | 4 | Absent. | 5D-F |
| `saison` (saison d’intervention) | complémentaire, relevée dans les sources | 1 | Contexte d’exécution, pas une donnée de peuplement. | scénarios |
| `surface_unite` (surface (trouées, îlots, vides)) | complémentaire, relevée dans les sources | 0 | Géométries des unités disponibles ; surfaces de trouées, îlots, vides absentes. | 5D-F |

Sur 157 relevés, 12 ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois l’itinéraire et la phase connus, qui ne sont jamais déduits. 145 dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.

## 5. Ambiguïtés et divergences (aucune n’est résolue)

| Code | Intitulé | Description | Documents | Relevés |
| --- | --- | --- | --- | --- |
| DA-01 | Légende des pictogrammes absente | Les pictogrammes (hache, euro, oiseau, cerf, danger, globe-thermomètre, arbre-mouton…) ne sont légendés dans aucun des deux documents. Leur nom dans l'inventaire est une description visuelle, pas une catégorie de la source. | M | 33 |
| DA-02 | Statut de la ligne « valeurs » | La ligne « valeurs » mêle des repères descriptifs de phase (hauteur, densité, âge atteints) et des cibles de gestion. La source ne dit pas si une densité « supérieure à » est un état constaté ou un minimum à maintenir. | M | 43 |
| DA-07 | « Diamètre » non qualifié / « Diamètre moyen » | Certaines cellules écrivent « Diamètre » sans préciser (moyen, dominant, quadratique, d'exploitabilité). | M | 10 |
| DA-08 | « diamètre d'exploitabilité » non défini | Notion utilisée sans définition ni mode de mesure ; aucune référence SRGS correspondante. | M | 10 |
| DA-11 | Abréviation « t/ha » | Lue comme « tiges/ha » d'après le contexte ; l'abréviation n'est pas définie dans la source. | M | 9 |
| DA-16 | Obligation légale citée par un document technique | Le document mentionne une obligation de reconstitution (arrêté préfectoral/départemental) : elle relève d'un texte réglementaire à sourcer, pas de ce document. | M | 1 |
| DA-19 | Renvois vers des fiches absentes | Renvois écrits vers des fiches qui ne figurent pas dans le document fourni (ex. « I2M_CB »). | M | 1 |
| DA-35 | Contextes A / B définis par la seule « station moyenne » / « station productive » | Le cèdre (et d'autres guides) distingue deux contextes par un seul qualificatif de station (« station moyenne », « station productive ») sans critère mesurable (hauteur dominante à un âge, réserve utile…) : l'affectation d'un peuplement à A ou B n'est pas définie par le document. Mélèzes hors aire (fiche I1 « M ») : « bonnes et moyennes stations » / « stations pauvres et peuplements peu ou mal éclaircis ». La fiche du mélèze d’Europe dans son aire (« ME ») donne en revanche un critère chiffré (hauteur dominante à 50 ans) et n’est pas concernée. | M | 6 |
| DA-50 | Mélèzes hors aire (I1) : densité de Récolte « entre 150 et 200 t/ha » placée entre les sous-lignes A et B | En p. 1 et p. 2, la case « Densité comprise entre 150 et 200 t/ha » de la colonne Récolte est dessinée entre la sous-ligne A (diamètre supérieur à 50) et la sous-ligne B (diamètre supérieur à 40) : on ne sait pas si elle vaut pour A, pour B ou pour les deux. Relevée « A + B ». | M | 2 |
| DA-51 | Mélèzes hors aire (I1) p. 2 : diamètres de Récolte écrits « 50 m » et « 40 m » | La p. 2 écrit « Diamètre supérieur à 50 m. » (A) et « Diamètre supérieur à 40 m. » (B) ; la p. 1 écrit « 50 cm » et « 40 cm ». L’unité de la p. 2 est relevée telle qu’écrite ; aucune correction n’est faite. | M | 2 |
| DA-52 | Mélèze d’Europe (I1 ME) : case commune A + B de Récolte différente entre p. 3 et p. 4 | P. 3 : « La surface terrière après coupe d’ensemencement est de l’ordre de 25 m² ». P. 4, même emplacement : « Densité comprise entre 150 et 200 t/ha », que les sous-lignes ne confirment pas (A : nombre de tiges inférieur à 125 tiges/ha ; B : compris entre 125 et 350 tiges/ha) et qui reprend la valeur de la fiche des mélèzes hors aire (DA-50). Aucune des deux n’est retenue. | M | 2 |

## 6. Pictogrammes

Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée (ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.

| Code | Description visuelle | Relevés |
| --- | --- | --- |
| `hache` | hache | 10 |
| `hache_euro` | hache et symbole euro (pictogramme unique) | 4 |
| `euro` | symbole euro | 5 |
| `oiseau` | oiseau (pic) | 8 |
| `cerf` | tête de cerf | 3 |
| `danger` | triangle de danger | 6 |
| `globe_thermometre` | globe terrestre et thermomètre | 2 |
| `arbre_mouton` | arbre et mouton | 0 |

## 7. Formulations de force relevées (telles qu’écrites)

Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).

| Formulation | Relevés |
| --- | --- |
| « doit » | 3 |
| « Il faut » | 3 |
| « doivent » | 2 |
| « nécessaire » | 2 |
| « indispensable » | 1 |
| « obligatoires » | 1 |
| « impératif » | 1 |

## 8. Mentions réglementaires dans les sources techniques

- `M.I12.B.ORG.9` (p. 6) — Arrêtés non cités nommément.

Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte réglementaire (lot distinct), jamais déduite d’un document CNPF.

## 9. Pertinence pour les Combes (sans évaluation)

- Aucun peuplement des Combes n’est rattaché à un itinéraire des mélèzes : ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.
- Le guide réunit deux sigles : « M » (mélèzes hybride, du Japon et d’Europe hors aire naturelle ; boisement) et « ME » (mélèze d’Europe dans son aire naturelle). Le choix de la fiche dépend de l’aire naturelle, non déterminée ici.
- Les contextes A / B de la fiche ME sont définis par la hauteur dominante à 50 ans, non calculable aujourd’hui (4C) : aucun contexte ni aucune phase n’est attribué.

## 10. Vers 5D-A3 (aucune migration proposée ici)

- Inventaire documentaire seul (5D_A2TER_INVENTAIRE_LOT3.md) ; aucune proposition de schéma (5D-A3) avant ta relecture.
- Vocabulaire hérité de l’inventaire 5D-A2 ; ambiguïtés propres numérotées à partir de DA-43.

Registre détaillé des 157 relevés : `5D_A2TER_MELEZE_REGISTRE.md`.
