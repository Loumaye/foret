# Étape 5D-A2 ter — Inventaire des références CNPF : pin maritime

Date : 2026-12-09. Document généré par `tooling/corpus/inventory_5da.py render` depuis `sources/corpus/inventory/fr-cnpf-pin-maritime-2020.inventory.json` — ne pas modifier à la main.

**Inventaire documentaire. Aucune règle, aucune recommandation, aucun seuil n'est transcrit en base ; rien n'est ACTIVE ni validé.**

- Clés d'inventaire provisoires (DOC.ITINÉRAIRE.PAGE.LIGNE.COLONNE…), jamais des identifiants métier ; D = page Description, R = page Recommandations ; A / B = sous-lignes de contexte ou d'itinéraire quand la fiche en présente deux, AB = cellule commune.
- Extraits exacts de la couche texte du PDF (≤ 300 caractères) ; « […] » sépare des morceaux consécutifs coupés par la mise en page ou une puce de liste, sans mot omis sauf mention contraire. Vérification : pdftotext -bbox, mots dont le centre est dans bbox (points PDF, origine en haut à gauche).
- repeat_of : même énoncé ou variante rédactionnelle d'un énoncé déjà relevé ; chaque relevé garde son propre extrait. L'égalité exacte est calculée par le contrôle.
- Les extraits reproduisent l'essentiel du texte des fiches : ce fichier reste privé (dépôt et ZIP non publics), comme le PDF (data/, hors ZIP).

## 1. Documents

| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |
| --- | --- | --- | --- | --- | --- | --- |
| PM | `fr-cnpf-pin-maritime-2020` | `cnpf-pin-maritime-2020` | 2 | Lot Pin maritime | Pinus pinaster | 86 |

Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : manifeste `sources/corpus/lots/fr-cnpf-pin-maritime-2020.json`.

## 2. Itinéraires tels qu’écrits

| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| PM | I1 | 1-2 | Pinus pinaster | en futaie régulière | France entière | Installation → Éducation → Amélioration → Récolte | 86 | 59 |

- PM.I1 : Deux contextes définis par l’itinéraire (A : dynamique, 2 à 4 éclaircies ; B : sans éclaircie ou une seule) : sous-lignes A / B des valeurs ; densités d’Installation et d’Éducation communes (DA-45).

## 3. Classes de relevé

| Classe | Définition | PM |
| --- | --- | --- |
| `objectif` | But d'une phase ou de l'itinéraire, tel qu'écrit (« L'objectif est… », « Obtenir… »). | 4 |
| `repere_de_phase` | Valeur ou état qui caractérise une phase (hauteur, densité, âge, diamètre atteints) ; statut descriptif ou cible non tranché (DA-02). | 36 |
| `valeur_de_reference` | Valeur chiffrée de gestion (prélèvement, rotation, densité, diamètre recommandé…) écrite par la source. | 9 |
| `recommandation` | Conseil de gestion non chiffré ou formulé comme préférence (« Maintenir… », « Préserver… », « Privilégier… »). | 18 |
| `etape_itineraire` | Opération ou séquence d'opérations de l'itinéraire (« Réaliser… », « Effectuer… »). | 1 |
| `methode` | Manière de diagnostiquer, de choisir ou de conduire une opération ; critère de diagnostic. | 6 |
| `exigence_stationnelle` | Condition de station écrite comme exigence de l'essence ou de l'itinéraire. | 0 |
| `attention_risque` | Mise en garde : risque, effet indésirable, situation à éviter. | 3 |
| `consigne_execution` | Consigne pratique d'exécution (cloisonnements, désignation, saison, mise en terre…). | 4 |
| `definition` | Définition ou critère de distinction donné par la source (catégories, structures, contextes). | 2 |
| `contexte` | Phrase explicative ou de contexte, sans consigne. | 1 |
| `option` | Possibilité offerte par la source (« Possibilité de… », « ou se reporter à… »), sans préférence. | 1 |
| `rappel_reglementaire` | Mention par la source technique d'une obligation extérieure (texte réglementaire) : jamais transcrite depuis cette source ; à sourcer dans le texte réglementaire (DA-16). | 1 |

Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » reste une référence technique, jamais une obligation ni un seuil de conformité.

