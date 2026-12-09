# Étape 5D-A2 ter — Inventaire des références CNPF : robinier

Date : 2026-12-09. Document généré par `tooling/corpus/inventory_5da.py render` depuis `sources/corpus/inventory/fr-cnpf-robiniers-2020.inventory.json` — ne pas modifier à la main.

**Inventaire documentaire. Aucune règle, aucune recommandation, aucun seuil n'est transcrit en base ; rien n'est ACTIVE ni validé.**

- Clés d'inventaire provisoires (DOC.ITINÉRAIRE.PAGE.LIGNE.COLONNE…), jamais des identifiants métier ; D = page Description, R = page Recommandations ; A / B = sous-lignes de contexte ou d'itinéraire quand la fiche en présente deux, AB = cellule commune.
- Extraits exacts de la couche texte du PDF (≤ 300 caractères) ; « […] » sépare des morceaux consécutifs coupés par la mise en page ou une puce de liste, sans mot omis sauf mention contraire. Vérification : pdftotext -bbox, mots dont le centre est dans bbox (points PDF, origine en haut à gauche).
- repeat_of : même énoncé ou variante rédactionnelle d'un énoncé déjà relevé ; chaque relevé garde son propre extrait. L'égalité exacte est calculée par le contrôle.
- Les extraits reproduisent l'essentiel du texte des fiches : ce fichier reste privé (dépôt et ZIP non publics), comme le PDF (data/, hors ZIP).

## 1. Documents

| Code | Lot | Fichier (clé du verrou) | Pages | Libellé de l’utilisateur | Taxons (utilisateur) | Relevés |
| --- | --- | --- | --- | --- | --- | --- |
| R | `fr-cnpf-robiniers-2020` | `cnpf-robiniers-2020` | 7 | Lot Robiniers | Robinia pseudoacacia | 171 |

Métadonnées, provenance (copies fournies par l’utilisateur, aucune URL d’origine) et citations de métadonnées : manifeste `sources/corpus/lots/fr-cnpf-robiniers-2020.json`.

## 2. Itinéraires tels qu’écrits

| Doc | Code | Pages | Taxons | Intitulé | Territoire | Phases (colonnes) | Relevés | Valeurs chiffrées |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R | I1 | 1-2 | Robinia pseudoacacia | la futaie régulière (1 re génération) | France entière | Installation → Éducation → Amélioration → Récolte | 51 | 39 |
| R | I1B | 3-4 | Robinia pseudoacacia | en futaie régulière | France entière | Installation → Amélioration → Récolte | 49 | 39 |
| R | I5 | 5 | Robinia pseudoacacia | en taillis simple | France entière | Renouvellement → Croissance → Récolte | 22 | 8 |
| R | I8 | 6-7 | Robinia pseudoacacia | simple vers un mélange futaie-taillis | France entière | Installation → Amélioration → Récolte | 49 | 33 |

- R.I1 : Intitulé écrit sur deux lignes, coupé dans la couche texte par le nom scientifique : « du terrain nu vers / la futaie régulière (1re génération) » ; relevé sous la forme de sa seconde ligne, la première en texte de structure. Création d’un peuplement à partir de terrain nu (1re génération). Deux contextes définis par l’objectif de production (« Contexte A : pour la production de piquets », « Contexte B : pour la production de bois d’œuvre ») : sous-lignes A / B des valeurs des colonnes Amélioration et Récolte (DA-54) ; le choix appartient au gestionnaire.
- R.I1B : Fiche « I1b » ; clé I1B. Renouvellement par voie végétative (rejets et drageons). Mêmes contextes A / B que la fiche I1 (objectif piquets / bois d’œuvre, DA-54) ; encadré Installation à cheval sur les deux sous-lignes ; âges de passage Amélioration → Récolte propres à chaque contexte.
- R.I5 : Fiche d’une seule page ; lignes « Objectifs et gestion recommandée », « valeurs », « Enjeux et attentions ». Deux contextes stationnels (« Contexte A, sur des milieux pauvres à croissance lente », « Contexte B, sur des milieux riches à croissance soutenue ») : sous-lignes A / B des valeurs (DA-55) ; le choix appartient au gestionnaire.
- R.I8 : Intitulé écrit sur deux lignes, coupé dans la couche texte par le nom scientifique : « du taillis / simple vers un mélange futaie-taillis » ; relevé sous la forme de sa seconde ligne, la première en texte de structure. Itinéraire « réservé aux stations riches » (DA-55). Valeurs en deux sous-lignes : étage dominant (futaie) et taillis (« Etage dominant (Futaie) » / « Taillis » p. 6, « Futaie » / « Taillis » p. 7). Unités incohérentes dans les valeurs de la p. 6 (DA-56).

