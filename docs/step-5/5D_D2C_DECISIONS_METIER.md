# 5D-D2c — Décisions métier D2C-D1 à D2C-D13 et questions techniques Q-T1 à Q-T6

Date de la première rédaction : 2026-10-12 (analyse préalable, annexe). **Arbitrages de François : enregistrés le
2026-10-13** (§ 1 et § 2). Branche : `research/d2c-tarifs-reels`.

Statut :

- Les **19 arbitrages** ci-dessous sont des **décisions métier validées par François**. Leur texte est repris fidèlement de
  sa note « APPLICATION PSG — VALIDATION DES 19 DÉCISIONS MÉTIER D2C » ; seuls les niveaux de titres sont adaptés.
- **Une décision validée n'est pas une fonctionnalité développée.** L'écart entre chaque décision et le code actuel
  (`1f8964d`) est décrit au § 3 ; les points encore ouverts au § 4.
- Les recommandations de l'analyse préalable (annexe) sont **remplacées** par les arbitrages ; elles ne valent plus que comme
  historique du raisonnement.
- Aucune formule de cubage réelle n'est activée.

---

## 1. Décisions métier validées (D2C-D1 à D2C-D13)

### D2C-D1 — Seuil de précomptage

Décision :

Le seuil de précomptage est obligatoire pour toute nouvelle campagne d'inventaire au compas.

Il est choisi explicitement par le gestionnaire forestier.

Il faut conserver :
- La valeur du seuil.
- Son unité.
- La hauteur de référence du diamètre.
- La convention d'inclusion ou d'exclusion à la borne.
- Le protocole d'inventaire concerné.

Aucune valeur universelle ne doit être imposée automatiquement.

Les campagnes historiques dont le seuil est inconnu doivent être conservées.

Il est interdit d'inventer un seuil pour les données anciennes.

Les calculs et extrapolations qui nécessitent un seuil fiable doivent être bloqués si cette donnée manque.

Les volumes des arbres effectivement mesurés peuvent être conservés lorsqu'ils sont calculables, mais ne doivent pas être
présentés abusivement comme représentatifs de tout le peuplement.

### D2C-D2 — Hauteur réelle de mesure du diamètre

Décision :

Conserver systématiquement :
- Le diamètre relevé.
- La hauteur nominale du protocole.
- La hauteur réellement utilisée.
- Le motif de déplacement du point de mesure lorsqu'il existe.
- La convention et le protocole d'exception appliqués.

Une mesure réalisée à une hauteur différente de la hauteur nominale ne doit pas être transformée silencieusement en diamètre
à 1,30 m.

Les exceptions prévues par des protocoles forestiers documentés sont autorisées, sous réserve de leur compatibilité avec les
calculs effectués.

Lorsqu'aucune règle applicable ne justifie l'utilisation du diamètre, bloquer les calculs concernés et afficher le motif.

Les corrections mathématiques fondées sur la décroissance de la tige sont reportées à une phase scientifique dédiée.

### D2C-D3 — Classes de diamètre et seuil

Décision :

La convention habituelle du gestionnaire repose sur des classes de diamètre de 5 cm, centrées sur leur diamètre nominal.

Exemples :

| Classe | Borne inférieure incluse | Borne supérieure exclue |
|---|---|---|
| 10 | 7,5 cm | 12,5 cm |
| 15 | 12,5 cm | 17,5 cm |
| 20 | 17,5 cm | 22,5 cm |
| 25 | 22,5 cm | 27,5 cm |
| 30 | 27,5 cm | 32,5 cm |
| 35 | 32,5 cm | 37,5 cm |
| 40 | 37,5 cm | 42,5 cm |
| 45 | 42,5 cm | 47,5 cm |

Cette convention doit être correctement représentée dans le code.

L'application peut également accepter d'autres conventions documentées, sans écraser celle du gestionnaire.

Si le seuil de précomptage coïncide avec une borne, comme 17,5 cm pour la classe 20, il n'y a pas de chevauchement.

Si le seuil traverse une classe, comme 20 cm à l'intérieur de la classe 20, l'application doit :
- Détecter le chevauchement.
- Rechercher une règle explicite du protocole.
- Appliquer cette règle uniquement si elle correspond au relevé effectué.
- Sinon, déclarer non évaluables les indicateurs dépendant de la répartition inconnue.

Lors de la préparation des campagnes, aider le gestionnaire à éviter les classes incompatibles avec le seuil, sans modifier
silencieusement sa convention de terrain.

### D2C-D4 — Diamètre représentatif de classe

Décision :

Lorsqu'un diamètre individuel exact existe, il doit rester la donnée prioritaire.

Pour un inventaire par classes, un diamètre représentatif peut être utilisé uniquement si :
- Une convention ACTIVE et documentée le définit.
- Le gestionnaire accepte explicitement son application au cubage.
- Les paramètres complémentaires exigés par le tarif sont disponibles ou justifiés.
- Le résultat est identifié comme une estimation.

Exemple : le diamètre représentatif d'une classe 35 peut être 35 cm si la convention active le prévoit.

Ne jamais remplacer silencieusement un diamètre individuel par le centre de classe.

Prévoir ultérieurement une étude des écarts entre cubage individuel et cubage par classes.

Les calculs internes ne doivent pas arrondir artificiellement les diamètres.

### D2C-D5 — Sélection de plusieurs tarifs

Décision :

Le gestionnaire peut sélectionner explicitement les tarifs :
- Par essence.
- Par groupe d'essences.
- Par ensemble d'arbres défini.
- Pour le « Reste des arbres ».

La fonction « Reste des arbres » désigne uniquement les arbres qui ne sont pas déjà couverts par une affectation de référence.

L'application doit :
- Afficher les arbres concernés.
- Vérifier l'applicabilité de chaque tarif.
- Signaler toute ambiguïté ou chevauchement.
- Empêcher le double comptage.
- Interdire les substitutions silencieuses de tarif.

Un arbre ne doit contribuer qu'une seule fois au volume de référence.

Les calculs comparatifs peuvent utiliser plusieurs méthodes, mais doivent rester séparés des résultats officiels retenus par
le gestionnaire.

### D2C-D6 — Fiabilité scientifique minimale

Décision :

Cinq exigences doivent être respectées avant l'activation d'une méthode comme scientifiquement validée.

**1. Source vérifiée**

Identifier la publication, le barème ou les données originales, avec une provenance documentée.

**2. Définition précise du volume**

Connaître la nature du volume, le traitement de l'écorce et la découpe applicable.

Une information essentielle ne peut pas rester `UNSPECIFIED` pour un tarif scientifiquement validé.

**3. Domaine de validité**

Connaître les essences, diamètres, hauteurs et autres conditions d'utilisation applicables.

**4. Vérification mathématique**

Disposer de contrôles numériques indépendants et de résultats reproductibles.

**5. Provenance et droits**

Conserver la référence, la version, les droits et l'identité des responsables de vérification.

