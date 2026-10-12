# 5D-ARCH — Architecture métier forestière (document maître)

**5D-ARCH révision 2 — architecture confrontée aux documents de terrain sol / station / inventaire.**

**5D-ARCH révision 3 — architecture inventaire confrontée à ANALYSE_FICHE_INVENTAIRE.md.** La révision 3 est ciblée :
elle ne touche que la partie PEUPLEMENT / INVENTAIRE (§ 0.5, § 1.2, § 3 P9, § 5.2, § 6.3, § 15, § 16.4, § 17, § 18).
Les sections sol, flore, station et références sont inchangées. Elle ne valide toujours aucun modèle SQL.

Date : 2026-10-05. **Passe d'architecture seulement.** Ce document ne crée aucune migration, aucune table, aucun code,
aucune API, aucune interface, aucune règle et aucune donnée. Les noms d'objets proposés (`objet futur`) sont des noms de
travail ; ils seront fixés lot par lot (5D-B à 5D-F), chacun avec sa propre proposition de schéma soumise à validation.

La révision 2 **ne valide aucun modèle SQL** : elle confronte l'architecture métier aux fiches de terrain fournies et
vérifie, sur 16 autres guides CNPF, qu'elle est assez générale. Les propositions de la révision 1 ne sont pas
supprimées : chacune reçoit un statut (§ 0.3).

Documents liés :

- `5D_MATRICE_DONNEES_METIER.md` : chaque donnée, son niveau, sa nature, sa source, son objet futur et le lot
  responsable ; correspondances SOL, STATION et INVENTAIRE détaillées (révision 2) ;
- `5D_GAPS_SOURCES.md` : corpus et documents manquants, dont le **corpus flore forestière à constituer** ;
- `5D_A_CLOTURE.md` et `5D_A_REGISTRE_REFERENCES_CNPF.md` : les 632 références qui servent ici de cahier des besoins.

Question à laquelle répond ce document : quelles données l'application doit stocker, mesurer, calculer, diagnostiquer
et relier pour passer d'un relevé de terrain à un diagnostic forestier, puis à des itinéraires et des scénarios de
gestion justifiés ?

---

## 0. Sources étudiées

### 0.1 Sources de la révision 1 (inchangées)

- migrations 0001 à 0019 (schémas `core`, `inv`, `ref`, `corpus`, `audit`, `gov`) ;
- documents d'étape 4 (`4A_SCHEMA_PROPOSE.md`, `4C_ENGINE.md`, `CLOTURE_ETAPE4.md`) et d'étape 5
  (`ARCHITECTURE_CORPUS_REGLES.md`, `5A_SCHEMA_PROPOSE.md`, clôtures 5C et 5D-A) ;
- inventaire 5C du SRGS (`fr-bfc-srgs-2023.5c.json`) et inventaire 5D-A (632 relevés, 27 dimensions d'entrée) ;
- les deux guides CNPF verrouillés en 5D-A (Douglas, chênes blancs) ;
- données Combes : texte du PSG anonymisé (`data/combes/pages/p01–p21`), classeur d'inventaire (9 feuilles, une par
  type de peuplement), décisions de reconstruction du 2026-10-03.

### 0.2 Documents de terrain fournis en révision 2

Fichiers fournis par l'utilisateur le 2026-10-05 (copies numérisées ; aucune URL, aucune provenance web ; seules les
métadonnées effectivement présentes sont citées). **Aucun n'est verrouillé dans le corpus** : leur verrouillage
documentaire éventuel est une décision (D-20).