## 3. Classes de relevé

| Classe | Définition | R |
| --- | --- | --- |
| `objectif` | But d'une phase ou de l'itinéraire, tel qu'écrit (« L'objectif est… », « Obtenir… »). | 14 |
| `repere_de_phase` | Valeur ou état qui caractérise une phase (hauteur, densité, âge, diamètre atteints) ; statut descriptif ou cible non tranché (DA-02). | 46 |
| `valeur_de_reference` | Valeur chiffrée de gestion (prélèvement, rotation, densité, diamètre recommandé…) écrite par la source. | 42 |
| `recommandation` | Conseil de gestion non chiffré ou formulé comme préférence (« Maintenir… », « Préserver… », « Privilégier… »). | 28 |
| `etape_itineraire` | Opération ou séquence d'opérations de l'itinéraire (« Réaliser… », « Effectuer… »). | 0 |
| `methode` | Manière de diagnostiquer, de choisir ou de conduire une opération ; critère de diagnostic. | 6 |
| `exigence_stationnelle` | Condition de station écrite comme exigence de l'essence ou de l'itinéraire. | 1 |
| `attention_risque` | Mise en garde : risque, effet indésirable, situation à éviter. | 3 |
| `consigne_execution` | Consigne pratique d'exécution (cloisonnements, désignation, saison, mise en terre…). | 16 |
| `definition` | Définition ou critère de distinction donné par la source (catégories, structures, contextes). | 9 |
| `contexte` | Phrase explicative ou de contexte, sans consigne. | 3 |
| `option` | Possibilité offerte par la source (« Possibilité de… », « ou se reporter à… »), sans préférence. | 2 |
| `rappel_reglementaire` | Mention par la source technique d'une obligation extérieure (texte réglementaire) : jamais transcrite depuis cette source ; à sourcer dans le texte réglementaire (DA-16). | 1 |

Les classes décrivent la nature de l’énoncé dans le document. Elles ne donnent aucune force : une « valeur de référence » reste une référence technique, jamais une obligation ni un seuil de conformité.

## 4. Dimensions d’entrée dont dépendent les références

Chaque relevé indique les dimensions dont il dépend (« dépend de X »), même quand X n’existe pas encore dans le modèle. Une référence dont une dimension est absente reste **non évaluable** ; aucune donnée ni aucun seuil n’est créé pour la rendre évaluable.