Trois statuts fonctionnels sont retenus :

- **BROUILLON :** conservation et étude, sans résultat officiel.
- **EXPÉRIMENTAL :** simulations internes explicitement identifiées, jamais présentées comme des résultats validés.
- **VALIDÉ :** calculs autorisés pour les usages prévus, dans les limites scientifiques et juridiques établies.

Une validation humaine ne suffit pas, à elle seule, à garantir la validité scientifique.

Les droits de diffusion doivent être contrôlés séparément de la validité scientifique.

Adapter les statuts techniques existants à cette décision sans créer inutilement un second système concurrent.

### D2C-D7 — Convention d'écorce et comparabilité

Décision explicite du gestionnaire :

**La convention d'écorce est choisie une seule fois au début de chaque campagne d'inventaire.**

Prévoir trois profils :

#### Profil habituel du gestionnaire

- Feuillus : sur écorce.
- Résineux : sous écorce.

#### Profil IGN — bois fort tige

- Feuillus : sur écorce.
- Résineux : sur écorce.

#### Profil personnalisé

Le gestionnaire définit les conventions applicables aux catégories ou essences concernées.

Le profil choisi doit être conservé avec la campagne.

Ne pas demander de ressaisir inutilement la convention pour chaque arbre.

Le profil habituel est une préférence de travail du gestionnaire, pas une loi scientifique universelle.

**Protection fondamentale :**

Le tarif sélectionné doit réellement calculer un volume compatible avec cette convention.

La sélection d'un profil ne transforme pas automatiquement un volume sur écorce en volume sous écorce.

Aucune conversion ne doit être inventée.

Lorsque les méthodes et les conventions sont incompatibles, signaler le problème et empêcher les calculs injustifiés.

Concernant la comparaison de volumes :
- Conserver leurs définitions et paramètres.
- Afficher les résultats séparément lorsque leurs conventions diffèrent.
- Ne pas présenter un écart comme une différence scientifique entre méthodes si leurs volumes ne sont pas comparables.
- Ne jamais remplacer automatiquement le tarif de référence.

**Précision :** le choix du profil en début de campagne est explicitement validé. Les règles détaillées de comparaison B+C
discutées précédemment n'ont pas fait l'objet d'une validation indépendante aussi explicite. Les documenter comme garde-fous
proposés et signaler tout arbitrage complémentaire nécessaire, sans présenter ces détails comme une validation implicite de
l'utilisateur.

> Note d'enregistrement : les règles « B + C » sont celles de l'annexe (D2C-D7) : (b) écart chiffré interdit si l'écorce n'est
> pas précisée ; (c) affichage obligatoire des définitions côte à côte. Elles restent des **garde-fous proposés, non validés**
> (question R-01, § 4).

### D2C-D8 — Agrégats incomplets

Décision :

Lorsqu'une partie des arbres ne peut pas être cubée, conserver les volumes calculables, mais les afficher comme des résultats
partiels.

Indiquer :
- Le nombre d'arbres inventoriés.
- Le nombre d'arbres cubés.
- Le nombre d'arbres non cubés.
- Les raisons de l'absence de calcul.
- Le volume correspondant uniquement aux arbres cubés.
- Les limites de représentativité.

Ne jamais présenter un total partiel comme le volume total complet d'un peuplement.

Aucune extrapolation injustifiée à l'hectare, à l'unité de gestion ou à la propriété ne doit être autorisée.

Un résultat inconnu n'est pas égal à zéro.

Préserver les données pour pouvoir compléter les calculs ultérieurement.

### D2C-D9 — Précision des résultats

Décision explicite :

**Tous les volumes doivent être affichés avec exactement trois chiffres après la virgule.**

Exemples :
- Volume individuel : 1,847 m³.
- Volume d'une classe : 24,365 m³.
- Volume d'un peuplement : 456,789 m³.
- Volume d'une unité de gestion : 1 254,320 m³.
- Volume à l'hectare : 185,475 m³/ha.

La règle vaut pour les écrans, les tableaux, les rapports et les exports PSG.

Conserver la précision interne des calculs.

Ne pas arrondir les valeurs intermédiaires sauf lorsqu'une méthode scientifique exige explicitement un arrondi particulier.

Les totaux sont calculés à partir des résultats internes, puis arrondis pour la présentation.

La précision d'affichage des diamètres, hauteurs et surfaces terrières reste à définir selon les protocoles et les besoins ;
ne pas inventer une décision globale non prise.

### D2C-D10 — Mètres cubes et stères

Décision :

Distinguer clairement :
- Le m³ de bois plein.
- Le stère de bois empilé.

Ne pas considérer les deux grandeurs comme équivalentes.

Une conversion facultative peut être proposée si le gestionnaire renseigne un coefficient :
- Explicitement choisi.
- Adapté au contexte.
- Justifié par une source ou une méthode vérifiable.
- Conservé avec le résultat.

Aucune conversion automatique universelle.

Les résultats doivent conserver leur unité d'origine et, si une conversion a été effectuée, toutes les informations
nécessaires pour la reproduire.

### D2C-D11 — Correspondance base de données → moteur

Décision :

Préparer une liaison contrôlée entre :
- Propriété.
- Parcelles forestières.
- Unités de gestion et peuplements.
- Campagnes d'inventaire.
- Placettes.
- Arbres individuels ou classes.
- Mesures.
- Choix des tarifs.
- Résultats de cubage.

Vérifier explicitement les correspondances du modèle SQL existant.

Ne pas inventer une relation qui n'existe pas.

La surface utilisée comme référence pour les calculs à l'hectare doit être une **surface horizontale**.

Ne pas supposer qu'une valeur historique enregistrée dans `area_entered_ha` représente nécessairement une surface horizontale
sans vérification.

La correction de pente sera développée dans une étape dédiée.

Conserver, lorsque c'est pertinent :
- La surface initiale.
- Sa nature.
- La pente mesurée.
- La provenance et la méthode de correction.
- La surface horizontale validée.

Distinguer clairement inventaire en plein et inventaire par échantillonnage.

Vérifier le protocole et les conditions d'extrapolation.

Empêcher le double comptage entre placettes, peuplements, unités de gestion et propriété.

Ne pas calculer de total complet ou de volume à l'hectare lorsque les données nécessaires sont insuffisantes.

Avant D2c.4, établir un tableau complet des correspondances techniques avec les colonnes et relations réellement présentes.

### D2C-D12 — Numéro de tarif Schaeffer

Décision :

Le numéro de tarif doit toujours être choisi explicitement par le gestionnaire.

Aucun numéro choisi automatiquement.

Prévoir :
- Une sélection manuelle.
- Une aide au calage fondée sur des sources vérifiées.
- L'affichage des paramètres et des limites du tarif.
- La conservation du numéro sélectionné avec chaque calcul.

Les plages de numéros doivent dépendre du barème documenté.

Ne pas imposer arbitrairement une plage universelle.

Ne pas utiliser une règle de calage non vérifiée comme une règle scientifique certaine.