## 4. Dimensions d’entrée dont dépendent les références

Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.

| Dimension | Origine | Relevés PM | Disponibilité dans le modèle actuel | Étape qui la fournira |
| --- | --- | --- | --- | --- |
| `essence` (essence / groupe) | utilisateur | 4 | Référentiel provisoire ref.species (nomenclature DEV_PROVISIONAL) ; TAXREF et groupes sourcés à venir (5D-A3). | 5D-A3 |
| `stade_structure` (stade / structure) | utilisateur | 3 | Absent (aucun modèle de peuplement). | 5D-D |
| `densite` (densité) | utilisateur | 21 | N/ha calculable sur l’inventaire des Combes (4C). | 4C / 5D-D |
| `diametre_dg` (diamètre / Dg) | utilisateur | 8 | Dg non calculable sur les Combes (4C : aucune convention de classes validée). | 4C / 5D-D |
| `surface_terriere` (surface terrière) | utilisateur | 0 | G/ha non calculable sur les Combes (4C). | 4C / 5D-D |
| `hauteur_hdom` (hauteur / Hdom) | utilisateur | 10 | Non calculable : aucune hauteur relevée (4C). | 5D-D / 5D-F |
| `regeneration` (régénération) | utilisateur | 9 | Absent. | 5D-D / 5D-F |
| `qualite` (qualité) | utilisateur | 6 | Absent. | 5D-D / 5D-F |
| `etat_sanitaire` (état sanitaire) | utilisateur | 7 | Absent. | 5D-F |
| `station` (station) | utilisateur | 2 | Absent (aucun modèle de station). | 5D-C |
| `sol` (sol) | utilisateur | 4 | Absent. | 5D-C |
| `eau_hydromorphie` (eau / hydromorphie) | utilisateur | 1 | Absent. | 5D-C |
| `climat` (climat) | utilisateur | 8 | Absent. | 5D-C / 5D-E |
| `flore_indicatrice` (flore indicatrice) | utilisateur | 0 | Absent. | 5D-B |
| `pression_gibier` (pression du gibier) | utilisateur | 3 | Absent (pression pastorale rattachée provisoirement, DA-18). | 5D-F |
| `objectif` (objectif propriétaire / gestionnaire) | utilisateur | 11 | Absent (décision du gestionnaire ou choix du propriétaire, jamais déduit). | hors 5D-A |
| `intervention_precedente` (intervention précédente) | utilisateur | 8 | Absent (historique des coupes et travaux). | 5D-D / 5D-F |
| `age` (âge) | complémentaire, relevée dans les sources | 12 | Absent. | 5D-D |
| `volume` (volume) | complémentaire, relevée dans les sources | 2 | Non calculable : aucun tarif (4C). | 4C / 5D-D |
| `couvert_eclairement` (couvert / éclairement) | complémentaire, relevée dans les sources | 0 | Absent. | 5D-D / 5D-F |
| `vegetation_concurrente` (végétation concurrente) | complémentaire, relevée dans les sources | 4 | Absent. | 5D-B / 5D-F |
| `topographie` (topographie / érosion) | complémentaire, relevée dans les sources | 1 | Non qualifiée. | 5D-C |
| `materiel_vegetal` (matériel végétal (plants, provenances)) | complémentaire, relevée dans les sources | 2 | Absent. | 5D-E |
| `exploitation_desserte` (exploitation / cloisonnements / desserte) | complémentaire, relevée dans les sources | 7 | Absent. | 5D-F |
| `milieu_paysage` (milieu, biodiversité, paysage) | complémentaire, relevée dans les sources | 2 | Absent. | 5D-F |
| `saison` (saison d’intervention) | complémentaire, relevée dans les sources | 2 | Contexte d’exécution, pas une donnée de peuplement. | scénarios |
| `surface_unite` (surface (trouées, îlots, vides)) | complémentaire, relevée dans les sources | 1 | Géométries des unités disponibles ; surfaces de trouées, îlots, vides absentes. | 5D-F |