| Document | Forme | Métadonnées présentes | Auteur, date, éditeur écrits | Portée réelle | Limites |
| --- | --- | --- | --- | --- | --- |
| `RELEVE DES VARIABLES STATIONNELLES.pdf` (SHA-256 `c17c5437…94d5be`, 5 810 771 o.) | 1 page, photo d'une fiche papier vierge (Producer « iOS … Quartz PDFContext », création 2026-10-05) ; pas de couche texte : lue visuellement | numérisation seulement | **aucun** (ni auteur, ni organisme, ni date, ni version) | fiche de relevé : localisation, géomorphologie à trois échelles, position topographique au point de relevé, remarques ou croquis, tableau « relevé des variables floristiques » (n°, nom des espèces, ab/do) | aucune définition des classes, aucune méthode écrite, aucun vocabulaire pour « confinement » et « exposition » (cases libres), aucune échelle d'abondance-dominance écrite ; une page seulement (une suite éventuelle n'est pas fournie) |
| `Aide_releve_pedologique.pdf` (SHA-256 `487540ac…fbd3195`, 79 810 o.) | 1 page A4 paysage, couche texte | aucune (ni titre, ni auteur, ni producteur) | **aucun** | « Aide aux commentaires du relevé pédologique » : 12 rubriques (litière, profondeur, texture, éléments grossiers, structure, compacité, calcaire, hydromorphie, racines, pH, réserve utile, conclusion), chacune suivie de la liste de ce qu'elle permet de commenter | **ce n'est pas une fiche de description de profil** : ni horizons, ni couleur, ni classes, ni méthode, ni seuil ; c'est une aide à l'interprétation (variable → enjeux) |
| `FallbackPDF.pdf` (SHA-256 `b86d0924…af6a0`, 5 304 252 o.) | 1 page, photo (iOS) ; lue visuellement | numérisation seulement | écrit sur la page : « FIF - ENGREF Bernard JABIOL - 1990 » ; « d'après JAMAGNE et al. (BTI Ministère de l'Agriculture, n° 324-325, Nov.-Déc. 1977), cité et corrigé par D. BAIZE, 1988 » ; « Tableau dressé par le service de cartographie des sols de l'Aisne (MAUCORPS) » | table par **classe de texture** : humidité à la capacité au champ, au point de flétrissement, eau utile, densité apparente, réserve utile (mm/cm) | valeurs moyennes mesurées dans **un département** (Aisne) ; classes du « triangle de texture de l'Aisne (JAMAGNE) » ; capacité au champ mesurée à pF 2,5 (remarque écrite) ; **aucune valeur n'est reprise ici** |
| `CHARTS FOR ESTIMATING PROPORTIONS.pdf` (SHA-256 `afd1c73c…7047d`, 4 496 106 o.) | 1 page, photo (iOS) ; en-tête « ANNEXE 3 » | numérisation seulement | « Extrait de "Revised Standard Soil Color Chart" » | planches d'**estimation visuelle du pourcentage de taches ou d'éléments grossiers** dans le sol | l'annexe dont elle provient n'est pas fournie ; un texte transparaît depuis le verso (données climatiques) : illisible, **non exploité** |
| `ANALYSE_FICHE_INVENTAIRE.md` (`docs/step-4/ANALYSE_FICHE_INVENTAIRE.md` ; SHA-256 `46a3ff4a…88051b`, 12 671 o.) | Markdown, 157 lignes | aucune date ni auteur écrits ; le document dit avoir été rédigé avant tout chargement en base (« rien n'a été chargé ») | analyse du classeur `Fiche dinventaire.xlsx`, dont il cite le SHA-256 (`5a877820…60dd`, identique au fichier du dépôt) | contenu, protocole déduit, rattachements, anomalies, éléments exploitables, informations manquantes (§ 0.5) | **DISPONIBLE ; ÉTUDIÉ EN RÉVISION 3.** Source d'analyse du classeur d'inventaire Combes, ni protocole ni méthode officielle ; il sépare lui-même les faits constatés des conventions déduites. Les outils qu'il cite (`parse_fiche.py`, `out/comptages.csv`, `out/placettes.csv`) ne sont pas dans le dépôt. La révision 2 le déclarait à tort absent |

### 0.3 Les 16 autres guides CNPF (contrôle de généralité seulement)

Fichiers du dossier « CNPF ESSENCE » fournis le 2026-10-05 : cèdre, châtaignier, chêne rouge, épicéa commun, épicéa
de Sitka, feuillus précieux, hêtre, mélèzes, noyers, peuplier, pin d'Alep, pin maritime, pin sylvestre, pins noirs,
robiniers, sapin pectiné (les fichiers Douglas et chênes blancs du même dossier ont la même empreinte que ceux déjà
verrouillés). Usage strictement limité : vérifier que l'architecture couvre leurs besoins. **Aucune valeur n'est
transcrite, aucun lot 5D-A n'est créé, aucune entrée n'est ajoutée à l'inventaire 632.** Résultat au § 11.4.

### 0.4 Statut de chaque élément de la révision 1

Légende : **CONFIRMÉ** (une source de terrain le prévoit) ; **À CORRIGER** (la source montre une autre forme ou une
autre nature) ; **À COMPLÉTER** (la source ajoute une donnée) ; **NON COUVERT** (proposition V1 gardée, mais aucune des
sources de terrain n'en parle : elle repose sur les guides, le SRGS ou le modèle existant) ; **À DÉCIDER**.

| Élément V1 | Statut | Source et motif |
| --- | --- | --- |
| Enveloppe de provenance (auteur, date, lieu, n° de relevé) | CONFIRMÉ | fiche station : « AUTEUR », « DATE », « N° RELEVE », « FORET de », « Parcelle » |
| Position (point) | À COMPLÉTER | fiche station : « x= », « y= » et « CARTE » : coordonnées telles qu'écrites + carte de référence ; système de coordonnées non écrit (D-16) |
| Altitude (mesurée ou externe) | CONFIRMÉ | fiche station : « Altitude » ; méthode non écrite |
| Pente | CONFIRMÉ, précisé | fiche station : « % pente (au point d'obs.) » : pente au point, en %, distincte de la pente de placette d'inventaire |
| Exposition | CONFIRMÉ ; vocabulaire À DÉCIDER | fiche station : case libre « Exposition » (unité non écrite, D-17) |
| Position topographique, confinement, microrelief | **À CORRIGER** | la fiche sépare : géomorphologie (forme × échelle), situation sur le versant, profil en long, position le long des courbes de niveau, confinement. « Microrelief » n'y figure pas : remplacé par les deux variables écrites |
| Géomorphologie | **À COMPLÉTER** (absente de V1) | fiche station : formes cochées à l'échelle km, hm ou dam, plusieurs cases possibles |
| Bilan des circulations latérales | **À COMPLÉTER** ; nature À DÉCIDER | fiche station : « - / 0 / + » ; appréciation de terrain, pas un diagnostic (D-18) |
| Éclairement direct au sol | **À CORRIGER** (rattachement) | V1 le plaçait seulement en peuplement (`couvert_eclairement`) ; la fiche station le relève aussi (4 classes). Une seule observation, citée par les deux modules |
| Climat, géologie, substrat | NON COUVERT | ni la fiche station ni l'aide sol n'en parlent ; gardés (SRGS, guides, données externes) |
| Disponibilité en eau, richesse trophique = diagnostics | CONFIRMÉ | l'aide sol les traite en « commentaires » (réserve en eau, réserve en éléments minéraux, fertilité), jamais en observations |
| Relevé floristique (couche B) | CONFIRMÉ en partie | fiche station : « N° », « NOM des espèces », « ab/do » |
| Strate, surface du relevé, certitude d'identification, recouvrement %, fréquence | NON COUVERT | absents de la fiche ; gardés comme propositions (D-7) |
| Fosse / sondage, profondeur atteinte, outil | NON COUVERT | l'aide sol ne décrit pas le relevé lui-même |
| Profondeur | CONFIRMÉ | aide sol : rubrique « Profondeur » |
| Horizons, couleur | **NON COUVERT** | aucune des deux sources sol ne les nomme ; gardés (forme usuelle d'un profil, à confirmer par une fiche de description, D-6) |
| Texture | CONFIRMÉ ; vocabulaire À COMPLÉTER | aide sol : « Texture » ; table RU : classes rattachées à un triangle nommé (triangle de l'Aisne, JAMAGNE) → la classe de texture dépend d'un **triangle versionné** (D-19) |
| Structure, éléments grossiers, compacité | CONFIRMÉ | aide sol ; éléments grossiers : estimation visuelle (planches « ANNEXE 3 ») |
| Taches d'oxydoréduction | CONFIRMÉ (estimation %) | planches : « pourcentage de taches » ; l'aide sol dit « Hydromorphie » |
| Effervescence (carbonates) | À CORRIGER (libellé) | l'aide sol dit « Calcaire » ; la méthode d'observation n'est pas écrite : garder le libellé tel qu'écrit et la méthode à déclarer |
| pH seulement si mesuré | CONFIRMÉ, précisé | l'aide sol a une rubrique « pH » sans méthode : pH mesuré (méthode citée) ≠ pH estimé ≠ pH déduit ; aucun n'est déduit d'un autre |
| Humus (forme) | NON COUVERT comme rubrique | l'aide cite « Types d'Humus » sous pH, et une rubrique **« Litière »** absente de V1 → litière À COMPLÉTER |
| Enracinement | CONFIRMÉ | aide sol : « Racines » |
| Réserve utile = calcul fondé sur une méthode sourcée | CONFIRMÉ | aide sol : rubrique « Réserve Utile » ; table par texture (FallbackPDF) = une méthode possible, de portée départementale (D-6, non tranchée) |
| Diagnostic sol | CONFIRMÉ, complété | aide sol, « Conclusion » : fertilité, enracinement, exploitation, choix des essences → ajoute la **contrainte d'exploitation** (portance, tassement, période) |
| Variables d'inventaire (§ 6) | voir § 6.3 (révision 3) | `ANALYSE_FICHE_INVENTAIRE.md` |
| Versions et successions d'UG | NON COUVERT | aucune fiche de terrain n'en traite ; gardé (PSG Combes p. 9 et 15) |
| Diagnostics, décisions, programme, saisie mobile | NON COUVERT | hors du champ des fiches ; gardés |

### 0.5 Source de la révision 3 : `ANALYSE_FICHE_INVENTAIRE.md`

Statut : **DISPONIBLE ; ÉTUDIÉ EN RÉVISION 3** ; source d'analyse du classeur d'inventaire Combes.

Le document est lu intégralement. Contenu :

- **Contenu du classeur** : 9 feuilles (une par strate), 53 placettes, 753 cellules de comptage non vides, 2 702 tiges ;
  métadonnées terrain incomplètes ; paramètres de placette ; 16 remarques ; valeurs calculées ; 9 surfaces de strate
  déclarées.
- **Protocole « déduit, non documenté »**, avec un niveau de certitude par élément.
- **Rattachements** aux parcelles et aux UG.
- **Quinze anomalies** : saisie, formules, écarts avec le PSG.
- **Exploitable / calculable / non calculable.**
- **Huit informations manquantes.**

Usage en révision 3 :

- confronter les faits du document au modèle `inv` et à l'import 4B déjà testé (§ 6.3) ;
- **ne transformer aucune de ses hypothèses en convention** ;
- **ne modifier aucune donnée Combes.**

Emplacement canonique : `docs/step-4/ANALYSE_FICHE_INVENTAIRE.md`. Le fichier a été déposé sous un nom à suffixe de
copie, puis renommé à la clôture de R3 ; son contenu est inchangé (SHA-256 identique avant et après).

---

## 1. Audit de l'existant

Légende : **EXISTE** (utilisable tel quel), **PARTIEL** (existe pour un usage plus étroit), **À ÉTENDRE** (le bon
patron existe, il faut l'élargir), **ABSENT**.

### 1.1 Foncier et unités

| Concept | Existant | Statut | Constat |
| --- | --- | --- | --- |
| Propriété | `core.property` (période PSG `psg_start`/`psg_end`, surfaces déclarées) | EXISTE | |
| Parcelle cadastrale | `core.cadastral_parcel` (+ géométrie L93, surface SIG) | EXISTE | |
| Parcelle forestière | `core.forest_parcel` (+ géométrie) ; lien cadastral `forest_parcel_cadastral_link` | EXISTE | |
| Unité de gestion | `core.management_unit` (code, surface déclarée, géométrie, statut `active` / `retired`) ; lien cadastral `mu_cadastral_link` | PARTIEL | **pas de parent, pas de succession, pas de période de validité, pas de motif** : une subdivision détruirait l'histoire |
| Provenance d'un champ issu d'un document | `core.data_provenance` (page, localisateur, extrait, méthode, statut) | EXISTE | limité au foncier et aux déclarations |
| Constats de reconstruction | `core.reconstruction_finding` (ambiguïté, manque, hypothèse refusée…) | EXISTE | |
| Import SIG et provenance géométrique | `core.geo_import`, `geo_import_feature` | EXISTE | aucune géométrie réelle Combes |

### 1.2 Inventaire et calculs

| Concept | Existant | Statut | Constat |
| --- | --- | --- | --- |
| Campagne d'inventaire | `inv.inventory_campaign` (période d'observation, protocole principal) | PARTIEL | dédiée à la dendrométrie ; pas de campagne multi-modules (sol, flore, station) |
| Session terrain | `inv.field_session` | PARTIEL | idem |
| Strate | `inv.stratum` (libellé tel qu'écrit) | EXISTE | |
| Placette et révisions | `inv.plot`, `inv.plot_revision` (révisions immuables, `supersedes`, position ponctuelle facultative, pente saisie, rayon, surface saisie, **fraction de surface** `area_fraction_entered` et sa sémantique au protocole, remarque telle qu'écrite) | EXISTE | patron d'append-only à réutiliser partout |
| Comptages par classes | `inv.tally` | EXISTE | |
| Mesures arbre par arbre | `inv.tree_measurement` (diamètre, hauteur de mesure, hauteur totale, état et qualité tels qu'écrits, distance, azimut, `extra_variables`) | EXISTE | qualité / état non normalisés ; **diamètre seulement** (pas de circonférence) |
| Libellés d'essence et interprétations | `inv.species_label`, `species_label_interpretation` (candidate / confirmée) | EXISTE | |
| Rattachement placette → unité | `inv.assignment_group` / `assignment_target` (`unknown` / `candidate` / `ambiguous` / `confirmed`, décision humaine) | EXISTE | **patron d'hypothèse à réutiliser pour les diagnostics** |
| Protocoles, classes, conventions, Hdom, estimateurs, tarifs | `ref.inventory_protocol_version` (dont mode `typological`), `dbh_class*`, `hdom_definition`, `estimator_definition`, `volume_tariff_version` | EXISTE | aucune convention ni tarif ACTIVE sur Combes |
| Calculs | `inv.computation_run` / `computation_result` (COMPUTED / NOT_COMPUTABLE + motif, incertitude) | EXISTE | métriques : N/ha, G/ha, V/ha, Dm, Dg, Hdom, Hm, parts, surface |
| Valeurs historiques (Excel, PSG) | `inv.historical_value` (formule, valeur en cache, **drapeaux** : `hardcoded_adjustment`, `manual_value_in_summary`, `reference_class_mismatch`…), vue `historical_comparison` | EXISTE | (r3) 1 989 valeurs Combes |
| **(r3)** Constats d'import | `inv.import_finding` (code, gravité `info` / `warning` / `blocking`, preuve, cellule, statut `open` / `accepted` / `resolved` avec note et auteur) | EXISTE | 108 constats Combes ; patron de qualité des données (P9) |
| **(r3)** Décision de calcul sur une placette | `inv.plot_calculation_decision` (`exclude` / `include`, motif, décision humaine) ; politique de couverture `strict` / `usable_plots_only` | EXISTE | granularité : placette entière ; aucune décision Combes |
| **(r3)** Convention de classes de diamètre | `ref.dbh_class_convention` (règle de diamètre représentatif, bornes par classe, hauteur de mesure, validation humaine) | EXISTE | **0** convention Combes : G, Dg, Dm NOT_COMPUTABLE |
| **(r3)** Décisions de version de protocole | `ref.protocol_version_decision` (aspect, valeur, base `human_decision` / `inferred_from_source`, preuve) | EXISTE | 5 décisions Combes (D1, D2 de l'étape 4) |
| Description déclarée des peuplements (PSG) | `core.declared_stand_description` / `declared_stand_value` | EXISTE | déclaré ≠ observé |
| Typologie de peuplements | `ref.typology`, `typology_type` | PARTIEL | structure présente, aucun contenu sourcé |

### 1.3 Référentiels et corpus

| Concept | Existant | Statut | Constat |
| --- | --- | --- | --- |
| Essences | `ref.species` (31 taxons, nomenclature `DEV_PROVISIONAL`, rang, parent, remplacement) ; `species_name`, `species_synonym` | PARTIEL | **référentiel d'essences forestières, pas de flore** ; `species_group` conifère / feuillu non sourcé ; TAXREF non choisi |
| Groupes d'essences sourcés | `ref.species_group`, `species_group_member`, `corpus.species_group_citation` | EXISTE | |
| Territoires | `ref.territory`, `territory_relation` (COG, SER) | EXISTE | pas de « France entière », pas de zone méditerranéenne (DA-09) |
| Documents, citations | `corpus.source_document`, `citation`, `document_link` | EXISTE | patron de provenance documentaire de référence |
| Termes sourcés (stade, structure, station, traitement) | `corpus.term` (une station exige un catalogue) | PARTIEL | aucun terme chargé |
| Règles réglementaires | `corpus.rule`, `rule_version`, paramètres, citations, portée (territoire, essence, stade, station) | EXISTE | 41 règles DRAFT / candidate |
| Variables évaluables | `corpus.variable` (origine : métrique d'inventaire, attribut de propriété ou de peuplement, saisie manuelle) | PARTIEL | dictionnaire minimal 5C |
| Décision du gestionnaire sur une règle | `corpus.manager_decision` | PARTIEL | ne couvre qu'une règle, pas un choix d'itinéraire |
| Références techniques CNPF | inventaire 5D-A (JSON) ; documents chargés `cnpf_technical` | PARTIEL | aucune référence en base (5D-A3) |
| Pièces jointes, photos | `core.attachment` (`photo`…), `attachment_link` | EXISTE | croquis de la fiche station : pièce jointe |
| Audit | `audit.audit_event` | EXISTE | |

### 1.4 Absents

Sol et profils, horizons ; relevé floristique ; référentiel taxonomique de flore ; valeurs écologiques ; variables
stationnelles (dont géomorphologie multi-échelle) ; diagnostic stationnel ; diagnostics (enveloppe générique) ;
aptitude essence × station ; objectifs du propriétaire ; scénarios ; prescriptions et programme ; réalisations ;
campagne terrain multi-modules ; version et succession des unités ; état sanitaire, dégâts, régénération, bois mort
normalisés ; données climatiques ; géologie ; topographie dérivée (MNT) ; niveau « cépée » ; mesure en circonférence ;
accroissement.

---

## 2. Principe central : la nature de chaque donnée

Toute donnée porte une **nature** qui ne change jamais. Une nature n'est pas un statut : une observation ne
« devient » pas un diagnostic, on crée un diagnostic qui la cite.

| Nature | Définition | Exemple | Existant qui l'incarne |
| --- | --- | --- | --- |
| **Déclaré** | écrit dans un document antérieur, non revu sur le terrain | « sols superficiels » (PSG Combes p. 8) | `declared_stand_*`, `data_provenance`, `historical_value` |
| **Observé** | constaté par une personne, qualitatif | présence de taches d'oxydoréduction | `tree_measurement.state_as_written` (tel qu'écrit) |
| **Observé – appréciation** (révision 2) | jugement de terrain sur une échelle simple, porté par l'observateur au moment du relevé | « bilan des circulations latérales : + » (fiche station) | absent |
| **Mesuré** | quantité relevée avec un instrument ou un protocole | diamètre 37 cm à 1,30 m | `tally`, `tree_measurement` |
| **Estimé visuellement** (révision 2) | quantité estimée avec une méthode citée (planche, charte) | « éléments grossiers : 15 % (planche d'estimation) » | absent |
| **Calculé** | dérivé de mesures par une méthode versionnée, rejouable | G/ha, Dg, N/ha | `computation_result` |
| **Diagnostiqué** | conclusion argumentée tirée d'observations, de calculs et de références | « peuplement surcapitalisé » | absent |
| **Référence technique** | valeur ou recommandation d'un guide | entrée 5D-A | inventaire 5D-A |
| **Règle réglementaire** | norme sourcée (SRGS…) | règle T1–T2c | `corpus.rule` |
| **Hypothèse** | interprétation non confirmée, explicitement marquée | rattachement `candidate` | `assignment_group` |
| **Objectif du propriétaire** | volonté exprimée par le propriétaire | « produire du bois d'œuvre » | absent |
| **Choix du gestionnaire** | décision technique assumée et motivée | « itinéraire I2 retenu » | `manager_decision` (règle seulement) |
| **Programmation** | opération prévue, datée | « éclaircie en 2029 » | absent |
| **Réalisation** | opération réellement effectuée | « éclaircie le 14/11/2030 » | absent |

Les deux sous-natures ajoutées en révision 2 restent des **observations** : elles ne remplacent jamais un diagnostic et
portent obligatoirement leur méthode (planche citée) ou leur échelle (telle qu'écrite sur la fiche).

Règles :

- Un calcul ne remplace jamais ses mesures ; un diagnostic ne remplace jamais ses preuves ; une décision ne remplace
  jamais la recommandation qu'elle suit ou écarte.
- « Inconnu », « non mesuré », « non calculable », « non évaluable », « non déterminable » sont des résultats valides,
  avec un motif ; ils ne sont jamais remplacés par une valeur par défaut.
- « Déclaré » est une nature à part entière : une valeur du PSG 2016 n'est ni une observation 2026 ni un calcul.
- **Une rubrique d'aide à l'interprétation n'est pas une observation** : les listes de l'aide sol (« Texture →
  portance, porosité, réserve en eau… ») décrivent ce qu'un diagnostic peut conclure, pas des champs à saisir.

---

## 3. Patrons transverses (réutiliser, ne pas réinventer)

| Patron | Origine dans le dépôt | Usage futur |
| --- | --- | --- |
| **P1. Brut immuable + révisions** | `inv.plot_revision` (`supersedes`, motif) ; résultats append-only | toute observation, mesure, relevé de sol, de flore, de station : une correction crée une révision, jamais un écrasement |
| **P2. Hypothèse à statut** | `inv.assignment_group` : `unknown` / `candidate` / `ambiguous` / `confirmed` (décision humaine datée) | diagnostics, rattachements de taxon, station proposée, aptitude, phase d'itinéraire |
| **P3. Calcul rejouable** | `computation_run` (empreinte d'entrée, instantané de provenance) / `computation_result` (motif NOT_COMPUTABLE) | tout indicateur dérivé : RU estimée, indicateurs floristiques, indices, accroissement |
| **P4. Provenance documentaire** | `corpus.source_document` / `citation` (page, extrait ≤ 300 hors réglementaire, version, territoire) ; `data_provenance` | référentiels de flore, catalogues de stations, tarifs, valeurs écologiques, tables de RU, planches d'estimation |
| **P5. Référentiel versionné à double portée** | colonnes communes `ref` (plateforme / organisation, version, statut) | taxons, groupes écologiques, catalogues, protocoles de relevé, triangles de texture, vocabulaires de fiche |
| **P6. Résultat d'évaluation à motif** | NOT_COMPUTABLE (4C), NOT_EVALUABLE (5C) | évaluabilité des références 5D-A et de l'aptitude |
| **P7. Audit et identité** | `audit.audit_event`, `app.current_user_id()`, RLS par organisation | qui, quand, depuis quel appareil |
| **P9. Constat de qualité et décision de calcul** (révision 3) | `inv.import_finding` (anomalie, gravité, statut, preuve, résolution attribuée) ; `inv.plot_calculation_decision` (exclusion / inclusion motivée) ; drapeaux de `historical_value` ; motifs NOT_COMPUTABLE | toute donnée suspecte, incomplète ou contradictoire est **conservée intacte** et signalée ; son exclusion d'un calcul est une décision humaine motivée ; à généraliser aux modules sol, flore, station, observations et saisie terrain sans dupliquer l'objet d'inventaire |
| **P8. Fiche de relevé versionnée** (révision 2) | généralise `ref.inventory_protocol_version` | chaque fiche (station, sol, flore) a une version de protocole qui déclare ses champs, ses vocabulaires (tels qu'écrits) et ses cases libres ; une observation cite la version de fiche utilisée |

**Enveloppe de provenance** (exigée pour toute donnée importante, portée par la ligne ou par sa révision) :
auteur ; date d'observation ; date d'enregistrement ; lieu (unité, placette, point, géométrie, coordonnées telles
qu'écrites et carte citée) ; méthode ou protocole (et version de fiche) ; appareil éventuel ; nature (§ 2) ; source
(document, page, extrait, version, territoire) ; niveau de confiance ; pièce jointe (photo, croquis). La fiche station
confirme le noyau « auteur, date, n° de relevé, forêt, parcelle, x, y, carte ». 5D-F devra unifier sans dupliquer.

---

## 4. Chaîne métier et objets

```
propriété ─ parcelles cadastrales ─ parcelles forestières ─ unités de gestion (versions, successions)
                                                                  │
                         campagne terrain ── visite (lieu, date, auteur, n° de relevé, fiche et version)
                                                                  │
       ┌──────────────┬───────────────┬───────────────┬───────────┴──────┬──────────────┐
   peuplement       sanitaire        sol             flore            station        photos / croquis
 (mesures, obs.)   (observations)  (profil,         (relevé : n°,     (géomorphologie,
                                    rubriques)       nom tel qu'écrit,  position topo.,
                                                     ab/do)             éclairement*)
       │                │              │                │                 │
   calculs 4C           │         calculs sol      calculs flore          │
       │                │        (RU : méthode     (avec référentiel écologique sourcé)
       │                │         sourcée)              │                 │
   diag. peuplement  diag. sanitaire  diag. sol    diag. floristique      │
       └───────────┬────┴──────────────┴────────────────┴────────► diagnostic stationnel
                   │                                                      │
     contraintes réglementaires (5C) ── références techniques (5D-A) ── aptitude essence × station (5D-E)
                   │
     évaluabilité des itinéraires (essence × contexte × peuplement × objectifs × contraintes)
                   │
     objectifs du propriétaire ─► scénarios ─► comparaison ─► choix du gestionnaire ─► prescription PSG
                   │                                                      │
                 programme (prévu, programmé, reporté, annulé) ─► réalisation ─► nouveaux relevés ─► révision

* l'éclairement direct au sol est une seule observation, citée par les modules station et peuplement.
```

Chaque flèche est une **relation citée** (l'objet aval garde l'identifiant et la version de l'objet amont), jamais
une recopie de valeur. La fiche station porte, sur la même feuille, une partie floristique : sur le terrain c'est une
seule visite, dans le modèle ce sont **deux relevés distincts** (station, flore) rattachés à la même visite.

---

## 5. Unité de gestion et temporalité

### 5.1 Définition

Une **unité de gestion (UG)** est une surface d'un seul tenant ou non, à l'intérieur d'une parcelle forestière, que le
gestionnaire décide de traiter de façon homogène pendant une période donnée, parce qu'elle est jugée homogène pour les
critères qui commandent la gestion (peuplement, station, objectifs). L'homogénéité est un **jugement daté du
gestionnaire**, appuyé sur des diagnostics ; ce n'est pas une propriété du terrain.

Le PSG Combes l'illustre : deux unités y sont décrites comme se divisant « en deux zones significatives » (haut de
pente aux conditions stationnelles limitantes, bas de pente plus favorable : `data/combes/pages/p09.txt` l. 19,
`p15.txt` l. 17). C'est exactement un motif de subdivision. La fiche station en donne les variables observables
(situation sur le versant, rupture de pente) ; elle ne dit rien des UG (NON COUVERT).

### 5.2 Subdivision et succession (ABSENT, À ÉTENDRE sur `core.management_unit`)

Proposition de principe (pas de schéma) :

- **Version d'unité** : une UG a des versions datées (début de validité, fin éventuelle), chacune avec sa géométrie, sa
  surface déclarée et SIG, son code.
- **Succession** : une relation `parent → enfants` (subdivision), `parents → enfant` (fusion) ou `ancienne →
  nouvelle` (rectification de limite), avec date, motif(s) codé(s), texte libre, auteur, et diagnostics cités comme
  justification.
- **Motifs** (liste à valider, D-8) : station, sol, peuplement, essence, densité, structure, pente, exposition, qualité,
  état sanitaire, objectif de gestion, rectification cartographique, foncier.
- **Rien n'est détruit** : la version parente est close, pas supprimée ; ses observations, calculs et diagnostics
  restent rattachés à elle.
- **Rattachement des données à l'UG** : une observation est rattachée au **lieu** (point, placette, géométrie) et à
  la **version d'UG en vigueur à la date d'observation** ; après subdivision, on peut recalculer (P3) sur la nouvelle
  géométrie sans modifier les observations.
- **(r3) Rattachement des placettes d'inventaire** : les groupes de rattachement existants (`inv.assignment_group`,
  statuts `unknown` / `candidate` / `ambiguous` / `confirmed`) visent aujourd'hui une UG, pas une version d'UG. Avec
  les versions, ils viseront la version en vigueur à la date d'observation ; une subdivision crée un nouveau groupe
  qui cite l'ancien, sans réécrire celui-ci (§ 6.3.5).

### 5.3 « Quel était l'état de cette unité au moment du PSG 2026 ? »

Exigence : chaque objet daté permet une lecture « à la date T ». Il faut deux temps distincts :

- **temps de validité** (le monde) : date d'observation, période de validité d'une version d'UG, période du PSG ;
- **temps d'enregistrement** (la base) : quand la ligne a été écrite, révisée, supersédée.

Le PSG doit être un objet **figé** à sa date : version de document générée + liste des versions d'UG, des calculs,
des diagnostics, des décisions et des prescriptions qu'il cite (empreintes). Le reconstruire en 2031 consiste à relire
ces versions citées, pas à recalculer avec les données de 2031.

### 5.4 Niveaux spatiaux (révision 2)

La fiche station introduit des **échelles d'observation** : la géomorphologie est cochée « à l'échelle d'observation
(dam, hm, km) ». Une même forme peut être vraie à une échelle et fausse à une autre (un replat sur un versant).
L'architecture distingue donc :

| Niveau | Exemple de donnée | Source |
| --- | --- | --- |
| point de relevé | % pente au point, situation sur le versant, profil en long, position le long des courbes de niveau, éclairement direct au sol | fiche station « POSITION TOPOGRAPHIQUE A L'ENDROIT DU RELEVE » |
| voisinage (dam, hm, km) | forme géomorphologique cochée avec son échelle | fiche station « GEOMORPHOLOGIE » |
| profil / sondage | rubriques sol | aide sol |
| placette | comptages, rayon, fraction de surface | modèle `inv` |
| version d'UG | stade, structure, diagnostic stationnel retenu | V1 |

L'échelle fait partie de la **valeur observée** ; elle n'est pas déduite de la surface de l'UG.

---

## 6. Peuplement

### 6.1 Niveaux

| Niveau | Contenu | Existant |
| --- | --- | --- |
| **Mesure individuelle** (arbre) | diamètre **ou circonférence** (grandeur déclarée par le protocole), hauteur, essence (libellé), état, qualité, défauts, position, hauteur élaguée, désignation | `tree_measurement` (diamètre seulement) |
| **Cépée / souche** (révision 2, taillis) | nombre de brins, origine des tiges (franc-pied, rejet, drageon), souche vivante ou rejetante | ABSENT (§ 11.4) |
| **Mesure de placette** (comptage) | effectifs par classe de diamètre et essence ; fraction de surface | `tally`, `plot_revision` |
| **Observation de placette** | régénération, sous-étage, dégâts, bois mort, trouée, couvert, éclairement | ABSENT |
| **Observation d'unité** (parcours, description) | structure, composition, stade, origine, régime, traitement, hétérogénéité, stabilité | ABSENT (sauf déclaré PSG) |
| **Calcul** (placette, strate, unité) | N/ha, G/ha, Dg, Dm, Hdom, Hm, V/ha (avec unité : m³ ou stère, sans conversion non sourcée), parts, capital, accroissement | `computation_result` (sauf capital, accroissement, stère) |
| **Diagnostic** | surdensité, surcapitalisation, déficit de régénération, qualité, stabilité, phase d'itinéraire, contexte d'itinéraire | ABSENT |

Exemple de chaîne : diamètre d'un arbre (mesure) → surface terrière de l'arbre (calcul) → G/ha de placette puis
d'unité (calcul agrégé, estimateur versionné) → « peuplement surcapitalisé au regard de la référence X » (diagnostic
qui cite le G/ha, la référence et la phase supposée).

### 6.2 Répartition des variables demandées

Le détail (niveau, nature, objet futur, lot) est dans `5D_MATRICE_DONNEES_METIER.md` § 2. Points structurants :

- **Méthode d'inventaire** : déjà portée par la version de protocole (mode de mesure, échantillonnage, hauteurs,
  correction de pente, sémantique de la fraction de surface) ; ne pas la dupliquer. À compléter : **grandeur mesurée**
  (diamètre ou circonférence) ; la conversion est un calcul (P3), jamais une réécriture de la mesure.
- **Essence** : libellé tel qu'écrit + interprétation (existant) ; l'essence canonique dépend du référentiel
  taxonomique (D-1, D-3). Un **cultivar ou clone** du peuplement en place est une donnée de peuplement (déclarée ou
  observée), pas seulement une donnée de programme (§ 11.4).
- **Stade, structure, régime, traitement, origine** : ce sont des **termes sourcés** (vocabulaire du SRGS fig. 14
  p. 43, typologies citées) ; observés au niveau unité (ou strate), jamais déduits d'un libellé d'Excel. Les
  **catégories de grosseur** (perches, PB, BM, GB) sont définies par chaque guide et ces définitions ne sont pas
  identiques d'un guide à l'autre (§ 11.4) : un schéma de classes par source, jamais une grille générale.
- **Âge** : connu (document, plantation) ≠ estimé (carotte, comptage de verticilles) ≠ déclaré ; trois natures.
- **Qualité, vigueur, forme, arbres d'avenir** : mesure ou observation arbre (désignation) → part / densité
  d'arbres d'avenir (calcul) → diagnostic de qualité ; les classes A/B/C ne sont pas définies dans les guides (DA-13).
- **Régénération** : observation de placette (présence, densité de semis par classe de hauteur, essences, état,
  abroutissement) ; la référence CNPF « un semis au mètre carré » (`CB.I12.B.RN.INS.2`) exige une densité de semis.
- **Sanitaire, dégâts de gibier, dégâts climatiques, mortalité** : observations datées (arbre, placette, unité),
  avec photo ; le diagnostic sanitaire est un objet distinct ; les **agents** cités par les guides exigent un
  vocabulaire sourcé (pas une liste tirée d'un guide d'essence).
- **Accroissement** : calcul inter-inventaires (P3) ou mesure de cernes ; jamais déduit d'une seule campagne.

### 6.3 Correspondance INVENTAIRE (révision 3 : confrontée à `ANALYSE_FICHE_INVENTAIRE.md`)

Source : `ANALYSE_FICHE_INVENTAIRE.md` (§ 0.5), analyse du classeur `Fiche dinventaire.xlsx` du Domaine des Combes.
L'empreinte SHA-256 du classeur citée par le document (`5a877820…60dd`) est celle du fichier
`data/combes/inventaire/Fiche_dinventaire.xlsx` déjà utilisé par l'étape 4.

Le document distingue lui-même deux choses : d'une part les **faits constatés** (cellules saisies, formules, valeurs
en cache), d'autre part un **protocole « déduit, non documenté »** (son § 2, avec une colonne « Certitude »). La
révision 3 garde cette distinction :

- aucune convention déduite par le document ne devient une convention de l'application ;
- le classeur est une **source historique**, pas une méthode officielle ;
- le document lui-même n'est ni un protocole ni un référentiel.

La confrontation porte aussi sur ce que l'étape 4 a **déjà chargé et testé**. Référence de non-régression :
`tooling/e2e/combes-golden.json` ; import 4B, calcul 4C, Docker 309/309 puis 502/502.

| Élément de l'import 4B | Quantité |
| --- | --- |
| Placettes | 53 |
| Comptages | 753 |
| Tiges | 2 702 |
| Valeurs historiques | 1 989 |
| Constats d'import | 108 |
| Groupes de rattachement | 169, dont **0 confirmé** |
| Libellés d'essence | 18 |
| Interprétations de libellés | 17 candidates, dont **0 confirmée** |
| Versions de protocole | 2 (42 et 11 placettes) |
| Décisions de version de protocole | 5 |
| Conventions de classes | **0** |
| Décisions d'exclusion de placette | **0** |

Les comptes du document concordent avec l'import (53 placettes, 753 cellules, 2 702 tiges). **Aucune donnée
Combes n'est modifiée par cette révision.**

#### 6.3.1 Six natures à ne jamais confondre

| Nature | Exemple Combes tiré du document | Où elle vit déjà | Règle |
| --- | --- | --- | --- |
| **Mesure brute** | comptage de tiges saisi en cellule (753 cellules) | `inv.tally`, avec la cellule source | seule mesure du classeur |
| **Valeur calculée dans le classeur** | surface de placette par formule ; colonnes « Totale » ; 14 récapitulatifs ; 2 extrapolations ; taux de sondage | `inv.historical_value` (formule, valeur en cache, drapeaux) | calcul historique : sert au contrôle et à la comparaison, jamais de mesure |
| **Valeur déclarée** | surfaces de strate saisies (9) ; rayon, surface et fraction saisis ; n° de fiche, commune, cadastre écrit ; densités du PSG | `plot_revision.*_entered` et `*_as_written` ; `historical_value` (surfaces de strate) ; `core.declared_stand_value` (PSG) | conservée telle qu'écrite, jamais corrigée en place |
| **Hypothèse de protocole** | « 1,30 m probable » ; placette de 0,1 ha « supposée » là où le rayon n'est pas écrit ; colonne sans libellé lue comme une pente en % | version de protocole `documentation_status = inferred` ; aspects `unknown` ; interprétations `candidate` | reste une hypothèse tant qu'il n'y a ni protocole écrit ni décision humaine ; jamais une valeur par défaut |
| **Diagnostic** | aucun dans le document (« densité non reproduite » est un constat de contrôle, pas un diagnostic forestier) | lot 5D-D3 | — |
| **Correction humaine** | **aucune correction de donnée** aujourd'hui. Les 5 décisions de version de protocole de l'étape 4 (D1, D2, 2026-10-03) fixent des sémantiques de calcul, pas des valeurs | `human_decision` sur `assignment_group` et `species_label_interpretation` ; `plot_calculation_decision` ; révision de placette (`supersedes`) ; clôture d'un constat ; `protocol_version_decision` | datée, attribuée, motivée ; ne remplace jamais la donnée brute (elle crée une révision ou une décision) |

#### 6.3.2 Variable par variable

**Statut** : EXISTE (l'existant suffit), PARTIEL, ABSENT, À ÉTENDRE.
**Nature** : MESURÉ, OBSERVÉ, DÉCLARÉ, CALCULÉ, HYPOTHÈSE. Les chiffres entre parenthèses sont les nombres de
constats d'import (référence de non-régression).

| Variable | Fait constaté (document) | Existant | Statut | Nature | Décision révision 3 |
| --- | --- | --- | --- | --- | --- |
| Campagne | placettes de 2024 seulement, du 30 mars au 22 septembre, 9 jours de terrain ; une seule campagne dans le classeur | `inv.inventory_campaign` (période observée, protocole principal, pièce source) ; `inv.field_session` | EXISTE | DÉCLARÉ (regroupement) ; dates OBSERVÉ | rien à ajouter dans `inv`. La campagne multi-modules relève du cadre de visite (5D-D1) |
| Date | absente pour 4 placettes : 2 Taillis, n° 20, n° 78 | `plot_revision.observed_on` + `date_as_written` ; `PLOT_NO_DATE` (4) | EXISTE | OBSERVÉ (telle qu'écrite) | date absente = **inconnue** ; jamais déduite de la feuille, d'une placette voisine ni d'une session |
| N° de fiche | série 1–78 avec 27 numéros absents ; 2 placettes sans numéro | `field_sheet_number_as_written` ; `PLOT_NO_SHEET_NUMBER` (2), `SHEET_NUMBERS_MISSING` (1) | EXISTE | DÉCLARÉ | numéro absent ≠ fiche inexistante : c'est un manque documentaire (`5D_GAPS_SOURCES.md` § 6) |
| Commune | écrite par placette | `commune_as_written` | EXISTE | DÉCLARÉ | — |
| Section / parcelle cadastrale | « 0H 4 », « 51 », « 18, 17 et 40 », ou rien | `cadastral_ref_as_written` ; `CADASTRAL_SECTION_MISSING` (19), `CADASTRAL_SEVERAL_PARCELS` (1), `PLOT_NO_CADASTRAL_REF` (4) | EXISTE | DÉCLARÉ (texte) ; le rattachement est une HYPOTHÈSE | voir § 6.3.5 |
| Remarque | 16 remarques non vides : régénération, sanitaire, couvert, gibier, 2 G relascopiques, tiges sèches, gestion | `remark_as_written` ; `REMARK_CONTAINS_MEASUREMENT` (2), `DEAD_STEMS_IN_REMARK` (1) | EXISTE | OBSERVÉ (texte libre) | voir § 6.3.6 |
| Strate | 9 feuilles, une par type de peuplement (nom de feuille) | `inv.stratum.label_as_written` | EXISTE | DÉCLARÉ (nom de feuille) | la correspondance feuille → type du PSG est une **HYPOTHÈSE** (`assignment_group` de niveau `declared_stand` ; `STRATUM_TYPE_NAME_DIFFERS`, `STRATUM_TYPE_CONTRADICTORY`). Une strate n'est ni une UG ni une version d'UG |
| Surface de strate saisie | 9 valeurs utilisées pour extrapoler, dont 8 différentes du PSG ; « 50940 m3 » est la surface cadastrale de H 4, en m² | `historical_value` (cellule saisie, drapeau `typed_value`) ; `STRATUM_AREA_DIFFERS_FROM_PSG` (8), `SURFACE_UNIT_AS_WRITTEN_M3` (1) | PARTIEL | DÉCLARÉ | **À ÉTENDRE en 5D-D3** : une **surface de référence de strate** portant sa nature et sa source (classeur, PSG, SIG), sans fusion des trois. Aujourd'hui, c'est seulement une valeur historique |
| Placette | 53 placettes | `inv.plot`, `inv.plot_revision` (révisions immuables) | EXISTE | — | — |
| Rayon | 17,84 m quand il est écrit (4 feuilles, 11 placettes) | `radius_m_entered` ; version de protocole 2 | EXISTE | DÉCLARÉ (paramètre saisi) | **correction de R2** : le rayon et la surface saisis sont des paramètres déclarés, pas des mesures |
| Surface saisie | 0,1 ha le plus souvent ; 0,12 / 0,11 / 0,105 ha sans explication (11 placettes) ; 0,05 (n° 20, sans remarque) et 0,025 ha | `area_entered_ha` ; `PLOT_AREA_NOT_STANDARD` (11 avertissements + 3 informations) | EXISTE | DÉCLARÉ | aujourd'hui utilisée telle quelle, avec un constat ; usage ou exclusion : **D-27** |
| Fraction (« Perte de surface ») | 0,8 / 0,85 / 0,9, multipliés dans la formule : utilisés comme surface **conservée** | `area_fraction_entered` + `area_fraction_semantics = retained_fraction` sur la version de protocole (décision D2 de l'étape 4) ; `PLOT_PARTIAL` (6) | EXISTE | DÉCLARÉ (valeur saisie) ; sémantique = **décision humaine de calcul**, non confirmée par un protocole écrit | **D-26** |
| Pente | cellule sans libellé, sur 4 feuilles ; formule historique du classeur | `slope_pct_entered` ; protocole `slope_correction = unknown` (D2) ; `PLOT_SLOPE_CONVENTION_UNKNOWN` (8) | EXISTE | MESURÉ supposé ; lire la cellule comme une **pente en %** est une HYPOTHÈSE, tirée de la formule | voir § 6.3.4 ; **D-10d** |
| Surface de placette du classeur | formule `π × (R × (1 + pente/100))² × fraction` | `historical_value` `plot_area_ha` (drapeaux `excel_formula`, `slope_convention_unconfirmed`) | EXISTE | CALCULÉ (historique) | jamais reprise comme surface du moteur (§ 6.3.4) |
| Essence telle qu'écrite | 18 libellés : fautes de frappe, suffixes, un groupe, un état | `inv.species_label` ; `inv.plot_column` (456 colonnes imprimées) | EXISTE | OBSERVÉ (libellé source) | voir § 6.3.7 |
| Classes de diamètre | deux séries, 10 → 90 et 5 → 85 ; convention centre / borne inconnue ; seuil changé en cours de campagne | `ref.dbh_class_scheme` `COMBES_GRID_10` et `COMBES_GRID_5` ; `ref.dbh_class` (34 libellés tels qu'écrits) ; `ref.dbh_class_convention` (0 ligne) | EXISTE (structure) ; convention ABSENTE, volontairement | DÉCLARÉ (étiquette de ligne) ; le sens de l'étiquette est une HYPOTHÈSE **interdite** | voir § 6.3.3 |
| Comptages | 753 cellules, 2 702 tiges | `inv.tally` (cellule source) | EXISTE | **MESURÉ** | seule mesure brute |
| G relascopique noté en remarque | 2 valeurs, dans des remarques | la remarque + `REMARK_CONTAINS_MEASUREMENT` (2) | PARTIEL (texte seulement) | OBSERVÉ (texte) ; une reprise structurée serait MESURÉ (méthode relascopique ; facteur et méthode non écrits) | **À ÉTENDRE en 5D-D2** : une lecture relascopique de placette ou de point, avec la méthode et le facteur déclarés au protocole. G relascopique MESURÉ ≠ G/ha CALCULÉ à partir des classes. Reprise humaine seulement (§ 6.3.6) |
| Régénération | dans les remarques | remarque seule | ABSENT (structuré) | OBSERVÉ (texte) | observation de régénération (5D-D2) ; aucune extraction |
| Sanitaire | dans les remarques ; colonne « Douglas sec » | remarque ; interprétation `stem_state = dead_standing` **candidate** | PARTIEL | OBSERVÉ (texte) ; l'état de tige est une HYPOTHÈSE | observation sanitaire (5D-D2) ; l'état tiré d'un libellé reste une interprétation |
| Couvert | dans les remarques | remarque seule | ABSENT | OBSERVÉ (texte) | observation de placette (5D-D2) ; l'éclairement est partagé avec la station (§ 9) |
| Gibier | dans les remarques | remarque seule | ABSENT | OBSERVÉ (texte) | observation de dégâts (5D-D2) |
| Valeurs calculées du classeur | 14 récapitulatifs, 2 extrapolations, taux de sondage | `historical_value` (1 989 ; formule, drapeaux) ; vue `inv.historical_comparison` | EXISTE | CALCULÉ (historique) | voir § 6.3.10 |
| Densités du PSG | 8 comparées par le document | `core.declared_stand_value` ; `DECLARED_DENSITY_UNIT_DOUBTFUL`, `DECLARED_VALUE_NOT_PER_HA` | EXISTE | DÉCLARÉ | voir § 6.3.10 |
| Position et plan des placettes | non fournis | `position_status = unknown` (53 / 53) | champ EXISTE ; donnée ABSENTE | — | jamais inventée (`5D_GAPS_SOURCES.md` § 5) |
| Hauteurs, qualité, tarif | aucun | `tree_measurement` (0 ligne) ; aucun tarif ACTIVE | structure EXISTE ; données ABSENTES | — | NOT_COMPUTABLE (§ 6.3.9) |

#### 6.3.3 Classes de diamètre

Le document montre deux séries réellement utilisées : 10, 15… 90 et 5, 10… 85. Il ne dit pas si l'étiquette est un
centre de classe ou une borne. La première classe passe de 10 à 5 en cours de campagne (mars–mai, puis août–septembre
pour l'Aulnaie, le Robinier, n° 10 et n° 11). L'architecture **confirme**, sans rien choisir :

- **Une classe appartient à un schéma versionné, et un schéma à une version de protocole.** C'est déjà le cas :
  `ref.dbh_class` appartient à `ref.dbh_class_scheme`, et la version de protocole cite son schéma. Les deux schémas
  Combes ont des classes distinctes (34 = 2 × 17), si bien que le moteur ne peut pas additionner ligne à ligne deux
  séries différentes, contrairement au récapitulatif du classeur (constat `HISTORICAL_CLASS_MISMATCH`).
- **La signification n'est jamais devinée.** Elle n'existe que dans une convention (`ref.dbh_class_convention` : règle
  de diamètre représentatif, bornes par classe, hauteur de mesure), validée par un humain. Il n'y en a aucune pour les
  Combes.
- **Plusieurs séries coexistent dans une même campagne.** Chaque placette cite sa version de protocole
  (`protocol_basis`) : 42 placettes en version 1, 11 en version 2. Une même strate peut mélanger les deux (constat
  `STRATUM_MIXED_CLASS_GRIDS`).
- **G, Dg, Dm et la part en G restent NOT_COMPUTABLE** avec le motif `DBH_CLASS_CONVENTION_NOT_VALIDATED` tant que la
  convention manque (pour chaque métrique concernée : 53 résultats par placette et 18 par strate).
- **Seuil minimal d'inventaire.** Le protocole n'a pas d'attribut explicite : le seuil se lit dans la première borne
  de la convention, une fois celle-ci validée. Le changement de seuil en cours de campagne est déjà représenté (deux
  versions de protocole). Faut-il un attribut de seuil distinct de la convention ? C'est la décision **D-10c** ; aucun
  seuil n'est fixé ici.

#### 6.3.4 Surface, pente et fraction de placette

Trois couches restent séparées pour chaque placette :

1. **Valeur brute saisie** : rayon, surface, fraction, pente, telles qu'écrites (`plot_revision.*_entered`).
2. **Formule historique du classeur** : `π × (R × (1 + pente/100))² × fraction`, conservée comme valeur historique
   (`historical_value` `plot_area_ha`, drapeau `slope_convention_unconfirmed`). Le document le dit : ce n'est **pas** une
   correction de pente usuelle (à 15 %, la surface augmente d'environ 32 %). **Elle n'est pas reprise comme méthode.**
   Le vocabulaire de protocole sait la nommer (`slope_correction = excel_radius_plus_slope_pct`) pour l'identifier,
   mais le moteur ne l'applique pas : `SLOPE_CORRECTION_NOT_IMPLEMENTED`. Les Combes sont d'ailleurs en
   `slope_correction = unknown`.
3. **Convention de calcul future, à décider** : la décision 4C « correction de pente » reste **ouverte** (D-10d).
   D'ici là, 8 placettes ont une surface `PLOT_AREA_UNDETERMINED`.

Points du document à garder visibles :

- **Surfaces 0,12 / 0,11 / 0,105 ha** (11 placettes), sans rayon, pente ni explication. Elles sont aujourd'hui
  utilisées telles quelles par le moteur, avec un constat d'avertissement. Les garder, les exclure ou demander leur
  origine relève de **D-27**.
- **« Perte de surface »** est utilisé comme fraction conservée. La sémantique de calcul a été fixée par la décision
  D2 de l'étape 4 (`retained_fraction`), mais aucun protocole écrit ne la confirme : rouvrir ou non relève de **D-26**.
- **La cellule de pente n'a pas de libellé.** La lire comme un pourcentage est une hypothèse de lecture (D-10d).

#### 6.3.5 Rattachement placette → parcelle / UG

Le document confirme le patron existant `unknown` / `candidate` / `ambiguous` / `confirmed`
(`inv.assignment_group` / `assignment_target`) :

- **Aucune fiche ne nomme de parcelle forestière ni d'UG.** Le cadastre écrit est souvent le seul indice spatial.
- **Candidat unique déduit : 34 placettes.** **Ambigu : 15 placettes** (H 4, parcelles forestières 1 ou 2). **Sans
  parcelle écrite : 4 placettes.** Indice non probant : n° 74 sur H 40. Aucun rattachement n'est certain, car tous
  supposent la correspondance feuille → type du PSG.

Le modèle couvre déjà les besoins suivants :

| Besoin | Couverture |
| --- | --- |
| Rattachement explicite | `basis = written_on_sheet` |
| Hypothèse de rattachement | `candidate`, `basis = deduced`, `rule_code` |
| Ambiguïté | `ambiguous` et plusieurs cibles |
| Absence de rattachement | `unknown` |
| Justification | `evidence` |
| Décision humaine ultérieure | `confirmed`, uniquement `human_decision` daté, attribué et motivé, jamais pendant un import |
| Historique | `superseded_at` |

**Ce qui manque pour 5D-D1** : la cible « unité de gestion » désigne aujourd'hui `core.management_unit`, pas une
**version** d'UG. Quand D1 introduira les versions, un rattachement devra viser la **version en vigueur à la date
d'observation**. Une subdivision ultérieure ne doit pas réécrire le rattachement : elle crée un nouveau groupe, qui
cite l'ancien. **Aucun rattachement Combes ne change de statut.**

#### 6.3.6 Remarques libres

**Une remarque libre reste une remarque libre.** L'application ne convertit jamais automatiquement une remarque
historique en observation structurée, même quand elle contient une mesure (G relascopique) ou un comptage (« 2 sec de
40 et 45 »). L'import se contente de signaler ce qu'il voit (`REMARK_CONTAINS_MEASUREMENT`, `DEAD_STEMS_IN_REMARK`),
sans rien déplacer.

Une **reprise structurée** est une **nouvelle observation**. Elle exige :

- un humain identifié ;
- une date de reprise (distincte de la date d'observation d'origine) ;
- une provenance (nature « reprise d'une remarque historique ») ;
- un **lien vers la remarque source**, c'est-à-dire la révision de placette et sa cellule.

La remarque n'est jamais modifiée. Ce lien de reprise est un besoin de 5D-D2, à porter par l'enveloppe de provenance
(§ 3).

#### 6.3.7 Libellés d'essence et état des tiges

`libellé source ≠ taxon canonique ≠ état de la tige`. Le modèle existant le permet déjà :

- `inv.species_label` garde le libellé tel qu'écrit ;
- `species_label_interpretation` porte des interprétations distinctes, par **aspect** (`species`, `stem_state`), avec
  un statut (`candidate`, `confirmed`, `rejected`) et une base (`written_on_sheet`, `deduced`, `human_decision`).

| Libellé (document) | État actuel | Ce qui reste ouvert |
| --- | --- | --- |
| « Doulgas » | candidat `species` (faute de frappe probable) | confirmation humaine |
| « Meurisier » / « Merisier », « Chataîgner » / « Chataigner » | candidats `species` | confirmation humaine |
| « Merisier BE », « Merisier BO » | candidat `species` ; **suffixe de sens inconnu** | sens de BE / BO (D-29). Si le sens établi n'est ni une essence ni un état, l'aspect manque : **À ÉTENDRE conditionnel**, rien n'est créé avant la décision |
| « BOULOT » | non résolu (`SPECIES_LABEL_UNRESOLVED`, avertissement) ; additionné à « Feuillus divers » dans le récapitulatif du classeur | D-29 ; aucune interprétation |
| « Feuillus divers » | groupe, pas une essence ; colonne en double sur deux feuilles (`DUPLICATE_SPECIES_COLUMN`) | — |
| « Douglas sec » | deux interprétations candidates : `species` (Douglas) + `stem_state = dead_standing` | **ne crée aucune essence** ; n° 22 (« 2 sec de 40 et 45 », rien en « Douglas sec », peut-être dans « Doulgas ») reste un constat (`DEAD_STEMS_IN_REMARK`) ; D-29 |
| « Aulne » | aucune essence correspondante dans le référentiel provisoire | dépend du référentiel d'essences (D-1, D-3) |

**Aucun libellé inconnu n'est résolu dans cette passe.**

#### 6.3.8 Anomalies du classeur : provenance et qualité des données

Faut-il un concept générique « anomalie / avertissement / qualité / donnée exclue / donnée suspecte / justification » ?
**Non pour l'inventaire : il existe déjà**, il faut le réutiliser.

| Besoin | Existant réutilisé |
| --- | --- |
| Anomalie de donnée | `inv.import_finding` : code, message, preuve, cellule source, placette ou strate. 108 constats Combes |
| Avertissement | `severity = info / warning / blocking` |
| Qualité / fiabilité | gravité + statut (`open`, `accepted`, `resolved`, avec note, auteur et date). Aucun score de fiabilité n'est inventé |
| Donnée exclue d'un calcul | `inv.plot_calculation_decision` (`exclude` / `include`, motif, décision humaine) ; politique de couverture `strict` / `usable_plots_only` |
| Donnée conservée mais suspecte | constat ouvert ou accepté ; la donnée reste intacte et utilisée selon la politique |
| Justification d'exclusion | `reason` + `decided_by` / `decided_at` |
| Valeur historique douteuse | drapeaux de `historical_value` (`hardcoded_adjustment`, `manual_value_in_summary`, `reference_class_mismatch`…) |
| Impossibilité de calcul | `computation_result` NOT_COMPUTABLE + `reason_code` |
| Constat foncier | `core.reconstruction_finding` (autre domaine, ne pas fusionner) |

Correspondance des anomalies du document :

| Anomalie (document § 4) | Représentation existante |
| --- | --- |
| Placettes Taillis sans date, n° ni section, feuille « A changer » | `PLOT_SUSPECT_TEMPLATE` (2), `PLOT_NO_DATE`, `PLOT_NO_SHEET_NUMBER` ; exclusion possible par décision (D-28) |
| Fiches n° 20 et 78 sans date ; n° 44 et 78 sans parcelle | `PLOT_NO_DATE`, `PLOT_NO_CADASTRAL_REF` |
| Surfaces 0,12 / 0,11 / 0,105 ; n° 20 à 0,05 | `PLOT_AREA_NOT_STANDARD` (14) |
| N° 65 « résultats à déduire » | `PLOT_RESULTS_TO_DEDUCT` ; comptages utilisés tels quels tant qu'aucune décision n'est prise (D-28) |
| « Perte de surface » utilisée comme fraction conservée | `PLOT_PARTIAL` (6) ; sémantique de protocole (D-26) |
| Tiges sèches ambiguës (n° 4, n° 22) | `DEAD_STEMS_IN_REMARK` ; interprétation candidate de « Douglas sec » |
| Libellés incohérents ou inconnus | `SPECIES_LABEL_UNRESOLVED` (5) ; interprétations candidates |
| Surface cadastrale écrite « m3 » | `SURFACE_UNIT_AS_WRITTEN_M3` |
| N° de fiche absents | `SHEET_NUMBERS_MISSING` |
| Récapitulatif lisant la ligne suivante ; décalage de 5 cm (n° 10, 11) | `HISTORICAL_CLASS_MISMATCH` (2), `HISTORICAL_SPECIES_MISMATCH` (2), `STRATUM_MIXED_CLASS_GRIDS` |
| Soustractions codées en dur (Jeune futaie douglas, O41–O49) | `HISTORICAL_HARDCODED_ADJUSTMENT` ; drapeau `hardcoded_adjustment` |
| Cellules saisies à la main dans un récapitulatif | `HISTORICAL_MANUAL_VALUE` ; drapeau `manual_value_in_summary` |
| Section « 0H 50 et 4 » / « 0H 11 » (copie probable) | `CADASTRAL_SEVERAL_PARCELS` ; valeurs historiques |
| Surfaces de strate ≠ PSG | `STRATUM_AREA_DIFFERS_FROM_PSG` (8), `STRATUM_TYPE_CONTRADICTORY` (Robinier T8 / T9), `SAMPLING_RATE_AREA_DIFFERS` |
| Densités PSG non reproductibles ou d'unité fausse | `DECLARED_DENSITY_UNIT_DOUBTFUL`, `DECLARED_VALUE_NOT_PER_HA` ; comparaison `NOT_COMPARABLE` (motif) |

Deux limites, **sans création de schéma** :

- **Portée** : le patron est propre à l'inventaire dendrométrique (`inv`). Les futurs modules (sol, flore, station,
  observations 5D-D2, saisie 5D-F) auront besoin du même mécanisme. Il est inscrit comme **patron P9** (§ 3), à
  généraliser au moment de ces lots, sans dupliquer `import_finding`.
- **Granularité de l'exclusion** : `plot_calculation_decision` exclut une **placette entière**. Le document montre des
  cas qui toucheraient une partie de la placette seulement : n° 65 (« résultats à déduire »), n° 22 (tiges sèches
  peut-être comptées en « Doulgas »). Faut-il une exclusion plus fine ? À trancher avec D-28 en 5D-D3, pas maintenant.

#### 6.3.9 Calculable / non calculable

Ce que le document déclare calculable, sous réserve des conventions, se retrouve dans le moteur 4C :

| Indicateur | Statut Combes (moteur 4C) | Motif explicite quand il n'est pas calculé |
| --- | --- | --- |
| N/ha (placette, libellé, classe) | COMPUTED quand la surface est déterminée et la règle de total connue | `PLOT_AREA_UNDETERMINED`, `PLOT_TOTAL_RULE_NOT_ESTABLISHED`, `INSUFFICIENT_COVERAGE`, `NO_USABLE_PLOT` |
| Composition en nombre (`share_n`) | idem | idem ; `NO_CONFIRMED_SPECIES_INTERPRETATION` pour une composition par essence canonique |
| G/ha, Dg, Dm, composition en G | NOT_COMPUTABLE | `DBH_CLASS_CONVENTION_NOT_VALIDATED` |
| Classes de diamètre (effectifs) | disponibles comme comptages bruts, par schéma | — |
| Hdom | NOT_COMPUTABLE | `NO_HEIGHT_DATA` |
| Volume | NOT_COMPUTABLE | `NO_ACTIVE_TARIFF` (et aucune hauteur) |
| Qualité, accroissement | non calculés | aucune donnée (une seule campagne, aucune qualité) |
| Précision statistique | erreur-type **calculée** par le moteur, sous l'hypothèse déclarée d'un sondage aléatoire simple (`srs_mean_of_plot_values`, `srs_ratio_estimator_linearized`) | **précision liée au plan spatial : non calculable**, le plan des placettes est inconnu |

**Rien n'est rendu calculable artificiellement.** Le dernier point est un écart réel entre le document et
l'existant : le moteur publie une erreur-type, alors que le document juge la précision non calculable. Ce n'est pas
une erreur de calcul, puisque la méthode est déclarée dans `uncertainty_method`. Mais l'hypothèse de sondage aléatoire
simple n'est vérifiée par rien. La façon de l'afficher (présentée comme une hypothèse, ou masquée tant que le plan est
inconnu) relève de **D-32**.

#### 6.3.10 Valeurs historiques et contrôle

L'architecture distingue déjà quatre valeurs pour un même sujet :

| Valeur | Objet existant | Usage |
| --- | --- | --- |
| Valeur brute | `tally`, `plot_revision` | entrée du moteur |
| Calcul rejoué par le moteur | `computation_result` (empreinte d'entrée, méthode, motif) | résultat de l'application |
| Calcul historique du tableur | `historical_value` (formule, cache, drapeaux) | contrôle de concordance et comparaison seulement |
| Valeur déclarée du PSG | `core.declared_stand_value` | comparaison seulement |

Les comparaisons gardent leur motif quand elles sont impossibles. Sur les Combes : 1 comparaison au classeur faite ;
3 non comparables (sujet = groupe de libellés) ; 16 comparaisons au PSG non comparables (14 sujets non confirmés,
2 sans strate candidate).

Les écarts relevés par le document restent des **constats de contrôle**, jamais des corrections : PSG T12 « 444 tiges/ha »
qui est un total extrapolé ; T1 « 120 tiges » qui est un total ; T8 et T6 non reproduits. Une valeur du classeur ou
du PSG ne remplace jamais un calcul, et un calcul ne corrige jamais une valeur historique.

#### 6.3.11 Ce que la révision 3 corrige dans la révision 2

1. **Statut du document** : `ANALYSE_FICHE_INVENTAIRE.md` est disponible et étudié (R2 le disait absent).
2. **Portée de l'existant sous-estimée** : R2 parlait du classeur comme « déjà étudié à l'étape 4 (structure
   seulement) ». En réalité, l'étape 4 l'a importé intégralement : comptages, valeurs historiques, constats,
   rattachements candidats, interprétations, NOT_COMPUTABLE. L'audit § 1.2 omettait `inv.import_finding`,
   `inv.plot_calculation_decision`, `ref.dbh_class_convention` et `ref.protocol_version_decision` : ajoutés.
3. **Nature du rayon et de la surface saisis** : DÉCLARÉ, et non MES (matrice § 2).
4. **Surface et fraction** : « rien à ajouter » devient « existant suffisant, mais sémantique et usage à décider »
   (D-26, D-27, D-10d).
5. **Nouveaux besoins** :
   - lecture relascopique (MESURÉ, 5D-D2) ;
   - surface de référence de strate avec nature et source (5D-D3) ;
   - lien de reprise d'une remarque (5D-D2) ;
   - rattachement à une version d'UG (5D-D1) ;
   - patron P9 à généraliser (5D-D2 / 5D-F) ;
   - granularité d'exclusion à décider (5D-D3).
6. **Écart sur la précision statistique** : rendu visible (D-32).

#### 6.3.12 Thèmes de peuplement de la révision 2 (conservés, mis à jour)

Légende Statut : **MODÉLISÉ** (existe dans `inv`), **PARTIEL**, **ABSENT**. Nature : B brute, C calculée, D
diagnostiquée. **Aucun champ n'est créé parce qu'il figure dans la liste** : la colonne « Décision » dit si un objet
est justifié.

| Thème | Statut | Niveau | Nature | Présence dans le classeur Combes (document) | Décision d'architecture |
| --- | --- | --- | --- | --- | --- |
| Composition | MODÉLISÉ | placette → unité | C (`share_n`, `share_g`) | colonnes d'essences | rien à ajouter ; essence canonique liée à D-1 / D-3 |
| Structure | ABSENT | unité / strate | B (terme sourcé) puis D | nom de feuille seulement | observation d'unité (5D-D2) ; jamais déduite du nom de feuille |
| Densité (N/ha) | MODÉLISÉ | placette → unité | C | comptages + surface | rien à ajouter |
| Classes de diamètre | MODÉLISÉ | placette | B (`tally`) | deux séries, convention inconnue | § 6.3.3 ; D-10a à D-10c |
| Diamètre individuel | MODÉLISÉ | arbre | B | absent du classeur | ajouter la **grandeur mesurée** (diamètre / circonférence) au protocole (§ 11.4, D-24) |
| Hauteur | MODÉLISÉ (champ) | arbre | B | absente | campagne de hauteurs : D-10e |
| G, G/ha | MODÉLISÉ | arbre → unité | C | 2 G relascopiques en remarque (non structurés) | NOT_COMPUTABLE tant que la convention manque ; lecture relascopique = mesure distincte (§ 6.3.2) |
| Dg | MODÉLISÉ | unité | C | — | idem |
| Hdom | MODÉLISÉ | unité | C | — | D-10e |
| Volume | MODÉLISÉ | unité | C | aucune | tarif sourcé (D-10f) ; **unité du résultat** (m³, stère) à porter par le calcul |
| Qualité | PARTIEL | arbre | B tel qu'écrit | absente | vocabulaire sourcé (DA-13) |
| Régénération | ABSENT | placette | B | **remarque libre** seulement | observation de régénération (5D-D2) ; la remarque reste telle qu'écrite (§ 6.3.6) |
| État sanitaire | ABSENT | arbre / placette / unité | B puis D | remarque libre ; libellé « Douglas sec » | observation sanitaire ; l'état n'est jamais tiré d'un libellé sans décision (`stem_state` candidat) |
| Dégâts (dont gibier) | ABSENT | placette | B | remarque libre | observation de dégâts |
| Couvert | ABSENT | placette | B | remarque libre | observation de placette ; éclairement partagé (§ 9) |
| Bois mort | PARTIEL | arbre (sur pied) ; placette (au sol) | B | via libellé (« sec ») et remarques | bois mort au sol : observation propre |
| Arbres d'avenir | ABSENT | arbre | décision (désignation) | remarque libre | désignation d'arbre (5D-D2) |
| Sous-étage | ABSENT | placette | B | remarque libre | observation de placette |
| Hétérogénéité | ABSENT | unité | B puis D | — | observation d'unité ; elle peut motiver une subdivision (5D-D1) |
| Surface et fraction de placette | MODÉLISÉ | placette | B (déclaré) | rayon, surface, « Perte de surface », pente | existant suffisant ; sémantique et usage à décider (§ 6.3.4 ; D-26, D-27, D-10d) |
| Remarques libres | MODÉLISÉ | placette | B | 16 remarques | **aucune extraction automatique** ; reprise = nouvelle observation humaine, datée, liée à la remarque source (§ 6.3.6) |

---

## 7. Sol et pédologie (révision 2 : confronté à l'aide au relevé pédologique)

### 7.1 Ce que disent les sources

- `Aide_releve_pedologique.pdf` est une **aide aux commentaires**, pas une fiche de description. Elle liste 12
  rubriques et, pour chacune, les enjeux qu'elle permet de commenter. Elle ne donne ni classes, ni seuils, ni méthode.
- `CHARTS FOR ESTIMATING PROPORTIONS.pdf` fournit une **méthode d'estimation visuelle** des pourcentages de taches et
  d'éléments grossiers.
- `FallbackPDF.pdf` fournit une **table de réserve utile par classe de texture** à portée départementale (Aisne),
  rattachée à un triangle de texture nommé.

### 7.2 Correspondance SOL

Colonnes : champ ou rubrique tel qu'écrit → nature → niveau métier → futur objet → vocabulaire → brute / interprétée →
provenance → temporalité. « Commentaires de l'aide » = ce que la source rattache à la rubrique : ce sont des **thèmes
de diagnostic**, jamais des champs.

| Rubrique (source) | Nature | Niveau | Futur objet | Vocabulaire | Brute / interprétée | Provenance | Temp. | Commentaires de l'aide (thèmes de diagnostic, tels qu'écrits) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| « Litière » (aide) | OBS | profil (surface) | profil de sol | **aucun dans la source** | brute | fiche + version, auteur, date | D | décomposition, minéraux, pH, macrofaune, aération, climat (engorgement), essence |
| « Profondeur » (aide) | MES | profil | profil de sol | unité non écrite | brute | idem | D | enracinement, stabilité, réserve en eau, réserve en éléments minéraux, résistance à la sécheresse, choix des essences |
| « Texture » (aide) ; classes de texture (table RU) | OBS (au toucher) ou MES (laboratoire) : méthode à déclarer | horizon (ou profil si la source ne distingue pas) | horizon | classes d'un **triangle versionné** (la table cite le triangle de l'Aisne, JAMAGNE) | brute | fiche + triangle (D-19) | D | portance, porosité, réserve en eau, drainage, période d'exploitation, tassement, réserve en éléments minéraux, hydromorphie, pH, stabilité |
| « Éléments grossiers » (aide) ; planches « ANNEXE 3 » | ESTIMÉ (planche citée) | horizon | horizon | % estimé ; planche = méthode | brute | méthode citée | D | drainage, portance (tassement), enracinement, réserve en éléments minéraux, pH |
| « Structure » (aide) | OBS | horizon | horizon | **aucun dans la source** | brute | fiche + vocabulaire (à obtenir) | D | enracinement, réserve en éléments minéraux, drainage, hydromorphie, oxygénation, état sanitaire, stabilité, porosité |
| « Compacité » (aide) | OBS | horizon | horizon | **aucun dans la source** | brute | idem | D | asphyxie, fertilité, drainage, système racinaire, stabilité, alimentation, profondeur de la réserve, résistance à la sécheresse, travail du sol |
| « Calcaire » (aide) | OBS (méthode à déclarer) | horizon | horizon | présence / intensité : **non écrit** | brute | méthode citée | D | « riche minéralement », « pH > 7 », « ⚠ Calcifuge (choix des essences) » — énoncés d'interprétation de la source, **non généralisés** |
| « Hydromorphie » (aide) ; taches (planches) | OBS / ESTIMÉ (% de taches, planche) | horizon (profondeur d'apparition) | horizon | % estimé ; autres classes non écrites | **brute** (taches) ≠ **interprétée** (hydromorphie) | méthode citée | D | asphyxie, tassement, stabilité, faune du sol, choix des essences, pauvreté chimique, état sanitaire, période d'exploitation |
| « Racines » (aide) | OBS | profil / horizon | profil de sol | **aucun dans la source** | brute | fiche | D | profondeur du sol forestier, richesse minérale, obstacle, tassement, stabilité |
| « pH » (aide) | MES si mesuré (méthode citée) ; sinon non renseigné | horizon | analyse ou mesure de terrain | valeur + méthode | brute | méthode, appareil ou laboratoire | D | choix des essences, types d'humus, calcaire, richesse minérale, évolution du sol |
| « Réserve Utile » (aide) ; table RU (FallbackPDF) | **CALC** (méthode sourcée et versionnée) | profil | indicateur sol (P3) | mm (la table donne mm/cm par classe de texture) | interprétée (calculée) | méthode + table + territoire de validité | D | production, choix des essences, résistance à la sécheresse, état sanitaire |
| « Conclusion » (aide) | **DIAG** | profil → unité | diagnostic sol (P2) | conclusion telle qu'écrite ou terme sourcé | interprétée | auteur, preuves citées | D | fertilité, enracinement, exploitation, choix des essences |
| Humus (cité « Types d'Humus » sous pH) | OBS puis DIAG (référentiel) | profil | profil / diagnostic | référentiel non fourni (D-6) | brute puis interprétée | référentiel cité | D | — |
| Horizons, couleur | — | horizon | horizon | — | — | — | — | **NON COUVERT** par les deux sources : propositions V1 gardées |
| Fosse / sondage (outil, profondeur atteinte, arrêt) | OBS / MES | point | fosse / sondage | — | brute | — | D | **NON COUVERT** : proposition V1 gardée |

Règles confirmées ou ajoutées :

- La réserve utile est un **calcul** ; la table par texture est une méthode possible **de portée départementale** :
  l'appliquer hors de son territoire est une décision (D-6), jamais un défaut. Aucune valeur de la table n'est reprise.
- La **classe de texture** n'a de sens qu'avec son triangle : un même nom de classe peut couvrir des domaines
  différents selon le triangle ; la texture observée cite le triangle et sa version (D-19).
- L'**hydromorphie** est une interprétation : le terrain relève des taches (avec % estimé et profondeur), le
  diagnostic conclut à l'hydromorphie.
- La rubrique « Calcaire » de l'aide associe « ⚠ Calcifuge » au choix des essences : c'est un **thème de diagnostic
  d'aptitude** (5D-E), pas une règle d'exclusion ; il ne s'applique à aucune essence sans source d'aptitude.
- Le diagnostic sol ajoute une sortie **contrainte d'exploitation** (portance, tassement, période d'exploitation),
  qui relie le sol à la dimension 5D-A `exploitation_desserte`.
- Les mentions du PSG Combes (substratum granitique, sols bruns ou hydromorphes, p. 4 l. 16) restent **déclarées**.

---

## 8. Flore forestière

### 8.1 État : **CORPUS FLORE FORESTIÈRE MANQUANT / À CONSTITUER**

Le dépôt ne contient aucun référentiel taxonomique de flore, aucune flore forestière, aucune valeur écologique,
aucun groupe d'espèces indicatrices. Les guides 5D-A ne citent la flore indicatrice que dans **3 relevés sur 632**
(la flore intervient surtout **indirectement**, via la station : 107 relevés). Les sources à obtenir sont décrites
dans `5D_GAPS_SOURCES.md` § 2. **Le lot documentaire 5D-B0 reste obligatoire** avant tout objet flore.

Révision 2 : la fiche station contient un tableau « RELEVE DES VARIABLES FLORISTIQUES » (colonnes « N° », « NOM des
espèces », « ab/do ») **vierge** : elle ne nomme **aucune espèce** et n'écrit pas l'échelle d'abondance-dominance.
L'aide sol ne nomme aucune espèce (« Calcifuge » qualifie un choix d'essence, pas un taxon). Aucun taxon n'est donc
mentionné par ces sources ; aucun n'est ajouté.

### 8.2 Quatre couches séparées

| Couche | Nature | Contenu | Exemple de forme (sans contenu) |
| --- | --- | --- | --- |
| **A. Taxonomie / identité** | référentiel versionné (P5) | taxon, nom scientifique valide, auteur, rang, parent, noms vernaculaires, synonymes, identifiant du référentiel (TAXREF), version | « taxon T, identifiant TAXREF n, version v » |
| **B. Relevé botanique** | observation (P1) | campagne, date, observateur, unité, placette / point, n° de ligne, **nom tel qu'écrit** (colonne « NOM des espèces »), taxon résolu ou non, certitude d'identification, abondance-dominance (« ab/do », échelle citée), recouvrement %, fréquence, strate, surface du relevé, photo, note | « ligne 3 : nom tel qu'écrit N, ab/do x (échelle E), identification probable » |
| **C. Valeur écologique / indicatrice** | référence sourcée (P4) | taxon ou groupe → gradient, valeur ou classe telle qu'écrite, force indicatrice, territoire, source, version, page, extrait, confiance | « selon la source S (v, p.), T est classé … » |
| **D. Diagnostic floristique** | diagnostic (P2) | cortège retenu, indicateurs calculés (P3), conclusion, sources de C utilisées, contradictions, données manquantes, confiance | « cortège suggérant … selon S ; non concluant » |

Confrontation à la fiche : n° de ligne, nom tel qu'écrit et ab/do sont **CONFIRMÉS** ; strate, surface du relevé,
certitude, recouvrement % et fréquence sont **NON COUVERTS** (absents de la fiche, gardés comme propositions, D-7).

Règles :

- A ≠ C : un taxon n'a aucune valeur écologique propre dans le référentiel A ; les valeurs vivent en C, avec leur
  source. **Plusieurs sources C peuvent coexister et se contredire** : les deux sont gardées.
- B ne contient aucune interprétation ; le **nom tel qu'écrit** est conservé même après rattachement à un taxon ; une
  identification incertaine reste incertaine.
- **Une seule plante ne détermine jamais une station.** Le diagnostic D raisonne sur un cortège et n'est qu'une
  **preuve** parmi d'autres du diagnostic stationnel (§ 9).
- `ref.species` (essences forestières, `DEV_PROVISIONAL`) n'est pas étendu silencieusement aux plantes du sous-bois
  (D-3).

### 8.3 Strates

Arborée, arbustive, herbacée, muscinale (proposition V1, NON COUVERTE par la fiche ; seuils de hauteur à prendre dans
la méthode de relevé choisie, pas fixés ici).

---

## 9. Station forestière (révision 2 : confrontée à la fiche « RELEVE DES VARIABLES STATIONNELLES »)

### 9.1 Matrice exacte des variables de la fiche

Colonnes : variable telle qu'écrite → observation / mesure / calcul / diagnostic → unité ou vocabulaire tel qu'écrit →
méthode → niveau spatial → provenance → usage futur. **Aucune station réelle n'est créée.**

| Variable (fiche) | Nature | Unité / vocabulaire (tel qu'écrit) | Méthode | Niveau spatial | Provenance | Usage futur |
| --- | --- | --- | --- | --- | --- | --- |
| « FORET de », « Parcelle » | DÉCL (identification) | texte | — | propriété, parcelle | fiche | rattachement à `core.forest_parcel` (hypothèse P2 si le libellé ne correspond pas) |
| « x= », « y= » | MES | nombres tels qu'écrits | **non écrite** ; système de coordonnées non écrit | point | fiche + D-16 | géométrie du point **après** déclaration du système ; coordonnées brutes gardées |
| « CARTE » | DÉCL | texte | — | point | fiche | carte support citée (source de la position) |
| « AUTEUR », « N° RELEVE », « DATE » | provenance | texte, date | — | relevé | fiche | enveloppe de provenance |
| « GEOMORPHOLOGIE » — colonne 1 : Plateau, Plaine, Montagne, Collines, Autre | OBS | cases ; échelle **km** seulement | « cocher la ou les cases » | voisinage (km) | fiche | variable stationnelle (multi-valeur) |
| colonne 2 : Zone plane, Versant, Vallée, Dépression / cuvette, Fond de vallon (avec cours d'eau ; sec) | OBS | cases × échelle **km / hm / dam** | idem | voisinage (échelle cochée) | fiche | variable stationnelle (forme × échelle) ; le fond de vallon porte une précision (cours d'eau / sec) |
| colonne 3 : Dôme ou croupe, Replat sur versant, Autre, Autre, Indéterminé | OBS | cases × échelle km / hm / dam | idem | voisinage | fiche | idem ; « Autre » exige un texte ; « Indéterminé » est une valeur valide |
| « % pente (au point d'obs.) » | MES | % | instrument non écrit | point | fiche | variable stationnelle ; **distincte** de `plot_revision.slope_pct_entered` (pente de placette d'inventaire) |
| « Altitude » | MES (ou lue sur carte : méthode à déclarer) | unité non écrite | non écrite | point | fiche | variable stationnelle ; une altitude MNT serait EXT, autre nature |
| « Situation sur le versant » : rupture pente sup., 1/3 sup, 1/3 sup à 1/3 inf., 1/3 inf., rupture de pente inf. | OBS | 5 cases | cocher | point | fiche | variable stationnelle (vocabulaire de fiche) |
| « Profil en long à l'endroit de la placette » : convexe / légt conv., concave / légèrt conc., rectiligne / sans objet | OBS | 6 cases (3 paires) | cocher | point | fiche | variable stationnelle |
| « Position le long des courbes de niveau » : saillant, rentrant, sans objet, autre | OBS | 4 cases | cocher | point | fiche | variable stationnelle |
| « Confinement » | OBS | **case libre** : vocabulaire non écrit | non écrite | point | fiche + D-17 | variable stationnelle ; texte tel qu'écrit tant que le vocabulaire n'est pas décidé |
| « Exposition » | MES ou OBS | **case libre** : unité non écrite | non écrite | point | fiche + D-17 | variable stationnelle ; une exposition calculée sur MNT serait EXT |
| « Bilan des circulations latérales » : − / 0 / + | **OBS – appréciation** | 3 cases | jugement de terrain | point | fiche + D-18 | preuve du diagnostic hydrique ; **jamais** le diagnostic lui-même |
| « Éclairement direct au sol » : > 80 %, 20 à 80 %, < 20 %, nul | OBS (estimation en classes) | 4 classes | non écrite | point | fiche | **une** observation citée par station et peuplement (`couvert_eclairement`) |
| « REMARQUES OU CROQUIS » | OBS | texte, dessin | — | relevé | fiche | texte tel qu'écrit ; croquis = pièce jointe |
| « RELEVE DES VARIABLES FLORISTIQUES » : N°, NOM des espèces, ab/do | OBS | n°, texte, ab/do (échelle non écrite) | non écrite | relevé | fiche + D-7 | relevé botanique (couche B, § 8), rattaché à la même visite |

### 9.2 Ce que la confrontation change par rapport à V1

- **Variables manquantes en V1** : géomorphologie multi-échelle ; situation sur le versant ; profil en long ;
  position le long des courbes de niveau ; bilan des circulations latérales ; coordonnées telles qu'écrites et carte.
- **Variables mélangées en V1** : « position topographique, confinement, microrelief » regroupait trois choses ; la
  fiche en fait cinq variables distinctes (et ne connaît pas « microrelief »). « Pente, exposition » : deux variables,
  deux méthodes.
- **Classement corrigé** : le bilan des circulations latérales est une **appréciation de terrain**, pas un diagnostic
  (V1 classait la « disponibilité en eau » en diagnostic, ce qui reste vrai) ; l'éclairement au sol est une observation
  partagée, pas une donnée propre au peuplement.
- **Non couvert par la fiche** : climat, géologie, substrat, sol (renvoi au profil), données externes. Ils restent des
  propositions V1 fondées sur le SRGS, les guides et les besoins de l'aptitude.

### 9.3 Station diagnostiquée (P2) — inchangé, précisé

Contenu : catalogue / référentiel utilisé et version (`corpus.source_document`, type `catalogue_stations`) ; station
proposée (terme sourcé `corpus.term`, `term_kind = station`, qui exige déjà un catalogue) ; critères concordants,
contradictoires, manquants (chacun citant l'observation, le calcul ou le diagnostic) ; niveau de confiance ;
stations alternatives ; auteur ; date ; statut (`candidate`, `confirmed`…).

**« Station non déterminable » et « station inconnue » sont des résultats valides.** La fiche station ne contient
**aucune clé de détermination** : elle fournit des preuves, pas une station. Les classes de station du SRGS (annexe 7,
catalogues 2004 et 2021 hors corpus) restent BLOCKED tant que ces catalogues ne sont pas obtenus (D-5).

---

## 10. Contraintes réglementaires et environnementales

Existant : règles `regulatory` (5C) avec portée territoriale, essence, stade, station ; conflits de conformité
(`corpus.conformity_conflict`). À venir : zonages environnementaux et risques (R0141 différée jusqu'à la couche
PPR / contraintes environnementales), y compris le **risque incendie** et les **risques gravitaires** relevés dans les
guides (§ 11.4) — comme données externes ou règles sourcées, jamais tirées d'un guide technique. Une contrainte
s'évalue sur une **version d'UG à une date** ; son résultat (conforme, non conforme, non évaluable + motif) est un
résultat d'évaluation, distinct d'un diagnostic forestier. Une référence technique ne produit jamais de non-conformité.

**Formulations prescriptives des guides techniques.** Plusieurs guides emploient « obligatoire » ou « impératif »
(chênes blancs I5M p. 10 « il est impératif de reboiser », déjà noté ; hêtre p. 14 ; peuplier p. 1 ; noyers p. 2 ;
châtaignier p. 4 ; mélèzes p. 2 et p. 6). Elles restent des **formulations techniques** (force telle qu'écrite), jamais
des obligations réglementaires. Les renvois d'un guide à une réglementation (« Respect des réglementations… », peuplier
p. 2 ; « Vérifier la réglementation… », robiniers p. 4) ne sont pas des sources réglementaires : la règle, si elle
existe, doit venir d'un texte réglementaire verrouillé.

---

## 11. Références techniques, itinéraires et aptitude

### 11.1 Références techniques (5D-A)

Les 632 relevés restent un inventaire documentaire (inchangé en révision 2). Point d'architecture : **la position
d'une UG dans un itinéraire (itinéraire + phase + contexte) est un diagnostic sylvicole (P2)**, jamais déduit d'un
libellé d'inventaire ni d'un seul indicateur. Sans ce diagnostic, aucune référence ne s'applique, même les 21 qui ne
citent que la densité.

### 11.2 Aptitude essence × station (5D-E, non calculée)

Objet futur « aptitude » : essence (référentiel), station (terme d'un catalogue, version), contexte climatique,
classe d'aptitude telle qu'écrite par la source, facteurs favorables, limitants, rédhibitoires, sensibilités (gelées,
neige, sécheresse, vent, sol carbonaté… telles qu'écrites), territoire, source, page, version, confiance. **Aucune
matrice n'est remplie sans source.** Plusieurs sources peuvent coexister.

### 11.3 Essence × contexte × peuplement → évaluabilité des itinéraires

Le futur moteur répond d'abord « **quels itinéraires sont évaluables** pour cette UG à cette date », puis seulement
« lesquels sont compatibles ». Entrées : station diagnostiquée, sol, flore, essence(s), état du peuplement
(densité, structure, stade, régénération, qualité, sanitaire), climat, objectifs, contraintes, références. Chaque
référence 5D-A déclare ses dimensions d'entrée ; une dimension absente indispensable rend la référence
NON_EVALUABLE avec le motif « dimension X absente ». La correspondance dimension → objet métier est au § 15.

### 11.4 Contrôle de généralité sur 16 autres guides CNPF (révision 2)

Méthode : lecture du texte des 16 fichiers (couche texte), recherche de besoins de données non couverts par les 27
dimensions ; pages citées d'après le numéro de page du fichier. **Aucune valeur n'est transcrite** ; aucune valeur
propre à une essence n'est généralisée.

**Résultat global** : la structure (itinéraire → phases → objectifs / valeurs / enjeux / gestion / attentions ;
contextes A, B, C) est la même que pour Douglas et chênes blancs ; les patrons P1–P8 suffisent. Neuf besoins dépassent
les 27 dimensions ; quatre précautions s'ajoutent.

| # | Besoin nouveau | Guides, pages, contexte (sans valeur) | Pourquoi l'architecture doit le prévoir | Rattachement dans l'inventaire 632 (inchangé) |
| --- | --- | --- | --- | --- |
| N1 | **Accroissement** (dont accroissement en circonférence) et **mesure en circonférence à 1,30 m** | peuplier p. 1–2 (phases décrites par l'accroissement en circonférence ; circonférence à 1,30 m ; « suivre … la croissance par échantillonnage ») ; châtaignier p. 3 (accroissements sur la circonférence) ; chêne rouge p. 1 (accroissement sur le diamètre) | une phase d'itinéraire peut être définie par un accroissement : il faut un calcul inter-mesures (P3) et une grandeur mesurée déclarée au protocole (diamètre ou circonférence) | 1 relevé CB (`CB.I9.D.VAL.CONV`) rattaché à `volume` / `surface_terriere` |
| N2 | **Contexte d'itinéraire à critères hétérogènes**, dont **hauteur dominante à un âge de référence** | contexte défini par la station et la hauteur dominante à 50 ans (chênes blancs p. 9, hêtre p. 3, mélèzes p. 3, pin sylvestre p. 3) ; par l'origine du peuplement (châtaignier p. 1, pin sylvestre p. 1, noyers p. 1) ; par le produit visé (robiniers p. 1) ; par l'intensité de l'itinéraire (pin maritime p. 1) ; par « station (climat) x cultivar x entretiens » (peuplier p. 1) | le contexte n'est pas toujours une station : objet « contexte d'itinéraire » défini par la source, avec des critères typés (station, Hdom à âge de référence, origine, produit, cultivar) ; la Hdom à âge de référence exige l'âge et des courbes de croissance sourcées (absentes) | absorbé dans `station`, `objectif`, `hauteur_hdom`, `age` |
| N3 | **Niveau cépée / souche** et **origine de la tige** (franc-pied, rejet, drageon) | châtaignier p. 9 (nombre de brins par cépée) ; hêtre p. 11 et p. 14 (cépées qui rejettent, tiges de franc-pied) ; chêne rouge p. 2 et p. 4 (franc-pied / rejets) ; robiniers p. 3 (rejets et drageons) ; chênes blancs p. 7 et p. 9 | un comptage par cépée ou une densité de cépées n'existe ni au niveau arbre ni au niveau placette : niveau intermédiaire (D-22) | 36 relevés CB, rattachés surtout à `stade_structure`, `regeneration`, `qualite`, `age` |
| N4 | **Risque incendie** (continuités de combustible, entretiens) | pin d'Alep p. 1 et p. 3 ; pin maritime p. 1–2 ; pins noirs p. 1 et p. 3 | ni `climat` ni `milieu_paysage` ne portent ce risque ; il combine une observation de strates (continuité verticale / horizontale) et une donnée externe (zonage) | aucun (0 relevé) |
| N5 | **Fonction de protection, risques gravitaires, érosion** | mélèzes p. 3 (protection des sols, avalanche, chute de blocs) ; érosion : hêtre p. 3, chênes blancs p. 11, Douglas p. 1 ; protection des sols en terrain en pente : châtaignier p. 5 | objectif de protection et contrainte liée à la pente et aux aléas, distincts de la production | 6 relevés (érosion) rattachés à `topographie`, `sol`, `milieu_paysage` |
| N6 | **Taux de reprise des plants** | cèdre p. 5 ; Douglas p. 6 ; pin sylvestre p. 10 ; peuplier p. 1 | observation de suivi après plantation, qui déclenche une opération (regarnis) : donnée mesurée datée rattachée à une réalisation | 2 relevés DG, rattachés à `sol`, `regeneration`, `intervention_precedente` |
| N7 | **État d'élagage de l'arbre** (hauteur élaguée, arbres désignés élagués) | cèdre p. 2 ; chêne rouge p. 1 ; noyers p. 4 ; peuplier p. 2 ; pins noirs p. 2 ; mélèzes p. 2 ; feuillus précieux p. 2 | l'opération d'élagage (réalisation) ne dit pas l'état de l'arbre ; la hauteur élaguée est une mesure arbre | 15 relevés, rattachés à `objectif`, `intervention_precedente`, `qualite` |
| N8 | **Houppier** (proportion de houppier vivant, houppier dégagé) | chêne rouge p. 9 ; épicéa commun p. 3 ; mélèzes p. 1 | mesure arbre (hauteur de base du houppier) nécessaire à un calcul de proportion ; V1 ne prévoyait que l'élancement | 14 relevés, rattachés surtout à `qualite` |
| N9 | **Données économiques** (coût des travaux, bilan économique, valeur du lot, rentabilité) | peuplier p. 2 ; chêne rouge p. 9 ; chênes blancs p. 25 ; pins noirs p. 7 ; pin d'Alep p. 4 ; épicéa commun p. 5 ; châtaignier p. 3 | les scénarios et la comparaison (lot ultérieur) en ont besoin ; données déclarées ou sourcées, jamais estimées par défaut | 7 relevés CB, rattachés à `objectif`, `station` |

Précautions (pas de nouvelle dimension, mais une exigence) :

| # | Précaution | Guides, pages | Exigence |
| --- | --- | --- | --- |
| C1 | **Catégories de grosseur** définies par chaque guide, avec des définitions qui ne coïncident pas (borne inférieure de la catégorie « perches » différente entre pin d'Alep p. 3 et châtaignier p. 5, chênes blancs p. 3, pin sylvestre p. 5, pins noirs p. 4) | ces pages | un schéma de classes **par source** (`ref.dbh_class_scheme` + citation) ; jamais une grille commune |
| C2 | **Unité de volume** : stères/ha pour les taillis (châtaignier p. 9, chênes blancs p. 7 et p. 9, hêtre p. 11), m³/ha ailleurs | ces pages | le résultat de volume porte son unité ; aucune conversion stère ↔ m³ sans source |
| C3 | **Agents sanitaires nommés** (hylobe, scolytes, fomès, maladie de l'encre, chancre, phytophthora…) | cèdre p. 5 ; Douglas p. 5 ; épicéa commun p. 1 ; épicéa de Sitka p. 1 ; pin maritime p. 2 ; châtaignier p. 2 ; sapin pectiné p. 1 ; mélèzes p. 2 | vocabulaire d'agents sourcé (référentiel sanitaire à obtenir) ; une liste tirée d'un guide d'essence ne vaut pas référentiel |
| C4 | **Cultivars, hybrides, provenances** du peuplement en place | peuplier p. 1–2 ; châtaignier p. 3–4 ; mélèzes p. 6 | `materiel_vegetal` n'est pas seulement une donnée de programme : c'est aussi un attribut déclaré ou observé du peuplement |

Besoins vérifiés et **déjà couverts** (aucune extension) : arbres habitat, à cavités, bois mort à conserver
(`milieu_paysage`, observation de bois mort) ; pastoralisme et sylvopastoralisme (`pression_gibier`, DA-18, objectif) ;
équilibre sylvo-cynégétique et plan de chasse (`pression_gibier` ; plan de chasse = document externe) ; sensibilité aux
gelées, à la neige, à la sécheresse, au vent (`climat`, aptitude « sensibilités », dégâts climatiques observés) ;
qualité liée à la régularité des cernes (accroissement N1 + `qualite`) ; produits visés (piquets, bois de feu,
déroulage…) comme précision d'`objectif`.

---

## 12. Diagnostics (objets de premier rang)

Enveloppe commune (P2 + P3 + P4) : objet diagnostiqué (version d'UG, placette, profil, relevé, arbre) ; type ;
date ; auteur ; méthode (manuelle, assistée, calculée) et version ; conclusion (terme sourcé ou texte) ; statut
(`candidate`, `confirmed`, `rejected`, `superseded`) ; **preuves** citées (observations, mesures, calculs, autres
diagnostics, références, règles, chacune avec sa version) ; hypothèses ; limites ; données manquantes ; niveau de
confiance ; diagnostics alternatifs.

Types prévus : peuplement, sanitaire, sol (dont contrainte d'exploitation, révision 2), floristique, stationnel,
aptitude essence, sylvicole (itinéraire + phase + contexte). Une conclusion n'écrase jamais ses preuves ; un nouveau
diagnostic supersède l'ancien sans le supprimer.

---

## 13. Objectifs, recommandations, choix, prescriptions, réalisations

Cinq objets distincts, reliés par des citations :

| Objet | Qui | Exemple | Existant |
| --- | --- | --- | --- |
| **Objectif du propriétaire** (propriété ou UG, période, priorité ; produit visé ; fonction de protection) | propriétaire (saisi par le gestionnaire, attribué) | « favoriser la production de bois d'œuvre » | ABSENT |
| **Recommandation technique** (résultat d'évaluation d'une référence) | moteur ou gestionnaire, citant la référence | « itinéraire X recommandé sous conditions » | ABSENT (références en 5D-A3) |
| **Choix du gestionnaire** (motivé, cite objectifs, diagnostics, recommandations retenues ou écartées) | gestionnaire | « itinéraire Y retenu » | PARTIEL (`manager_decision` limité aux règles) |
| **Prescription PSG** (opération prescrite, UG, année ou période) | gestionnaire, dans un PSG versionné | « éclaircie en 2029 » | ABSENT |
| **Réalisation** | opérateur, gestionnaire | « éclaircie réalisée le 14/11/2030 » | ABSENT |

Le choix du propriétaire et celui du gestionnaire restent distincts (déjà noté au plan 5D-A).

---

## 14. Programme, suivi et saisie terrain

### 14.1 Opérations (conceptuel)

Types (liste de travail, vocabulaire à sourcer) : coupe, éclaircie, coupe sanitaire, coupe définitive, plantation,
regarnis, enrichissement, dégagement, dépressage, taille, élagage, cloisonnement, broyage, préparation du sol,
protection contre le gibier, entretien contre l'incendie, travaux d'infrastructure.

Cycle de vie : `prescrit` → `prévu` → `programmé` → (`reporté`)* → `réalisé` | `annulé`. Chaque transition est un
événement daté (P1, P7). Une réalisation porte : date réelle, surface, quantité (volume avec unité, nombre de
plants…), unité, opérateur ou entreprise, motif d'écart, commentaire, photos, coût éventuel (déclaré) ; elle cite
l'opération prévue. Une réalisation sans prescription est possible (coupe d'urgence) et reste visible comme telle. Le
suivi d'une plantation (taux de reprise, N6) est une observation qui cite la réalisation.

### 14.2 Saisie terrain (5D-F)

Navigation : propriété → parcelle forestière → UG (version en vigueur) → sous-unité éventuelle → **nouvelle visite**
(campagne terrain) → modules : Peuplement, Sol, Flore, Station, Sanitaire, Photos, Notes.

- Les modules suivent les **fiches versionnées** (P8) : le module Station reprend la fiche (localisation,
  géomorphologie à trois échelles, position topographique, remarques ou croquis) ; le module Flore reprend « N°, nom,
  ab/do » ; le module Sol reprend les rubriques de l'aide, avec la planche d'estimation comme méthode.
- Saisie **progressive et conditionnelle** : « profil réalisé ? » non → aucun champ de rubrique sol ; « inventaire
  dendrométrique ? » → choix du protocole (versionné) → champs du protocole seulement.
- Un relevé **incomplet** est valide ; les manques sont explicites (non relevé ≠ absent ≠ zéro ≠ « indéterminé »
  coché).
- Hors ligne : identifiants générés sur l'appareil, écriture en ajout seul, horodatage et appareil dans
  l'enveloppe de provenance, synchronisation sans écrasement (deux saisies concurrentes = deux révisions à
  arbitrer), référentiels embarqués en lecture seule avec leur version.
- Le terrain ne calcule pas de diagnostic définitif ; il peut afficher des calculs provisoires marqués comme tels.

---

## 15. Matrice : dimension demandée par les références 5D-A → objet métier

Comptes : nombre de relevés 5D-A citant la dimension ; « seule manquante » : relevés pour lesquels c'est la seule
dimension absente (hors densité, calculable). Colonne « Source de terrain » : ce que les fiches de la révision 2
apportent, complété en révision 3 par `ANALYSE_FICHE_INVENTAIRE.md` (mention « r3 »). **Les comptes 5D-A sont inchangés.**

| Dimension 5D-A | Relevés | Seule manquante | Objet métier qui la fournira | Nature | Lot | Source de terrain (rév. 2) |
| --- | --- | --- | --- | --- | --- | --- |
| `stade_structure` | 130 | 42 | observation d'unité (termes sourcés) + diagnostic peuplement | observé / diagnostiqué | 5D-D2 / D3 | aucune |
| `regeneration` | 118 | 17 | observation de placette (régénération) + diagnostic | observé / mesuré | 5D-D2 | classeur : remarque libre seulement (r3 : confirmé) |
| `qualite` | 111 | 19 | mesure arbre (qualité, désignation, élagage, houppier) + diagnostic qualité | mesuré / diagnostiqué | 5D-D2 / D3 | aucune |
| `station` | 107 | 8 | diagnostic stationnel (catalogue) ; contexte d'itinéraire (N2) | diagnostiqué | 5D-C3 | fiche station (preuves, pas de clé) |
| `densite` | 102 | — | calcul N/ha | calculé (EXISTE) | 4C | classeur |
| `diametre_dg` | 88 | 12 | calcul Dg / Dm / diamètre dominant (conventions de classes) | calculé | 4C / 5D-D3 | classeur : deux séries de classes, convention inconnue (r3) |
| `objectif` | 78 | 5 | objectif du propriétaire (produit visé, protection), choix du gestionnaire | décision | lot objectifs | aucune |
| `essence` | 76 | 5 | référentiel taxonomique + interprétation des libellés ; cultivar (C4) | référentiel | 5D-B1 / 5D-E | classeur (libellés) |
| `age` | 68 | 15 | âge connu / estimé / déclaré | observé / déclaré | 5D-D2 | aucune |
| `intervention_precedente` | 64 | 12 | réalisations (historique des coupes et travaux) | réalisation | lot suivi | aucune |
| `surface_terriere` | 42 | 21 | calcul G/ha (conventions de classes) ; lecture relascopique mesurée (r3, 5D-D2) | calculé / mesuré | 4C / 5D-D3 ; 5D-D2 | classeur : classes ; 2 G relascopiques en remarque, non structurés (r3) |
| `volume` | 40 | 6 | calcul V/ha (tarif sourcé ; unité m³ ou stère, C2) | calculé | 4C / 5D-D3 | aucune |
| `vegetation_concurrente` | 39 | 6 | observation de placette (concurrence) ; relevé floristique | observé | 5D-D2 / 5D-B2 | classeur : remarque libre |
| `hauteur_hdom` | 36 | 12 | mesure de hauteurs + calcul Hdom (définition versionnée) | mesuré / calculé | 5D-D3 | aucune |
| `exploitation_desserte` | 35 | 19 | observation d'unité (cloisonnements, desserte) ; **diagnostic sol : contrainte d'exploitation** | observé / diagnostiqué | 5D-D2 / 5D-C1 | aide sol (« Conclusion : Exploitation » ; portance, tassement, période) |
| `milieu_paysage` | 35 | 6 | observation d'unité (enjeux, arbres remarquables, arbres habitat) | observé | 5D-D2 | aucune |
| `couvert_eclairement` | 26 | 3 | observation partagée « éclairement direct au sol » + couvert de placette | observé | 5D-C2 / 5D-D2 | **fiche station** (4 classes) ; classeur : remarque libre (r3) |
| `sol` | 24 | 3 | profil (rubriques) + diagnostic sol | observé / diagnostiqué | 5D-C1 | **aide sol**, planches, table RU |
| `climat` | 24 | 0 | donnée climatique externe | externe | 5D-C2 / 5D-E | aucune |
| `etat_sanitaire` | 21 | 1 | observation sanitaire (agents sourcés, C3) + diagnostic sanitaire | observé / diagnostiqué | 5D-D2 / D3 | classeur : remarque libre ; « Douglas sec » (état candidat) |
| `pression_gibier` | 19 | 1 | observation de dégâts / abroutissement (et pression pastorale, DA-18) | observé | 5D-D2 | classeur : remarque libre (r3) |
| `materiel_vegetal` | 9 | 3 | plants, provenances (réalisation, programme) ; cultivar du peuplement en place (C4) | réalisation / déclaré | lot programme / 5D-D2 | aucune |
| `eau_hydromorphie` | 8 | 0 | taches (estimées) → diagnostic hydromorphie ; bilan des circulations latérales (preuve) | observé / diagnostiqué | 5D-C1 / C2 / C3 | **aide sol, planches, fiche station** |
| `topographie` | 8 | 0 | variables stationnelles (géomorphologie multi-échelle, pente au point, situation sur le versant, profil en long, courbes de niveau, confinement, exposition, altitude) | observé / mesuré | 5D-C2 | **fiche station** |
| `saison` | 8 | 6 | programme (période d'intervention) | programmation | lot programme | aide sol : « période d'exploitation » comme thème de diagnostic |
| `surface_unite` | 8 | 0 | géométrie (UG, trouées, îlots) | mesuré / calculé | 5D-D1 / 5D-F | aucune |
| `flore_indicatrice` | 3 | 0 | relevé + diagnostic floristique (corpus à constituer) | observé / diagnostiqué | 5D-B | fiche station (tableau vierge N°, nom, ab/do) |

Besoins hors des 27 dimensions (révision 2, § 11.4) : N1 accroissement, N2 contexte d'itinéraire, N3 cépée, N4 risque
incendie, N5 protection / érosion, N6 taux de reprise, N7 état d'élagage, N8 houppier, N9 économie. **L'inventaire 632
n'est pas modifié** : ces besoins s'y trouvent absorbés par d'autres dimensions ou n'y figurent pas ; leur ajout
éventuel au vocabulaire des dimensions est une décision (D-25).

Transversal : **itinéraire + phase + contexte** (diagnostic sylvicole) conditionne les 632 relevés.

Lecture : 611 relevés non évaluables sur les Combes ne sont pas un défaut ; ils mesurent le manque. Les leviers
principaux sont le **stade / structure**, la **qualité**, la **régénération**, la **surface terrière** et le **Dg**
(conventions de classes, décision 4C ouverte), puis la **station**. Les fiches de la révision 2 alimentent surtout
`topographie`, `eau_hydromorphie`, `sol`, `couvert_eclairement` et `exploitation_desserte`, qui pèsent peu en nombre
de relevés mais conditionnent le diagnostic stationnel.

---

## 16. Roadmap révisée (proposition, rien n'est lancé)

### 16.1 Ordre proposé et justification

1. **5D-D1 en premier — retenu.** Versions et successions d'UG, lecture « à la date T » et **cadre commun de visite**
   (lieu, date, auteur, n° de relevé, fiche et version). Justification : toutes les observations des lots B2, C1,
   C2 et D2 se rattachent à une **version d'UG en vigueur à la date d'observation** ; si D1 venait après, il faudrait
   ré-attacher des observations déjà saisies, ce que le patron P1 interdit. D1 ne dépend d'aucun corpus externe, ni de
   TAXREF, ni d'un catalogue. Seule condition : la liste des motifs de subdivision (D-8), qui peut démarrer avec un
   motif « autre » + texte.
2. **Lots documentaires en parallèle** (aucun objet en base) : **5D-B0** (corpus flore, obligatoire) et **5D-C0**
   (verrouillage éventuel des fiches et documents de terrain fournis, D-20).
3. **5D-C1** (sol) et **5D-C2** (variables stationnelles) : leurs sources de terrain existent désormais ; ils ne
   dépendent ni de la flore ni des références.
4. **5D-D2** (observations de placette, d'unité, d'arbre ; cépée ; élagage ; houppier ; reprise) : dépend de D1 et
   des vocabulaires sourcés (D-9).
5. **5D-A3 scindé.** La V1 plaçait A3 avant B alors qu'il dépendait de TAXREF et d'objets non stabilisés. Révision 2 :
   - **5D-A3a** — schéma des références techniques **documentaires** : référence, citation, itinéraire, phase,
     contexte (N2) et dimensions **déclarées par code**, portée d'essence **telle qu'écrite** (sans lien vers une
     essence canonique). Dépend seulement des décisions DA-02, DA-09, DA-12, DA-17, DA-20 (§ 17). Indépendant de
     TAXREF, de la flore, du sol et de la station ; peut se faire à tout moment après ces décisions.
   - **5D-A3b** — rattachement des références aux **essences canoniques** et aux **objets évaluables** : intégré à
     5D-E, puisqu'il dépend de B1, C3 et D3.
6. **5D-B1 → B2 → B3** : après B0 et les décisions D-1 à D-4 et D-7.
7. **5D-C3** (diagnostic stationnel) : après C1, C2 et un catalogue (D-5) ; B3 est une **preuve facultative** (un
   diagnostic sans flore est valide avec le manque « flore non disponible »).
8. **5D-D3** (diagnostics de peuplement et sylvicole) : après D2, A3a et les décisions 4C (D-10).
9. **5D-E** (aptitude, A3b, évaluabilité) puis **5D-F** (saisie mobile).

Absence de cycle : A3a ne dépend ni de B, ni de C, ni de D ; B ne dépend pas de A3 ; C1 / C2 ne dépendent pas de B
(la partie floristique de la fiche station est un relevé B2 rattaché à la même visite, pas un champ de C2) ; C3 cite
B3 sans en dépendre ; D3 cite A3a ; E dépend de tous et rien ne dépend de E sauf F et les lots de décision.

### 16.2 Tableau des lots

| Lot | Contenu | Prérequis | Sortie testable |
| --- | --- | --- | --- |
| **5D-ARCH** | ce document (rév. 3) | — | relecture |
| **5D-D1** | versions et successions d'UG ; lecture « à la date T » ; cadre de visite | D-8 | subdivision fictive en test, historique intact ; aucune donnée Combes |
| **5D-B0** | corpus flore : référentiel taxonomique (version), flore forestière, valeurs écologiques — documents verrouillés, aucune valeur | D-1 à D-4 | lots documentaires (comme 5D-A1) |
| **5D-C0** | documents de terrain : fiche station, aide sol, planches, table RU (si D-20 = verrouiller) | D-20 | lot documentaire `user_supplied` |
| **5D-C1** | profil de sol (rubriques de l'aide, horizons si retenus) ; RU calculée si méthode retenue | D1 ; D-6, D-19 | profils synthétiques ; RU NOT_COMPUTABLE sans méthode |
| **5D-C2** | variables stationnelles de la fiche (P8) ; données externes (MNT, géologie, climat) avec provenance | D1 ; D-16, D-17, D-18 | relevés synthétiques, « indéterminé » et cases libres testés |
| **5D-D2** | observations de placette, d'unité, d'arbre (régénération, sanitaire, dégâts, bois mort, couvert, stade, structure, cépée, élagage, houppier, reprise) ; (r3) lecture relascopique, reprise humaine d'une remarque liée à sa source | D1 ; D-9, D-21, D-22, D-24 | relevés synthétiques incomplets ; reprise d'une remarque synthétique sans modification de la remarque |
| **5D-A3a** | références techniques documentaires (sans essence canonique) | DA-02, DA-09, DA-12, DA-17, DA-20 | migration proposée puis validée |
| **5D-B1** | référentiel taxonomique versionné (couche A) | 5D-B0 ; D-1, D-3 | chargement, synonymie, contrôles |
| **5D-B2** | relevé botanique (couche B), rattaché à la visite | B1 ; D1 ; D-7 | relevés synthétiques, incomplets, incertains |
| **5D-B3** | valeurs écologiques sourcées (C) + diagnostic floristique (D) | sources C ; D-4 | cortège, contradictions, « non concluant » |
| **5D-C3** | diagnostic stationnel (catalogue versionné) | C1, C2 ; D-5 | « non déterminable » testé |
| **5D-D3** | diagnostics de peuplement et sylvicole (itinéraire + phase + contexte) ; décisions 4C ; (r3) surface de référence de strate par nature et source ; granularité d'exclusion | D2, A3a ; D-10a à D-10f, D-26 à D-28, D-32 | évaluabilité 5D-A recalculée ; NOT_COMPUTABLE conservés tant que les conventions manquent |
| **5D-E** | aptitude essence × station (sources) ; A3b ; évaluabilité | B1, C3, D3 (B3 facultatif) | matrice d'évaluabilité, aucune aptitude inventée |
| **5D-F** | saisie mobile, hors ligne, synchronisation, enveloppe unifiée | D1, B2, C1, C2, D2 | |
| plus tard | objectifs, recommandations, scénarios (dont données économiques N9), comparaison, choix, programme, PSG, suivi | 5D-E | |

### 16.3 Matrice de dépendances

| Objet / lot | Dépend de | Indépendant de | Source nécessaire | Décision humaine nécessaire |
| --- | --- | --- | --- | --- |
| 5D-D1 versions d'UG, cadre de visite | modèle existant (`core.management_unit`, P1, P7) | flore, sol, station, références, TAXREF | aucune (PSG Combes seulement comme exemple) | D-8 |
| 5D-B0 corpus flore (documentaire) | — | tous les lots de schéma | référentiel taxonomique, flore forestière, valeurs écologiques | D-1, D-2, D-4 |
| 5D-C0 documents de terrain (documentaire) | — | tous les lots de schéma | les 4 documents fournis | D-20 |
| 5D-C1 sol | D1 | B, A3, D2 | aide sol, planches ; référentiel pédologique ; méthode RU | D-6, D-19 |
| 5D-C2 variables stationnelles | D1 | B, A3, C1 | fiche station ; MNT, géologie, climat (externes) | D-16, D-17, D-18 |
| 5D-D2 observations de peuplement | D1 | B, C, A3 | vocabulaires sourcés (stade, structure, agents sanitaires, qualité) ; méthode relascopique si reprise (r3) | D-9, D-21, D-22, D-24 ; D-29 pour les libellés |
| 5D-A3a références documentaires | inventaire 5D-A (existant) | B, C, D, TAXREF | guides déjà verrouillés | DA-02, DA-09, DA-12, DA-17, DA-20 ; D-25 |
| 5D-B1 taxonomie | B0 | C, D, A3 | référentiel taxonomique versionné | D-1, D-3 |
| 5D-B2 relevé botanique | B1, D1 | C, A3 | méthode de relevé | D-7 |
| 5D-B3 valeurs écologiques, diagnostic floristique | B2 | C, D, A3 | sources de valeurs écologiques | D-4 |
| 5D-C3 diagnostic stationnel | C1, C2 (B3 facultatif) | A3, D | catalogue(s) de stations | D-5 |
| 5D-D3 diagnostics peuplement / sylvicole | D2, A3a | B, C | tarifs, définitions Hdom, courbes de croissance (pour N2) ; protocole écrit de l'inventaire Combes (r3) | D-10a à D-10f, D-23, D-26 à D-28, D-30 à D-32 |
| 5D-E aptitude, A3b, évaluabilité | B1, C3, D3 (B3 facultatif) | — | sources d'aptitude | D-3, D-5, D-12 |
| 5D-F saisie mobile | D1, B2, C1, C2, D2 | E | — | D-16 (coordonnées) |
| lots de décision (objectifs, scénarios, programme, PSG) | E | — | données économiques déclarées (N9) | à définir le moment venu |

### 16.4 Impact de la révision 3 sur 5D-D1, 5D-D2 et 5D-D3

**L'ordre D1 → D2 → D3 reste correct ; il n'est pas modifié.** Le document n'apporte aucune dépendance nouvelle entre
lots. Il précise le contenu de chacun :

| Lot | Ce que `ANALYSE_FICHE_INVENTAIRE.md` change | Ce qu'il ne change pas |
| --- | --- | --- |
| **5D-D1** (versions, successions, rattachement temporel) | Un rattachement de placette vise une **version d'UG à la date d'observation** (2024 pour les Combes), via le patron P2 existant. Une subdivision ne réécrit pas un rattachement : elle en crée un nouveau, qui cite l'ancien. Les quatre statuts couvrent les cas du document : explicite, candidat, ambigu, absent. Une **strate n'est pas une UG** : la correspondance feuille → type du PSG reste une hypothèse de niveau `declared_stand` | prérequis (D-8) ; aucun objet nouveau ; aucun rattachement Combes ne change |
| **5D-D2** (observations et mesures de peuplement) | Trois besoins précisés : **lecture relascopique** (mesure distincte du G/ha calculé) ; **reprise humaine d'une remarque historique**, liée à la remarque source ; observations de régénération, sanitaire, couvert et gibier, aujourd'hui seulement dans les remarques. Le patron P9 est à reprendre pour les observations saisies | aucune extraction automatique ; vocabulaires toujours à sourcer (D-9) ; grandeur mesurée (D-24) |
| **5D-D3** (calculs et diagnostics) | Les NOT_COMPUTABLE sont confirmés et leurs motifs restent explicites. Les décisions 4C sont détaillées (D-10a à D-10f). Restent à traiter : la **surface de référence de strate** (classeur, PSG, SIG : trois natures) ; l'**affichage de l'erreur-type** sous hypothèse SRS (D-32) ; la **granularité d'exclusion** (D-28) | aucun calcul rendu possible ; aucune convention choisie ; les comparaisons historiques restent des contrôles |

---

## 17. Décisions humaines ouvertes (révisées)

Aucune n'est tranchée ici.

| Code | Décision | Pourquoi elle bloque | Révisions 2 et 3 |
| --- | --- | --- | --- |
| D-1 | **Version de TAXREF** (et règle de mise à jour) | identifiants de la couche A | inchangée, OUVERTE |
| D-2 | **Source(s) de flore forestière** (identification, liste, territoire) | couches A et B | inchangée, OUVERTE |
| D-3 | **Articulation `ref.species` ↔ référentiel de flore** | éviter un doublon de taxons | inchangée, OUVERTE |
| D-4 | **Source(s) des valeurs écologiques / groupes indicateurs**, et règle d'affichage si deux sources divergent | couche C | inchangée, OUVERTE |
| D-5 | **Catalogue(s) de stations** de référence (et catalogues 2004 et 2021 de l'annexe 7 du SRGS) | diagnostic stationnel, règles BLOCKED | inchangée, OUVERTE ; la fiche station n'est pas un catalogue |
| D-6 | **Référentiel pédologique** et **méthode de réserve utile** | diagnostic sol | OUVERTE ; la table par texture (FallbackPDF) est une méthode **candidate** de portée départementale, non retenue |
| D-7 | **Méthode de relevé floristique** : échelle d'abondance-dominance, surface, strates | couche B | OUVERTE ; précisée : la fiche dit « ab/do » sans écrire l'échelle, et n'a ni strate ni surface |
| D-8 | **Motifs de subdivision** d'UG et règle de rattachement des observations antérieures | 5D-D1 | OUVERTE ; r3 : le document confirme que le rattachement des placettes est une hypothèse (aucune fiche ne nomme une UG) ; la règle de rattachement à une version d'UG (§ 6.3.5) fait partie de D-8 |
| D-9 | **Vocabulaires** de stade, structure, régime, traitement | observations d'unité | OUVERTE ; préciser aussi les catégories de grosseur par source (C1) ; r3 : le nom de feuille du classeur (« Futaie adulte de chêne »…) n'est **pas** une observation de stade ou de structure |
| D-10 | Décisions 4C encore ouvertes, **détaillées en révision 3** | G, Dg, Hdom, V | OUVERTE ; détaillée ci-dessous (D-10a à D-10f) |
| D-10a | **Convention des classes** de chaque schéma (`COMBES_GRID_10`, `COMBES_GRID_5`) : étiquette = centre ou borne, bornes de chaque classe | G, Dg, Dm, part en G | **r3** : deux séries réellement utilisées ; rien n'est choisi |
| D-10b | **Hauteur de mesure du diamètre** (« 1,30 m probable » selon le document : hypothèse) | toute convention | **r3** : inconnue |
| D-10c | **Seuil minimal d'inventaire** : attribut explicite du protocole ou première borne de la convention ; effet du changement de seuil en cours de campagne (10 → 5) | comparabilité entre placettes | **r3** : nouveau détail |
| D-10d | **Correction de pente** voulue, et **lecture de la cellule de pente sans libellé** comme pourcentage | surfaces de 8 placettes (`PLOT_AREA_UNDETERMINED`) | **r3** : la formule historique du classeur n'est **pas** une méthode retenue |
| D-10e | **Campagne de hauteurs et définition de Hdom** | Hdom (`NO_HEIGHT_DATA`) | **r3** : aucune hauteur dans le classeur |
| D-10f | **Tarif de cubage** (source, unité m³ ou stère) | volume (`NO_ACTIVE_TARIFF`) | **r3** : aucun tarif choisi |
| D-11 | DA-02 statut des valeurs CNPF | 5D-A3a | inchangée, OUVERTE |
| D-12 | DA-09 territoires hors référentiel | 5D-A3a, aptitude | inchangée, OUVERTE |
| D-13 | DA-12 choix du chêne | 5D-A3a | inchangée, OUVERTE |
| D-14 | DA-17 / DA-20 contextes méditerranéens A / B | 5D-A3a | inchangée, OUVERTE |
| D-15 | ~~Fourniture des documents absents~~ | — | **RETIRÉE** : fiche station, aide sol et planches fournies en révision 2 ; `ANALYSE_FICHE_INVENTAIRE.md` fourni et étudié en révision 3 (§ 0.5, § 6.3) |
| D-16 | **Système de coordonnées et méthode** des « x= », « y= » de la fiche station ; statut de la « CARTE » citée | une position non déclarée ne peut pas devenir une géométrie | **NOUVELLE** (fiche station) |
| D-17 | **Vocabulaire du « Confinement » et unité de l'« Exposition »** (cases libres sur la fiche) | saisie structurée de C2 | **NOUVELLE** (fiche station) |
| D-18 | **Nature du « Bilan des circulations latérales »** (− / 0 / +) : observation-appréciation (proposée) ou composante du diagnostic hydrique | classement C2 / C3 | **NOUVELLE** (fiche station) |
| D-19 | **Triangle de texture de référence** (et version) pour les classes de texture | C1 ; toute méthode RU par classe de texture | **NOUVELLE** (table RU : triangle de l'Aisne, JAMAGNE) |
| D-20 | **Verrouiller ou non les documents de terrain fournis** (scans sans auteur ni date pour la fiche station ; aide sol sans métadonnées ; table RU et planches avec auteurs écrits) comme lot documentaire `user_supplied` (5D-C0) | provenance des vocabulaires de fiche (P8) | **NOUVELLE** |
| D-21 | **Rubriques interprétatives de l'aide sol** (macrofaune, aération, litière) : à relever comme observations, ou seulement comme thèmes de commentaire | périmètre de C1 | **NOUVELLE** (aide sol) |
| D-22 | **Niveau cépée / souche** (taillis) : objet intermédiaire entre arbre et placette, ou attribut de l'arbre | D2 ; taillis (N3) | **NOUVELLE** (guides châtaignier, hêtre, robiniers, chêne rouge) |
| D-23 | **Contexte d'itinéraire** (N2) : modélisation des critères et besoin de courbes de croissance sourcées pour la hauteur dominante à un âge de référence | D3, A3a | **NOUVELLE** (guides chênes blancs, hêtre, mélèzes, pin sylvestre, peuplier, robiniers) |
| D-24 | **Grandeur mesurée** au protocole (diamètre / circonférence) et règle de conversion | D2 ; peuplier, châtaignier | NOUVELLE en r2 (guides) ; OUVERTE ; r3 : pour les Combes, l'instrument et la grandeur relevée ne sont pas écrits. Les classes sont présentées comme des diamètres, ce qui ne dit pas comment ils ont été mesurés |
| D-25 | **Ajouter ou non** les besoins N1–N9 au vocabulaire des dimensions des références (sans modifier les 632 relevés existants) | A3a, lots 5D-A suivants | **NOUVELLE** (contrôle de généralité) |
| D-26 | **Sens de « Perte de surface »**. La décision D2 de l'étape 4 (2026-10-03) a fixé la sémantique de calcul `retained_fraction` ; aucun protocole écrit ne la confirme. La maintenir comme décision de calcul, ou la rouvrir jusqu'au protocole ? | surface de 6 placettes partielles | **NOUVELLE** (r3) ; rien n'est changé d'ici là |
| D-27 | **Surfaces de placette atypiques** (0,12 / 0,11 / 0,105 ha, 11 placettes ; 0,05 ha sans remarque, n° 20 ; 0,025 ha) : origine ; utilisation telle quelle (situation actuelle, avec constat) ou exclusion motivée | N/ha de ces placettes et des strates | **NOUVELLE** (r3) |
| D-28 | **Placettes douteuses** : 2 placettes Taillis « A changer » sans date ni n° (réelles ou modèle ?) ; n° 65 « résultats à déduire ». Inclusion, exclusion (`plot_calculation_decision`, aucune prise) ou exclusion partielle (granularité à décider) | N/ha, composition | **NOUVELLE** (r3) |
| D-29 | **Libellés** : sens de « Merisier BE / BO » ; « BOULOT » ; « Douglas sec » compté ou non en « Doulgas » (n° 22) ; « Aulne » hors du référentiel provisoire. Confirmation des interprétations candidates (fautes de frappe) | composition par essence canonique (`NO_CONFIRMED_SPECIES_INTERPRETATION`) | **NOUVELLE** (r3) ; aucun libellé résolu |
| D-30 | **Correspondance feuille → type du PSG** (Aulnaie → T12 ; Robinier → T8 ou T9) et **rattachements** : 15 placettes ambiguës sur H 4 (parcelles 1 ou 2) ; n° 74 sur H 40 ; 4 placettes sans parcelle | rattachement aux parcelles et UG ; comparaison au PSG (`SUBJECT_UNCONFIRMED`) | **NOUVELLE** (r3) ; aucun rattachement confirmé |
| D-31 | **Valeurs historiques anomales** : origine des soustractions codées en dur (Jeune futaie douglas, O41–O49) et des cellules saisies à la main ; elles restent des valeurs historiques | comparaison historique seulement | **NOUVELLE** (r3) ; aucun effet sur les calculs |
| D-32 | **Erreur-type** publiée sous l'hypothèse d'un sondage aléatoire simple alors que le plan des placettes est inconnu : l'afficher comme hypothèse, ou la masquer jusqu'au plan | lecture des résultats | **NOUVELLE** (r3) |
| D-33 | **Référentiel humus** : typologie de référence des formes d'humus forestières (et version), niveau simplifié MULL / MODER / MOR / AMPHI, référentiel de correspondance | C1 (`humus_as_written`) ; C2 (normalisation et interprétation de l'humus) | **ARBITRÉE** le 2026-10-07 (5D-C2) : typologie des formes d'humus forestières du Référentiel pédologique 2008 (PRIMARY_FRENCH_FOREST_HUMUS_REFERENCE) ; Humusica 2018 en correspondance secondaire, sans équivalence automatique ; voir `5D_C2A_PEDO_FOUNDATION_IMPLEMENTATION.md` § B |

Restent explicitement **non résolus** (consigne) : TAXREF, sources de flore, articulation `ref.species`, valeurs
écologiques, catalogues de stations, référentiel pédologique, méthode floristique, DA-02, DA-09, DA-12, DA-17, DA-20.
Révision 3, inventaire : hauteur de mesure du diamètre, convention des classes, seuil minimal, pente et correction de
pente, sens de « Perte de surface », surfaces atypiques, rattachements ambigus, Merisier BE / BO, BOULOT, « Douglas
sec », soustractions codées en dur, correspondance feuille → type du PSG, Hdom, tarif de cubage : **tous ouverts**.

---

## 18. Contrôles de qualité de cette passe (révisions 2 et 3)

| Contrôle | Résultat |
| --- | --- |
| Migration, table, code, API, interface créés | aucun |
| Règle créée, règle ACTIVE | aucune |
| Donnée Combes modifiée ou ajoutée | aucune ; les données existantes sont uniquement relues et documentées |
| Inventaire 632 modifié | non (comptes de rattachement lus seulement) |
| Lot 5D-A créé à partir des 16 guides | aucun ; aucune valeur transcrite ; aucune valeur d'essence généralisée |
| Taxon, groupe indicateur, coefficient, valeur écologique ajoutés | aucun ; aucune espèce n'est nommée dans les fiches |
| Station inventée | aucune ; la fiche station ne contient aucune clé de détermination |
| Valeur de la table RU ou des planches reprise | aucune |
| Recommandation transformée en obligation | aucune ; formulations « obligatoire », « impératif » des guides gardées techniques (§ 10) |
| Provenance des documents fournis | métadonnées présentes seulement ; aucune URL ; ce qui n'est pas écrit est déclaré absent |
| `ANALYSE_FICHE_INVENTAIRE.md` | r2 : déclaré absent ; **r3 : fourni, lu intégralement, étudié** (§ 0.5, § 6.3) |
| (r3) Hypothèse du document transformée en convention | aucune : hauteur de mesure, centre / borne, seuil, pente, sens de « Perte de surface » restent ouverts |
| (r3) Formule de surface du classeur reprise comme méthode | non : valeur historique seulement (§ 6.3.4) |
| (r3) Remarque convertie en observation | aucune |
| (r3) Libellé d'essence résolu, rattachement confirmé | aucun |
| (r3) Données Combes, 632 références 5D-A, migrations, code, règles, données botaniques | inchangées ; aucune créée |
| Propositions V1 supprimées | aucune ; chacune a un statut (§ 0.4) |
| Validation d'un modèle SQL | aucune : architecture métier seulement |