Prévoir ultérieurement un module de calage à partir d'arbres échantillons, avec méthodologie scientifique spécifique.

Ce module avancé ne doit pas être confondu avec la sélection manuelle actuelle.

### D2C-D13 — Arbres limites au compas

Décision :

Pour les arbres situés à la limite d'une placette, le forestier applique le protocole de terrain retenu.

Conserver :
- Le statut d'arbre limite lorsque nécessaire.
- La décision retenu / exclu.
- La justification.
- Le protocole utilisé.
- Les observations ou mesures utiles.

Ne jamais ajouter ou supprimer silencieusement un arbre lors du cubage.

Prévoir ultérieurement une aide automatisée fondée sur des protocoles documentés.

---

## 2. Questions techniques validées (Q-T1 à Q-T6)

### Q-T1 — Définition du volume liée au tarif

Décision :

Choisir l'option A.

Chaque version documentée d'un tarif possède une définition précise du volume qu'elle permet de calculer.

Cette définition appartient à la fiche du tarif, et non à un champ arbitraire renseigné à chaque calcul.

Conserver notamment :
- Nature du volume.
- Convention d'écorce.
- Découpe.
- Source.
- Version.
- Conditions de calage et de validité.

Un gestionnaire peut ajouter ses propres tarifs documentés.

Il ne peut pas changer librement la nature du volume sans justification scientifique.

### Q-T2 — Schaeffer intermédiaire

Décision :

Conserver Schaeffer intermédiaire dans le catalogue documentaire.

Ne pas l'activer.

L'anomalie numérique constatée autour de 45 cm doit rester consignée et être vérifiée par une source fiable.

Ne pas corriger la formule par intuition.

Une formule non validée ne doit jamais être distribuée comme tarif professionnel opérationnel.

### Q-T3 — Nouvelles données dendrométriques

Décision :

Prévoir les données suivantes :

- Hauteur de découpe ou hauteur marchande.
- Circonférence réellement mesurée à 1,30 m.
- Décroissance métrique (DMM).
- Provenance des mesures.

Pour la provenance, distinguer :
- Mesurée sur le terrain.
- Estimée.
- Calculée.
- Importée.

Conserver les unités, méthodes et informations nécessaires à la traçabilité.

Ces champs restent facultatifs pour les inventaires ordinaires au compas.

Ils ne deviennent obligatoires que lorsqu'une méthode de cubage sélectionnée en a effectivement besoin.

L'intégration technique se fera dans une étape dédiée, avec une migration compatible avec les données existantes.

Ne pas rendre les fiches de terrain inutilement complexes.

### Q-T4 — Barèmes personnels

Décision :

Autoriser les gestionnaires à ajouter leurs propres barèmes.

Conserver :
- Le document source.
- L'auteur.
- La date.
- La version.
- Les droits d'utilisation.
- La définition du volume.
- Les paramètres.
- Les contrôles mathématiques.
- L'identité de la personne ayant saisi.
- L'identité de la personne ayant vérifié.
- L'historique des modifications.

Prévoir des valeurs de contrôle représentatives, notamment trois valeurs indépendantes lorsque la méthode s'y prête.

Un gestionnaire indépendant peut effectuer lui-même la saisie et la vérification.

Cette situation doit rester visible et traçable.

La vérification par le gestionnaire n'entraîne pas automatiquement une validation scientifique.

Appliquer les exigences D2C-D6 avant toute activation en statut VALIDÉ.

### Q-T5 — Ancien moteur `dendro`

Décision :

Conserver provisoirement l'ancien moteur pour préserver les résultats historiques validés.

Interdire son mécanisme de sélection automatique de tarif dans tous les nouveaux parcours de cubage.

Ajouter des tests de garde détectant les appels interdits.

Tous les nouveaux parcours doivent utiliser le mécanisme de sélection explicite.

Documenter l'ancien chemin comme déprécié pour les nouveaux calculs.

Préparer progressivement sa migration ou sa suppression.

Ne pas casser les résultats historiques du domaine des Combes ni les preuves de non-régression.

La neutralisation du risque doit être effective avant de brancher l'orchestrateur D2c.4.

### Q-T6 — Droits des tarifs tiers

Décision :

Prévoir deux catégories distinctes.

**1. Tarifs intégrés à l'application**

Uniquement lorsqu'une base juridique compatible avec leur distribution et leur usage est établie.

**2. Bibliothèque personnelle de barèmes**

Permettre l'ajout de barèmes lorsque le gestionnaire possède les droits nécessaires à l'utilisation envisagée.

Conserver les preuves de provenance et les autorisations.

Ne jamais considérer le simple achat d'un ouvrage comme une autorisation automatique de reproduction, d'intégration
professionnelle ou de redistribution.

Ne jamais redistribuer un barème tiers sans autorisation compatible.

Les droits d'utilisation interne et de diffusion doivent être distingués.

Les barèmes dont la situation juridique est incertaine restent inactifs.

---

## 3. Écarts entre les décisions et le code actuel (`1f8964d`) — constat, rien n'est modifié

Légende : **conforme** = déjà assuré par le code ; **partiel** = une partie existe ; **absent** = à développer ;
**conflit** = le code actuel contredit la décision.