Sur 86 relevés, 13 ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois l’itinéraire et la phase connus, qui ne sont jamais déduits. 73 dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.

## 5. Ambiguïtés et divergences (aucune n’est résolue)

| Code | Intitulé | Description | Documents | Relevés |
| --- | --- | --- | --- | --- |
| DA-01 | Légende des pictogrammes absente | Les pictogrammes (hache, euro, oiseau, cerf, danger, globe-thermomètre, arbre-mouton…) ne sont légendés dans aucun des deux documents. Leur nom dans l'inventaire est une description visuelle, pas une catégorie de la source. | PM | 11 |
| DA-02 | Statut de la ligne « valeurs » | La ligne « valeurs » mêle des repères descriptifs de phase (hauteur, densité, âge atteints) et des cibles de gestion. La source ne dit pas si une densité « supérieure à » est un état constaté ou un minimum à maintenir. | PM | 40 |
| DA-07 | « Diamètre » non qualifié / « Diamètre moyen » | Certaines cellules écrivent « Diamètre » sans préciser (moyen, dominant, quadratique, d'exploitabilité). | PM | 8 |
| DA-09 | Territoires hors référentiel | « zone méditerranéenne » et « France hors zone méditerranéenne » ne correspondent à aucun territoire du référentiel (COG) ; aucune limite n'est donnée par la source. | PM | 5 |
| DA-16 | Obligation légale citée par un document technique | Le document mentionne une obligation de reconstitution (arrêté préfectoral/départemental) : elle relève d'un texte réglementaire à sourcer, pas de ce document. | PM | 1 |
| DA-45 | Pin maritime I1 : densités d’Installation et d’Éducation dans un encadré unique entre les sous-lignes A et B | Dans la ligne « valeurs » (p. 1 et 2), les densités des colonnes Installation et Éducation sont imprimées dans un seul encadré placé entre les sous-lignes A et B, alors qu'en Amélioration et Récolte chaque contexte a sa propre densité : le document ne dit pas si ces deux densités valent pour A et B. Relevées « A + B », sans trancher. | PM | 4 |

## 6. Pictogrammes

Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée (ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.

| Code | Description visuelle | Relevés |
| --- | --- | --- |
| `hache` | hache | 2 |
| `hache_euro` | hache et symbole euro (pictogramme unique) | 1 |
| `euro` | symbole euro | 0 |
| `oiseau` | oiseau (pic) | 1 |
| `cerf` | tête de cerf | 2 |
| `danger` | triangle de danger | 4 |
| `globe_thermometre` | globe terrestre et thermomètre | 1 |
| `arbre_mouton` | arbre et mouton | 0 |

## 7. Formulations de force relevées (telles qu’écrites)

Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).

| Formulation | Relevés |
| --- | --- |

## 8. Mentions réglementaires dans les sources techniques

- `PM.I1.D.AVERT.2` (p. 1) — « ititnéraire » tel qu’écrit ; SRGS non cité nommément.

Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte réglementaire (lot distinct), jamais déduite d’un document CNPF.

## 9. Pertinence pour les Combes (sans évaluation)

- Aucun peuplement des Combes n’est rattaché à l’itinéraire du pin maritime : ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.
- Les repères de phase (hauteur, diamètre, âge, densité) dépendent de dimensions non calculables aujourd’hui (4C) : aucune phase n’est attribuée.
- Le choix entre les contextes A (itinéraire dynamique) et B (sans éclaircie) appartient au gestionnaire.

## 10. Vers 5D-A3 (aucune migration proposée ici)

- Inventaire documentaire seul (5D_A2TER_INVENTAIRE_LOT3.md) ; aucune proposition de schéma (5D-A3) avant ta relecture.
- Vocabulaire hérité de l’inventaire 5D-A2 ; ambiguïtés propres numérotées à partir de DA-43.

Registre détaillé des 86 relevés : `5D_A2TER_PIN_MARITIME_REGISTRE.md`.