| Dimension | Origine | Relevés R | Disponibilité dans le modèle actuel | Étape qui la fournira |
| --- | --- | --- | --- | --- |
| `essence` (essence / groupe) | utilisateur | 5 | Référentiel provisoire ref.species (nomenclature DEV_PROVISIONAL) ; TAXREF et groupes sourcés à venir (5D-A3). | 5D-A3 |
| `stade_structure` (stade / structure) | utilisateur | 6 | Absent (aucun modèle de peuplement). | 5D-D |
| `densite` (densité) | utilisateur | 56 | N/ha calculable sur l’inventaire des Combes (4C). | 4C / 5D-D |
| `diametre_dg` (diamètre / Dg) | utilisateur | 25 | Dg non calculable sur les Combes (4C : aucune convention de classes validée). | 4C / 5D-D |
| `surface_terriere` (surface terrière) | utilisateur | 0 | G/ha non calculable sur les Combes (4C). | 4C / 5D-D |
| `hauteur_hdom` (hauteur / Hdom) | utilisateur | 16 | Non calculable : aucune hauteur relevée (4C). | 5D-D / 5D-F |
| `regeneration` (régénération) | utilisateur | 34 | Absent. | 5D-D / 5D-F |
| `qualite` (qualité) | utilisateur | 20 | Absent. | 5D-D / 5D-F |
| `etat_sanitaire` (état sanitaire) | utilisateur | 7 | Absent. | 5D-F |
| `station` (station) | utilisateur | 4 | Absent (aucun modèle de station). | 5D-C |
| `sol` (sol) | utilisateur | 6 | Absent. | 5D-C |
| `eau_hydromorphie` (eau / hydromorphie) | utilisateur | 0 | Absent. | 5D-C |
| `climat` (climat) | utilisateur | 3 | Absent. | 5D-C / 5D-E |
| `flore_indicatrice` (flore indicatrice) | utilisateur | 0 | Absent. | 5D-B |
| `pression_gibier` (pression du gibier) | utilisateur | 2 | Absent (pression pastorale rattachée provisoirement, DA-18). | 5D-F |
| `objectif` (objectif propriétaire / gestionnaire) | utilisateur | 11 | Absent (décision du gestionnaire ou choix du propriétaire, jamais déduit). | hors 5D-A |
| `intervention_precedente` (intervention précédente) | utilisateur | 17 | Absent (historique des coupes et travaux). | 5D-D / 5D-F |
| `age` (âge) | complémentaire, relevée dans les sources | 24 | Absent. | 5D-D |
| `volume` (volume) | complémentaire, relevée dans les sources | 3 | Non calculable : aucun tarif (4C). | 4C / 5D-D |
| `couvert_eclairement` (couvert / éclairement) | complémentaire, relevée dans les sources | 8 | Absent. | 5D-D / 5D-F |
| `vegetation_concurrente` (végétation concurrente) | complémentaire, relevée dans les sources | 6 | Absent. | 5D-B / 5D-F |
| `topographie` (topographie / érosion) | complémentaire, relevée dans les sources | 0 | Non qualifiée. | 5D-C |
| `materiel_vegetal` (matériel végétal (plants, provenances)) | complémentaire, relevée dans les sources | 8 | Absent. | 5D-E |
| `exploitation_desserte` (exploitation / cloisonnements / desserte) | complémentaire, relevée dans les sources | 13 | Absent. | 5D-F |
| `milieu_paysage` (milieu, biodiversité, paysage) | complémentaire, relevée dans les sources | 9 | Absent. | 5D-F |
| `saison` (saison d’intervention) | complémentaire, relevée dans les sources | 4 | Contexte d’exécution, pas une donnée de peuplement. | scénarios |
| `surface_unite` (surface (trouées, îlots, vides)) | complémentaire, relevée dans les sources | 1 | Géométries des unités disponibles ; surfaces de trouées, îlots, vides absentes. | 5D-F |

Sur 171 relevés, 15 ne citent que la densité (calculable) ; même ceux-là ne s’appliquent qu’une fois l’itinéraire et la phase connus, qui ne sont jamais déduits. 156 dépendent d’au moins une dimension absente ou non calculable : ils resteraient non évaluables sur les Combes.

## 5. Ambiguïtés et divergences (aucune n’est résolue)