| Décision | Existant vérifié (fichier, objet) | Écart | Nature |
|---|---|---|---|
| D2C-D1 | `ref.measurement_profile_threshold` (0034) : valeur, unité, grandeur (DIAMETER / CIRCUMFERENCE / CLASS_LABEL), opérateur GTE / GT / UNKNOWN, périmètre, source ; profil lié à `ref.inventory_protocol_version` ; hauteur nominale dans `ref.inventory_measurement_profile` ; moteur compas : seuil `UNDECLARED` → population = arbres relevés, aucune extrapolation (`perHaContext`) | `inv.inventory_campaign.primary_protocol_version_id` **facultatif** : rien n'impose un seuil à une **nouvelle** campagne ; aucune distinction campagne nouvelle / historique ; l'opérateur `UNKNOWN` n'est pas traité comme bloquant par le moteur (il ne reçoit que GTE / GT) ; seuil en circonférence non converti vers le moteur | partiel |
| D2C-D2 | `inv.tree_measurement.dbh_measure_height_m` ; `inv.tree_measurement_detail.height_status` (NOMINAL / ACTUAL / UNKNOWN), `non_standard_reason` (FORK, DEFECT_AT_HEIGHT, OTHER) + commentaire ; moteur : hauteur ≠ nominale → `MEASUREMENT_HEIGHT_MISMATCH`, aucune correction | aucune **règle d'exception de protocole** (quelles exceptions sont admises, pour quels calculs) ni en base ni dans le moteur ; le moteur compare les hauteurs par égalité stricte ; le motif n'est pas transmis au moteur | partiel |
| D2C-D3 | `ref.dbh_class_convention_value.min_cm` / `max_cm` (0010) ; moteur : classe = `min ≤ d < max` (borne inférieure incluse, supérieure exclue — conforme aux exemples) ; classe à cheval sur le seuil → `CLASS_STRADDLES_THRESHOLD`, extrapolation bloquée | l'inclusion des bornes est **implicite** (non écrite en base) ; aucune **règle de protocole** pour une classe traversée ; aucune aide à la préparation des campagnes ; cas « seuil = borne » conforme seulement avec l'opérateur GTE (voir R-03) | partiel |
| D2C-D4 | moteur compas : diamètre mesuré prioritaire, représentatif seulement par convention ACTIVE, marqué `approximation` ; cubage : `CLASS_REPRESENTATIVE_NOT_ACCEPTED`, `HEIGHT_REQUIRED_NOT_MEASURED` ; aucun arrondi de diamètre ; `representative_dbh_cm` dans `[min, max)` | étude des écarts individuel / classes : à prévoir | conforme (sauf étude) |
| D2C-D5 | `AssignmentScope` = `ALL_TREES`, `SPECIES` (liste de codes), `TREE_GROUP` ; chevauchement → `SELECTION_AMBIGUOUS` ; un volume par arbre ; `compareCubage` entre exécutions distinctes | **« Reste des arbres » absent** ; groupe d'essences nommé absent (liste de codes seulement) ; aucune notion d'**affectation / exécution de référence** distincte des calculs comparatifs | partiel |
| D2C-D6 | statuts techniques : cycle `DRAFT / ACTIVE / ARCHIVED` + `scientific_status` (6 valeurs) + droits + diffusion séparés ; contrôles rejoués à chaque calcul ; `created_by`, `activated_at` | **conflit** : `HUMAN_VALIDATED` seul suffit aujourd'hui au calcul ; `PROVIDED_BY_MANAGER` (tarif local) aussi ; écorce `UNSPECIFIED` admise ; pas de statut EXPÉRIMENTAL ; pas d'identité du vérificateur (`activated_by` / `verified_by` absents) ; domaine de validité non obligatoire pour chaque entrée | conflit |
| D2C-D7 | `ref.species.species_group` = `conifer` / `broadleaf` (0004) ; écorce portée par la définition de la méthode (`OVER_BARK`, `UNDER_BARK`, `UNSPECIFIED`) ; comparaison : écart seulement à définition identique, avertissement si `UNSPECIFIED` | **aucun profil d'écorce de campagne** ; aucun contrôle méthode ↔ profil ; essence absente ou inconnue → catégorie inconnue (à bloquer) ; règles B + C non validées (R-01) | absent |
| D2C-D8 | moteur : aucun total partiel (`TREE_VOLUMES_NON_EVALUABLE`, liste par motif) ; inconnu ≠ 0 ; exécutions immuables | **conflit** : la décision demande un total partiel libellé (effectifs, motifs, limites) ; le moteur le refuse | conflit |
| D2C-D9 | moteur sans arrondi ; démonstration : 3 chiffres **significatifs** (`tooling/inventory/demo-compas-cubage.ts`) | règle d'affichage « exactement 3 décimales » absente ; aucun mécanisme pour un arrondi **prescrit par une méthode** | conflit (démonstration) / absent |
| D2C-D10 | stère jamais converti (moteur) ; aucune unité stère trouvée dans `@foret/units` | conversion facultative avec coefficient sourcé et conservé : absente | partiel |
| D2C-D11 | voir tableau des correspondances, `5D_D2C_PLAN_INTEGRATION_TARIFS.md` § 3 : campagne → propriété ; placette → campagne ; révision de placette → strate (libellé), protocole, `area_entered_ha`, `slope_pct_entered`, `area_fraction_entered` ; **aucune relation placette → UG / peuplement / parcelle** ; lien UG ↔ campagne seulement via `inv.stand_state` | relation placette → UG à créer par décision humaine (R-05) ; nature de la surface non enregistrée ; moteur compas : `AreaBasis` existe (HORIZONTAL / ALONG_SLOPE_UNCORRECTED / UNKNOWN) | partiel |
| D2C-D12 | numéro = `SELECTION_PARAMETER` fourni par le choix, cité dans l'exécution ; bornes par entrée (`ValidityBound`) | aide au calage, affichage des limites : absents ; plages à saisir par fiche (aucune plage universelle dans le code) | partiel |
| D2C-D13 | `inv.tree_measurement_detail.borderline_observation` (NONE, RELASCOPE_TANGENT, PROTOCOL_LIMIT_TREE) ; `ref.measurement_profile_borderline_rule` | décision **retenu / exclu** et justification par arbre : absentes ; moteur compas : aucune donnée d'arbre limite | partiel |
| Q-T1 | définition du volume portée par la version de méthode (`VolumeDefinition`) | « conditions de calage » : pas de champ dédié ; nature « volume aménagement » absente de `VOLUME_KINDS` (`OTHER` + libellé) | conforme sur le principe |
| Q-T2 | aucune méthode chargée | fiche `NOT_LOADED` à créer, anomalie A-01 citée | conforme |
| Q-T3 | `tree_measurement_detail` : grandeur mesurée `CIRCUMFERENCE` + valeur brute + unité (C1,30 mesurée **déjà stockable**) ; moteur cubage : entrées `DBH`, `TOTAL_HEIGHT`, `SELECTION_PARAMETER` | hauteur de découpe, DMM, provenance (mesurée / estimée / calculée / importée) absentes ; hauteur totale sans provenance | partiel |
| Q-T4 | `LOCAL_TARIFF`, `OWN_DATA`, `PROVIDED_BY_MANAGER`, versions immuables, audit, valeurs de contrôle | identité du vérificateur, signalement « saisi et vérifié par la même personne », preuve d'autorisation (pièce jointe) absents ; `PROVIDED_BY_MANAGER` permet le calcul (conflit avec D2C-D6) | partiel / conflit |
| Q-T5 | `dendro.computeVolume` → `selectTariff` automatique ; appelants : tests de `dendro`, test `caliper-inventory/test/caliper.test.ts` (`computeInventoryUnit`) ; aucun outil de production | test de garde absent ; dépréciation non documentée dans le code | absent |
| Q-T6 | portée `platform` / `organization` ; droits et diffusion distincts | preuve d'autorisation non stockée ; statut « juridiquement incertain » = `UNKNOWN` (déjà bloquant) | partiel |

Coexistence des catalogues : `ref.volume_tariff_version` (0010) n'a aucun tarif réel et alimente encore les gardes de 4C
(v_ha `NOT_COMPUTABLE`). Aucune décision ne le traite explicitement ; proposition à confirmer (R-11) : ne plus y inscrire de
tarif, tout tarif réel allant dans `ref.volume_method_version` (0036).

## 4. Points réellement non résolus (à arbitrer ; aucune réponse présumée)

| Id | Question | Origine | Bloque |
|---|---|---|---|
| R-01 | Les règles détaillées de comparaison « B + C » (écart chiffré interdit si écorce non précisée ; définitions affichées côte à côte) sont-elles retenues ? | D2C-D7, précision de François | **VALIDÉE le 2026-12-07** (§ 4 ter) |
| R-02 | Profil habituel « résineux sous écorce » : aucune méthode documentée à ce jour ne calcule un volume résineux **sous écorce** ; les résineux d'une campagne au profil habituel seront donc non cubables tant qu'un tel tarif n'existe pas. Faut-il le confirmer tel quel ? | D2C-D7 × audit § 6 | **VALIDÉE le 2026-12-07** (§ 4 quater) |
| R-03 | Seuil égal à une borne avec l'opérateur « strictement supérieur » (GT) : un arbre de 17,5 cm est exclu mais appartient à la classe 20 ; le moteur déclare alors un chevauchement. La règle « pas de chevauchement » vaut-elle seulement pour « supérieur ou égal » (GTE) ? | D2C-D3 × D2C-D1 | **VALIDÉE le 2026-12-07** (§ 4 quater) |
| R-04 | Un total partiel (D2C-D8) peut-il être ramené à l'hectare **pour les seuls arbres cubés**, libellé, ou toute valeur à l'hectare est-elle interdite dès qu'un arbre n'est pas cubé ? | D2C-D8 | **VALIDÉE le 2026-12-07** (§ 4 ter) |
| R-05 | Comment créer le lien placette (ou strate) → UG / peuplement, absent du schéma : décision humaine par placette, par strate, ou par emprise cartographique ? | D2C-D11 | **VALIDÉE le 2026-12-07** (§ 4 quater) |
| R-06 | Correspondance des statuts : BROUILLON = `DRAFT` ; VALIDÉ = `ACTIVE` + 5 exigences D2C-D6 ; EXPÉRIMENTAL = `ACTIVE` + marque « expérimental » (à ajouter) ? Un tarif personnel vérifié par le gestionnaire seul est-il EXPÉRIMENTAL par défaut ? Les résultats EXPÉRIMENTAUX peuvent-ils figurer, marqués, dans un export PSG ou jamais ? | D2C-D6, Q-T4 | **VALIDÉE le 2026-10-15** (§ 4 bis) ; appliquée par le lot C |
| R-07 | Critère d'une « nouvelle » campagne (soumise au seuil obligatoire) : date de création après mise en service, statut, ou déclaration explicite ? | D2C-D1 | **VALIDÉE le 2026-10-15** (§ 4 bis) ; appliquée par le lot C |
| R-08 | Nature du volume des fiches Schaeffer : les sources divergent (aménagement, total, bois fort, bois d'œuvre ; audit A-06). Quelle(s) fiche(s) créer, et avec quelle source de calage ? Sans réponse, elles restent BROUILLON. | Q-T1, D2C-D6 | lot E (activation) |
| R-09 | Arrondi prescrit par une méthode : **le principe est tranché par D2C-D9** (aucun arrondi intermédiaire sauf exigence explicite d'une méthode) ; reste ouverte la **modalité technique** : le porter dans la fiche de méthode (règle, pas, moment de l'arrondi) — à confirmer. | D2C-D9 | **VALIDÉE le 2026-10-15** (§ 4 bis) ; appliquée par le lot C |
| R-10 | Stère : **la distinction m³ / stère est tranchée par D2C-D10** ; reste ouverte la **modalité technique** : ajouter le stère au référentiel d'unités avec une grandeur propre (volume empilé), distincte du m³ ? | D2C-D10 | **VALIDÉE le 2026-12-07** (§ 4 ter) |
| R-11 | Gel du catalogue 0010 pour les tarifs réels (voir § 3). | Q-T5 | **VALIDÉE le 2026-12-07** (§ 4 quater) |

Les questions R-06, R-07 et R-09 restent dans ce tableau pour l'historique ; leurs réponses sont au § 4 bis. Les autres
(R-01 à R-05, R-08, R-10, R-11) restent **ouvertes**.

## 4 bis. Questions validées par François le 2026-10-15 (R-06, R-07, R-09)

Arbitrages reçus avec la note « APPLICATION PSG — PHASE 5D-D2c — LOT C » ; mise en œuvre et limites :
`5D_D2C_LOT_C_CATALOGUE_PROTOCOLS.md`.

- **R-06 — trois dimensions distinctes** : statut scientifique (BROUILLON, EXPÉRIMENTAL, VALIDÉ), état technique (états
  existants adaptés), droits d'usage et de diffusion vérifiés indépendamment. BROUILLON : aucun usage professionnel.
  EXPÉRIMENTAL : simulations internes traçables seulement, strictement exclues des volumes de référence, des totaux officiels,
  des volumes officiels à l'hectare, des exports PSG officiels et des décisions automatiques. VALIDÉ : seulement si les cinq
  exigences D2C-D6 sont satisfaites, avec les droits, l'état technique et le choix explicite. Les identités du responsable de
  saisie et du vérificateur sont conservées ; l'auto-vérification est permise mais n'emporte aucune validation automatique.
  Aucune requalification silencieuse d'anciennes méthodes ; aucune empreinte ni aucun calcul historique réécrit.
- **R-07 — campagnes** : une nouvelle campagne est une nouvelle acquisition sur le terrain, non une date de création ; un
  inventaire historique importé reste historique. Une nouvelle mesure exige seuil, unité, opérateur, convention d'inclusion,
  hauteur de référence, protocole et convention d'écorce. Reprise traçable ; changement de protocole = nouvelle version
  justifiée ; jamais de mélange de seuils. Une correction n'est pas une nouvelle acquisition. Classes de 5 cm centrées : la
  classe 20 vaut [17,5 ; 22,5[ (R-03 reste ouverte).
- **R-09 — arrondis** : arrondis scientifiques par version de méthode, documentés, sourcés, versionnés, appliqués au bon
  stade ; aucun arrondi intermédiaire inventé. Affichage d'exactement 3 décimales pour tout volume, zéros finaux conservés ;
  formatage séparé du calcul ; totaux calculés avant formatage. Pas de changement global du formatage des anciens résultats
  figés.

## 4 ter. Décisions de François du 2026-12-07 (mode autonome)

Questions posées en un seul message, chacune avec une recommandation ; réponse de François : « 1 ok 2 ok 3 ok 4 ok 5 ok 6 ok
7 ok » (2026-12-07). Chaque décision reprend **exactement** la recommandation proposée :

1. **Arbre ajouté tardivement (lot C)** : la limite est acceptée en base (aucune garde sur `inv.tree_measurement`, empreintes
   historiques D2B1-00d et D2C-00e inchangées) ; la détection de ces arbres est ajoutée au moteur au lot F (D2c.4).
2. **Volumes saisis manuellement** : jamais désignables comme volume de référence (comportement du lot C confirmé : moteur
   `MANUAL_VOLUMES_NOT_QUALIFIED`, base 0037).
3. **Provenance des entrées (lot D, Q-T3)** : la fiche de la méthode décide (`acceptedProvenance`) ; si elle ne restreint rien,
   le volume est calculé, la provenance est tracée et le résultat est signalé « entrée non mesurée sur le terrain »
   (`INPUTS_NOT_FIELD_MEASURED`) ; l'admissibilité comme référence n'en est pas modifiée.
4. **R-04 — VALIDÉE** : aucune valeur à l'hectare dès qu'un arbre de la population n'est pas cubé ; seul le total partiel des
   arbres cubés est restitué, en m³, libellé « partiel ».
5. **R-10 — VALIDÉE** : le stère entre au référentiel d'unités avec une grandeur propre (volume empilé), jamais convertie
   automatiquement ; conversion seulement avec un coefficient choisi, sourcé et conservé avec le résultat.
6. **R-01 — VALIDÉE** : règles de comparaison « B + C » retenues : aucun écart chiffré quand l'écorce n'est pas précisée ;
   définitions affichées côte à côte.
7. **Droits Schaeffer (lot E)** : fiches Schaeffer rapide et lent enregistrées en BROUILLON avec droits « inconnus » (donc
   inutilisables) jusqu'à ce que François indique le statut de droits retenu ; le statut de droits reste **ouvert**.

**Précision de R-10 (2026-12-07, réponse « A » de François)** : ajouter le stère à `ref.unit` aurait modifié 8 tests historiques
(22 unités) dont une empreinte (C2b2a) ; le stère reçoit donc un **référentiel propre** (« unités de volume empilé »), distinct
de `ref.unit`, sans facteur de conversion ; aucun test historique ni aucune empreinte n'est touché.

Restent ouvertes : R-02, R-03, R-05, R-08, R-11, et le statut de droits des formules Schaeffer.

## 4 quater. Décisions de François du 2026-12-07 au soir

- **R-05 — VALIDÉE (option A)** : le lien placette → UG est une décision humaine **par placette** (version d'UG, motif, auteur,
  date ; correction par une nouvelle décision) ; application possible à toute une strate en une fois, qui enregistre une décision
  par placette ; la position cartographique n'est qu'une **suggestion**, jamais appliquée automatiquement.
- **Volumes par UG en échantillonnage (lot F)** : volume **à l'hectare** d'une UG = estimateur déclaré par le protocole (4C),
  appliqué aux seules placettes rattachées à l'UG, avec le nombre de placettes signalé (aucun seuil inventé ; erreur-type non
  calculable sous deux placettes) ; **aucun volume total d'UG** (à l'hectare × surface) tant que François n'a pas validé la
  surface de l'UG. Inventaire en plein : somme des arbres, sans extrapolation.
- **R-02 — VALIDÉE** : au profil habituel, les résineux restent non cubables tant qu'aucun tarif validé « sous écorce »
  n'existe ; aucune conversion d'écorce.
- **R-03 — VALIDÉE** : la règle « pas de chevauchement » ne vaut que pour l'opérateur « supérieur ou égal » ; avec
  « strictement supérieur », une classe dont la borne égale le seuil est traversée : non évaluable sauf règle de protocole.
- **R-11 — VALIDÉE** : le catalogue 0010 est gelé pour les tarifs réels (lecture pour l'historique) ; tous les tarifs réels vont
  dans le catalogue 0036 + 0037.
- **Droits des formules Schaeffer** : « usage interne autorisé », non diffusable ; à revoir avant toute commercialisation.
- **Lot G2** : restitution sous forme de **fichiers** (CSV et texte pour la partie « volumes » du PSG), sans écran ni API.
- **Pratique de François** (information, pas une règle) : il corrige déjà la surface de ses placettes pour la pente ; il utilise
  en pratique les tarifs **Chaudé 11 à 14** (ouvrage protégé : saisie par lui-même au lot H, usage interne, jamais transcrite par
  l'assistant).
- **R-08 — reste OUVERTE** : une recherche demandée par François (2026-12-07) n'a trouvé aucune source qui fixe la nature du
  volume des tarifs Schaeffer ; les fiches restent BROUILLON.
- **Idée hors périmètre** (proposée par François, non réalisée) : correcteur de pente indiquant la taille de placette selon la
  pente → lot D2b.3, à proposer dans la suite, avec une méthode sourcée.

Restent ouvertes : **R-08**.

---

## 4 quinquies. Décisions de François du 2026-12-08 au matin

Recommandations présentées le 2026-12-08 à 2 h 20 (rapport de fin des lots H et G2), acceptées par François à 8 h 47 et 8 h 49
(« 1 ok 2 ok 3 ok 4 ok 5 ok », puis précision sur la qualité). Mode autonome.

- **Affectations placette → UG de 0011** (`inv.assignment_group` / `inv.assignment_target`) : le lien 0040 fait référence ;
  les groupes confirmés de 0011 sont présentés comme **suggestions** et toute divergence avec 0040 est **signalée** ; aucune
  affectation n'est créée ni modifiée automatiquement.
- **Aide à construire un barème personnel** depuis les arbres mesurés par le gestionnaire : pour chaque classe déclarée, la
  **moyenne arithmétique** des volumes mesurés ; effectif affiché par classe ; **aucun effectif minimum** imposé ; une classe
  sans arbre empêche le barème (aucune interpolation) ; le résultat est importé en **BROUILLON** (lot H), jamais activé
  automatiquement.
- **Fiche de martelage** : par arbre martelé, essence, diamètre à 1,30 m et hauteur seulement si elle est mesurée ; fiche =
  nombre d'arbres et volume par essence et par classe de diamètre, avec la méthode de cubage choisie, en fichier pour Excel.
  **Qualité** : chaque gestionnaire déclare **sa propre échelle** (codes, libellés, ordre) ; celle de François : A, B, BC, C, D,
  E ; la qualité est restituée telle quelle (effectifs et volumes par qualité), **jamais interprétée** (aucun effet sur le volume
  ni sur un prix). Usage « vente » ou « suivi » : non précisé ; le volume restitué est celui de la méthode (R-08 ouverte), jamais
  appelé « volume commercial ».
- **Stères** : la conversion (coefficient choisi par le gestionnaire, sens, source, justification, lot G1) est ajoutée aux
  fichiers pour Excel.
- **Dossiers `packages/*/node_modules`** générés par erreur (ignorés par Git) : suppression autorisée, faite le 2026-12-08.

Restent ouvertes : **R-08**.

---

## 4 sexies. Précision de François du 2026-12-08 après-midi (modèles d'échelle de qualité)

Proposition présentée après les recherches documentaires (`5D_D2C_RECHERCHES_DOCUMENTAIRES_2026-12-08.md`, § 1) : offrir des
modèles d'échelle tirés des normes NF EN 1316-1 (feuillus) et NF EN 1927 (résineux). Réponse de François à 13 h 11 : à faire plus
tard, « un mix de mon idée et de la tienne peut être top ». Appliqué au lot M3 (`5D_D2C_LOT_M3_MARTELAGE_PRATIQUE.md`) :

- l'échelle reste **celle que chaque gestionnaire déclare** (§ 4 quinquies inchangé) ;
- des **modèles facultatifs** servent de point de départ : codes de classe A à D et référence de la norme seulement (critères
  non reproduits, texte payant), mention « bois abattus ; sur pied, estimation du gestionnaire » ; le gestionnaire les complète
  (BC, E…) avant de déclarer ; un modèle n'est jamais appliqué automatiquement.

Restent ouvertes : **R-08**.

---

## Annexe — analyse préalable du 2026-10-12 (historique, remplacée par les arbitrages ci-dessus)

Les textes « proposition appliquée provisoirement » décrivent le comportement du code à `1f8964d` ; les
« recommandations » étaient des avis, **non validés** ; ce sont les § 1 et § 2 qui font foi.

### D2C-D1 — Seuil de précomptage non déclaré

- Texte : « Seuil de précomptage non déclaré » — proposition : « totaux des arbres relevés seulement, aucune extrapolation à
  l'hectare ».
- Enjeu : sans seuil connu, la population inventoriée est indéfinie ; une extrapolation à l'hectare serait biaisée vers le haut
  ou le bas sans qu'on le sache.
- Options : (a) statu quo ; (b) seuil par défaut imposé (ex. 7,5 cm IGN) ; (c) seuil exigé à la saisie de la campagne.
- Pour / contre : (a) sûr, mais aucun volume à l'hectare ; (b) pratique mais suppose une donnée non fournie ; (c) fiable,
  ajoute une contrainte de saisie.
- Recommandation : (c), en gardant (a) pour les campagnes existantes. Réponse requise : **oui**. Bloque : extrapolation à
  l'hectare et agrégats par UG (D2c.4).

### D2C-D2 — Diamètre mesuré à une hauteur réelle différente de la hauteur nominale

- Texte : « Diamètre mesuré à une hauteur réelle différente de la hauteur nominale » — proposition : « inutilisable pour G,
  classes, seuil et cubage (aucune correction de hauteur) ».
- Enjeu : tous les tarifs lus (Schaeffer, Chaudé, IGN) sont définis à 1,30 m ; une correction exigerait un modèle de
  décroissance non sourcé.
- Options : (a) statu quo ; (b) correction par une DMM déclarée ; (c) acceptation sous tolérance (ex. ± 10 cm) déclarée par le
  protocole.
- Pour / contre : (a) rigoureux, perte d'arbres ; (b) introduit un modèle ; (c) usuel sur le terrain, mais la tolérance doit
  être sourcée.
- Recommandation : (a), avec (c) seulement si le protocole de mesure D2b.1 déclare une tolérance. Réponse requise : **oui**.
  Bloque : orchestrateur D2c.4 (lecture des détails D2b.1).

### D2C-D3 — Lecture de classe à cheval sur le seuil

- Texte : « Lecture de classe à cheval sur le seuil » — proposition : « population non résolue → effectifs et extrapolation
  NON_EVALUABLE ; alternative : règle explicite du protocole ».
- Enjeu : une classe 5 cm contenant le seuil mélange arbres inventoriés et non inventoriés.
- Options : (a) statu quo ; (b) règle du protocole (classe incluse ou exclue) ; (c) imposer des bornes de classe alignées sur
  le seuil.
- Recommandation : (b) déclarée dans le profil de mesure ; (c) en conseil de saisie. Réponse requise : **oui**. Bloque :
  effectifs et volume à l'hectare des campagnes concernées.

### D2C-D4 — Diamètre représentatif de classe

- Texte : « Diamètre représentatif de classe » — proposition : « seulement convention ACTIVE (déjà en 4C) + acceptation
  explicite par simulation ; résultat marqué approximation ».
- Enjeu : les tarifs sont non linéaires en D (Schaeffer quadratique) ; le centre de classe sous-estime légèrement le volume
  moyen de la classe (inégalité de Jensen) — **à chiffrer**, non chiffré ici.
- Options : (a) statu quo ; (b) centre de classe par défaut ; (c) interdire le cubage par classe.
- Recommandation : (a). Réponse requise : **confirmation**. Bloque : cubage des inventaires par classes (marteloscope 4C).

### D2C-D5 — Préséance entre choix

- Texte : « Préséance entre choix (essence vs tous les arbres, groupe vs essence) » — proposition : « aucune : chevauchement =
  SELECTION_AMBIGUOUS ; alternative à décider : « le plus spécifique l'emporte », déclaré ».
- Enjeu : usage courant « un tarif par essence, un tarif général pour le reste ».
- Options : (a) statu quo ; (b) « le plus spécifique l'emporte », affiché dans le résultat ; (c) choix « tous les arbres sauf
  essences déjà couvertes » explicite.
- Pour / contre : (a) sûr mais lourd ; (b) commode, règle implicite ; (c) explicite et sans ambiguïté, modèle de choix à étendre.
- Recommandation : (c). Réponse requise : **oui**. Bloque : ergonomie du choix ; pas le calcul.

### D2C-D6 — Statut scientifique minimal

- Texte : « Statut scientifique minimal » — proposition : « SOURCE_VERIFIED ou HUMAN_VALIDATED ; tarif local
  PROVIDED_BY_MANAGER signalé ; à confirmer ».
- Enjeu : la recherche montre qu'aucune méthode n'atteint aujourd'hui une vérification complète (définition du volume
  dépendante du calage) ; Schaeffer rapide et lent ont une formule vérifiée (classe A).
- Options : (a) statu quo ; (b) exiger en plus une définition du volume non `UNSPECIFIED` ; (c) admettre `TRANSCRIBED_UNVERIFIED`
  en simulation non officielle.
- Recommandation : (a) + (b) ; refuser (c). Réponse requise : **oui**. Bloque : activation de toute méthode réelle.

### D2C-D7 — Comparabilité des volumes

- Texte : « Comparabilité des volumes » — proposition : « même nature, même écorce, même découpe ; écorce UNSPECIFIED : comparée
  avec avertissement — à confirmer ou à interdire ».
- Enjeu : Schaeffer calé en « aménagement » et IGN « bois fort tige » ne sont pas comparables ; l'écorce est rarement précisée
  dans les sources (Schaeffer, Chaudé, CRPF).
- Options : (a) statu quo ; (b) interdire l'écart chiffré si l'écorce est `UNSPECIFIED` ; (c) statu quo + affichage obligatoire
  des définitions côte à côte.
- Recommandation : (b) pour l'écart chiffré, (c) pour l'affichage. Réponse requise : **oui**. Bloque : comparaison entre tarifs.

### D2C-D8 — Agrégat incomplet

- Texte : « Agrégat incomplet » — proposition : « aucun total partiel ; alternative : total « sur arbres cubés » explicitement
  libellé ».
- Enjeu : un seul arbre hors domaine bloque le total de la placette.
- Options : (a) statu quo ; (b) total partiel libellé avec effectif et G non couverts ; (c) (b) interdit à l'hectare.
- Recommandation : (c) — total partiel libellé, jamais extrapolé. Réponse requise : **oui**. Bloque : restitution PSG.

### D2C-D9 — Précision de restitution

- Texte : « Précision de restitution » — proposition : « moteur sans arrondi ; démonstration à 3 chiffres significatifs ; règle
  d'affichage à fixer (par grandeur, selon la précision de mesure) ».
- Enjeu : Chaudé restitue en m³ à 3 décimales (S-01) ; le volume à l'hectare usuel est arrondi au m³.
- Options : (a) 3 chiffres significatifs partout ; (b) règle par grandeur (arbre : 3 décimales m³ ; hectare : 1 m³/ha ;
  propriété : 10 m³) ; (c) suivre la source de la méthode.
- Recommandation : (b), stockage sans arrondi. Réponse requise : **oui**. Bloque : interface et document PSG, pas le calcul.

### D2C-D10 — Stère

- Texte : « Stère » — proposition : « jamais converti ; unité de restitution d'un taillis à décider avec une source ».
- Enjeu : coefficients d'empilage très variables (0,45–0,77, eforOwn S-12) ; Chaudé publie un tarif de taillis (S-10, protégé).
- Options : (a) statu quo ; (b) conversion avec coefficient déclaré et sourcé par l'utilisateur, libellée.
- Recommandation : (a) jusqu'à une source ; (b) ensuite. Réponse requise : **oui** (taillis). Bloque : volumes de taillis.

### D2C-D11 — Correspondance base → moteur (D2c.4)

- Texte : « Correspondance base → moteur (D2c.4) » — proposition : « essence = interprétation confirmée du libellé ; seuil et
  hauteur nominale = profil de mesure D2b.1 ACTIVE ; hauteur de mesure = détail D2b.1 ; surface de placette : `area_entered_ha`
  est-elle horizontale ? ; classes = schéma + convention ; à valider avant tout orchestrateur ».
- Enjeu : condition préalable à tout calcul sur données stockées et à l'agrégation par placette, peuplement, UG, propriété
  (0036 ne lie qu'à la campagne et à l'arbre).
- Options : valider ligne à ligne ; pour la surface : (a) horizontale déclarée ; (b) correction de pente (nécessite la pente).
- Recommandation : valider la correspondance ; surface horizontale exigée (a). Réponse requise : **oui**. Bloque : **D2c.4
  entier**.

### D2C-D12 — Numéro de tarif

- Texte : « Numéro de tarif (tarifs à une entrée indexés) » — proposition : « paramètre fourni par l'utilisateur dans le
  choix ; son calage sur des hauteurs mesurées serait une méthode distincte, non implémentée ».
- Enjeu : les règles de calage (V50 = H/10 épicéa/sapin, V45 = H/10 hêtre, V55 mélèze ; S-05, S-06) sont rapportées, non
  vérifiées en source primaire ; le numéro détermine aussi la nature du volume (Q-T1).
- Options : (a) statu quo ; (b) aide au calage non contraignante affichée avec sa source ; (c) calage par cubage d'arbres
  échantillons (méthode distincte).
- Recommandation : (a) + (b) comme recommandation non contraignante. Réponse requise : **oui**. Bloque : ergonomie de Schaeffer.

### D2C-D13 — Arbres limites au compas

- Texte : « Arbres limites au compas » — proposition : « les arbres fournis sont ceux retenus sur le terrain ; règles d'arbre
  limite : D2b.x ».
- Enjeu : biais de bord sur placettes à surface fixe.
- Recommandation : statu quo jusqu'à D2b.x. Réponse requise : **confirmation**. Bloque : rien dans le cubage.

---

### Questions complémentaires issues de la recherche (devenues Q-T1 à Q-T6, arbitrées au § 2)

| Code | Question | Enjeu | Recommandation | Bloque |
|---|---|---|---|---|
| Q-T1 | Où porter la définition du volume d'un tarif indexé (Schaeffer, Algan) : dans la version de méthode (une méthode par nature de calage) ou dans le choix de l'utilisateur ? | la nature du volume dépend du calage (A-06) | une version par nature de calage déclarée (« Schaeffer rapide — calage bois fort tige ») ; aucun champ libre au choix | chargement de Schaeffer |
| Q-T2 | Exclure Schaeffer intermédiaire tant que A-01 est ouverte ? | anomalie −0,39 % | oui, classe D | — |
| Q-T3 | Ajouter les entrées hauteur de découpe / hauteur marchande, C1,30 mesurée et DMM ? | Chaudé, CNPF, IGN, DMM fixe | oui, par nouvelle version de spécification et nouvelle migration, après arbitrage | DMM fixe, barèmes propres à deux entrées |
| Q-T4 | Barèmes propres du gestionnaire : quelles preuves de provenance exiger ? | droits, traçabilité | document source, date, auteur, droits `OWN_DATA` ou accord écrit, valeurs de contrôle tirées du document | voie « barème propre » |
| Q-T5 | Neutraliser la sélection automatique de `dendro` ? | contournement du choix explicite | interdire l'appel de `computeVolume` par tout orchestrateur ; décision sur son avenir avant D2c.4 | D2c.4 |
| Q-T6 | Les tables Chaudé, Algan ou Lapasse acquises par François peuvent-elles être saisies pour son usage interne ? | droits d'auteur | seulement avec accord ou usage interne établi, `INTERNAL_USE_GRANTED`, diffusion `NOT_DIFFUSIBLE` | barèmes protégés |

### Tableau récapitulatif de l'analyse préalable (recommandations non validées, remplacées)

| Code | Recommandation | Réponse de François requise | Bloque |
|---|---|---|---|
| D2C-D1 | seuil exigé à la saisie ; statu quo sinon | oui | volume à l'hectare, agrégats UG |
| D2C-D2 | inutilisable ; tolérance seulement si protocole | oui | D2c.4 |
| D2C-D3 | règle du protocole | oui | effectifs à cheval sur le seuil |
| D2C-D4 | statu quo | confirmation | cubage par classes |
| D2C-D5 | choix « reste des arbres » explicite | oui | ergonomie du choix |
| D2C-D6 | statu quo + définition du volume précisée | oui | toute activation réelle |
| D2C-D7 | écart interdit si écorce non précisée ; définitions affichées | oui | comparaison |
| D2C-D8 | total partiel libellé, jamais extrapolé | oui | restitution PSG |
| D2C-D9 | règle par grandeur, stockage sans arrondi | oui | affichage |
| D2C-D10 | jamais converti jusqu'à une source | oui | taillis |
| D2C-D11 | valider la correspondance ; surface horizontale | oui | D2c.4 entier |
| D2C-D12 | numéro saisi ; aide au calage non contraignante | oui | Schaeffer |
| D2C-D13 | statu quo jusqu'à D2b.x | confirmation | — |
| Q-T1 à Q-T6 | voir tableau ci-dessus | oui | chargement des tarifs réels |