| Code | Intitulé | Description | Documents | Relevés |
| --- | --- | --- | --- | --- |
| DA-01 | Légende des pictogrammes absente | Les pictogrammes (hache, euro, oiseau, cerf, danger, globe-thermomètre, arbre-mouton…) ne sont légendés dans aucun des deux documents. Leur nom dans l'inventaire est une description visuelle, pas une catégorie de la source. | R | 27 |
| DA-02 | Statut de la ligne « valeurs » | La ligne « valeurs » mêle des repères descriptifs de phase (hauteur, densité, âge atteints) et des cibles de gestion. La source ne dit pas si une densité « supérieure à » est un état constaté ou un minimum à maintenir. | R | 77 |
| DA-07 | « Diamètre » non qualifié / « Diamètre moyen » | Certaines cellules écrivent « Diamètre » sans préciser (moyen, dominant, quadratique, d'exploitabilité). | R | 17 |
| DA-08 | « diamètre d'exploitabilité » non défini | Notion utilisée sans définition ni mode de mesure ; aucune référence SRGS correspondante. | R | 8 |
| DA-10 | Catégories de grosseur CNPF / SRGS | Bornes CNPF (7,5 / 17,5 / 27,5 / 47,5 / 67,5 cm) différentes de l'expression de la figure 14 du SRGS ; deux vocabulaires distincts, non fusionnés. | R | 1 |
| DA-15 | Unité « stères/ha » | Volume en stères (bois empilé) ; aucune conversion vers un volume plein n'est donnée. | R | 2 |
| DA-16 | Obligation légale citée par un document technique | Le document mentionne une obligation de reconstitution (arrêté préfectoral/départemental) : elle relève d'un texte réglementaire à sourcer, pas de ce document. | R | 1 |
| DA-54 | Robinier (I1, I1b) : contextes A / B définis par l’objectif de production (piquets / bois d’œuvre) | Les fiches I1 et I1b distinguent « Contexte A : pour la production de piquets » et « Contexte B : pour la production de bois d’œuvre ». Le contexte est un choix d’objectif du propriétaire ; le seul critère écrit pour écarter le bois d’œuvre est « hauteur totale inférieure à 10 m à 10 ans ou forme défectueuse » (I1 p. 1, I1b p. 4), « forme défectueuse » n’étant pas définie. L’affectation d’un peuplement à A ou B n’est pas calculée. | R | 42 |
| DA-55 | Robinier (I5, I8) : « milieux pauvres » / « milieux riches », « stations riches » sans critère mesurable | La fiche I5 (taillis simple) distingue « Contexte A, sur des milieux pauvres à croissance lente » et « Contexte B, sur des milieux riches à croissance soutenue » ; la fiche I8 est « réservé[e] aux stations riches » et mentionne le « terrain riche ». Aucun critère mesurable ne définit la richesse du milieu (même nature que DA-35 et DA-40). | R | 12 |
| DA-56 | Robinier (I8) : unités incohérentes dans les valeurs de la p. 6 | Fiche I8 p. 6 : « Densité après coupe de 100 à 150 tiges/an » (p. 7 : « tiges/ha ») et « Diamètre de la futaie de 100 à 150 tiges/ha » (un diamètre exprimé en tiges/ha). Les valeurs sont relevées telles quelles ; aucune correction n’est faite. | R | 3 |

## 6. Pictogrammes

Aucune légende dans les documents (DA-01) : le nom retenu décrit l’image, il ne lui donne pas de sens. Une icône composée (ex. oiseau devant un globe) est notée « a+b » dans l’ordre du tableau ci-dessous, pas dans l’ordre visuel.

| Code | Description visuelle | Relevés |
| --- | --- | --- |
| `hache` | hache | 19 |
| `hache_euro` | hache et symbole euro (pictogramme unique) | 0 |
| `euro` | symbole euro | 0 |
| `oiseau` | oiseau (pic) | 6 |
| `cerf` | tête de cerf | 0 |
| `danger` | triangle de danger | 4 |
| `globe_thermometre` | globe terrestre et thermomètre | 0 |
| `arbre_mouton` | arbre et mouton | 0 |

## 7. Formulations de force relevées (telles qu’écrites)

Relevées pour la revue ; aucune n’est convertie en force normative (une recommandation reste une recommandation).

| Formulation | Relevés |
| --- | --- |
| « indispensables » | 1 |
| « doivent » | 1 |

## 8. Mentions réglementaires dans les sources techniques

- `R.I1B.R.ATT.REC.3` (p. 4) — Réglementation non citée.

Ces mentions ne sont pas transcrites depuis le document technique ; l’obligation éventuelle doit être sourcée dans un texte réglementaire (lot distinct), jamais déduite d’un document CNPF.

## 9. Pertinence pour les Combes (sans évaluation)

- Aucun peuplement des Combes n’est rattaché à un itinéraire du robinier : ce rattachement est une décision du gestionnaire, jamais déduite d’un libellé.
- Les contextes A / B (objectif piquets ou bois d’œuvre pour I1 et I1b, milieux pauvres ou riches pour I5) et la réservation de I8 aux « stations riches » ne sont pas déterminés ici.
- Les repères de phase (hauteur, diamètre, âge, densité, volume en stères) dépendent de dimensions non calculables aujourd’hui (4C) : aucune phase n’est attribuée.

## 10. Vers 5D-A3 (aucune migration proposée ici)

- Inventaire documentaire seul (5D_A2TER_INVENTAIRE_LOT3.md) ; aucune proposition de schéma (5D-A3) avant ta relecture.
- Vocabulaire hérité de l’inventaire 5D-A2 ; ambiguïtés propres numérotées à partir de DA-43.

Registre détaillé des 171 relevés : `5D_A2TER_ROBINIERS_REGISTRE.md`.
