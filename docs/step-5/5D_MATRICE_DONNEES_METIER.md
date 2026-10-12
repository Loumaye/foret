# 5D-ARCH — Matrice des données métier

Date : 2026-10-05. Complète `5D_ARCHITECTURE_METIER_FORESTIERE.md`. **Aucune table, aucune valeur.** Les objets futurs
sont des noms de travail.

**5D-ARCH révision 2 — architecture confrontée aux documents de terrain sol / station / inventaire.** Ce n'est pas la
validation d'un modèle SQL. Source de terrain (colonne **Src** dans les sections 4 et 6 ; ailleurs, notée après
l'état de l'existant) : FS = fiche « RELEVE DES VARIABLES STATIONNELLES » ; AS = « Aide_releve_pedologique » ; PL = planches d'estimation des pourcentages (« ANNEXE 3 ») ;
RU = table de réserve utile par texture (`FallbackPDF.pdf`) ; CL = classeur d'inventaire Combes (structure) ;
G = 16 guides CNPF (contrôle de généralité, § 11.4 du document maître) ; **AFI** = `ANALYSE_FICHE_INVENTAIRE.md`
(analyse du classeur Combes, révision 3) ; — = aucune source de terrain (proposition V1 gardée). Les lignes marquées
**(r2)** sont nouvelles ou corrigées en révision 2 ; **(r3)** en révision 3.

**5D-ARCH révision 3 — architecture inventaire confrontée à ANALYSE_FICHE_INVENTAIRE.md.** Seules la section 2 (peuplement : ligne corrigée et nouvelle section 2.1) et la section 9
(décisions) changent. AFI distingue les faits constatés des conventions déduites ; la matrice garde cette distinction
(nature **HYP** = hypothèse de protocole ou de lecture, jamais une valeur par défaut).

Légende des colonnes :

- **Type** : quantité (unité), catégorie (vocabulaire sourcé), booléen, date, texte, géométrie, référence (lien).
- **Niveau** : arbre, placette (ou point, profil, relevé), horizon, strate, unité (version d'UG), propriété, référentiel.
- **Nature** : DÉCL (déclaré dans un document), OBS (observé), MES (mesuré), CALC (calculé), DIAG (diagnostiqué),
  EXT (donnée externe : carte, MNT, climat), RÉF (référence technique ou référentiel sourcé), RÈG (règle),
  DÉC (objectif ou décision), PROG (programmation), RÉAL (réalisation).
- **Temporalité** : D = datée (chaque relevé coexiste avec les précédents) ; V = versionnée (période de validité) ;
  F = figée à la publication (PSG).
- **Provenance** : minimum exigé en plus de l'enveloppe commune (auteur, dates, lieu, méthode, nature) :
  P = protocole versionné ; S = source documentaire (document, page, extrait, version) ; M = méthode de calcul
  versionnée et empreinte d'entrée ; R = référentiel et version ; H = auteur humain responsable de la décision.
- **Existant** : EXISTE, PARTIEL, À ÉTENDRE, ABSENT (voir l'audit, § 1 du document maître).
- Natures ajoutées en révision 2 : **OBS-A** (observé – appréciation de terrain sur une échelle de fiche) ; **EST**
  (estimé visuellement avec une méthode citée, p. ex. une planche).

## 1. Foncier, unités, temporalité

| Donnée | Type | Niveau | Nature | Objet futur | Temp. | Prov. | Lot | Existant |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Propriété, période du PSG | texte, dates | propriété | DÉCL | `core.property` | V | S | — | EXISTE |
| Parcelle cadastrale, géométrie | référence, géométrie | parcelle | DÉCL / EXT | `core.cadastral_parcel` | V | S | — | EXISTE |
| Parcelle forestière | référence, géométrie | parcelle | DÉCL | `core.forest_parcel` | V | S | — | EXISTE |
| Unité de gestion | référence | unité | DÉC | `core.management_unit` | — | H | 5D-D1 | PARTIEL |
| Version d'unité (géométrie, surface, code, période) | géométrie, dates | unité | DÉC | version d'UG | V | H | 5D-D1 | ABSENT |
| Succession (subdivision, fusion, rectification), motif, auteur | référence, catégorie | unité | DÉC | succession d'UG | D | H, S | 5D-D1 | ABSENT |
| Justification d'une subdivision | référence | unité | DIAG (cité) | lien succession → diagnostic | D | — | 5D-D1 | ABSENT |
| Instantané du PSG (versions citées) | référence | propriété | — | PSG figé | F | M | lot PSG | ABSENT |

## 2. Peuplement

| Donnée | Type | Niveau | Nature | Objet futur | Temp. | Prov. | Lot | Existant |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Identité du relevé, date, observateur | texte, date | placette | OBS | `inv.plot_revision` / visite | D | P | 5D-D / 5D-F | EXISTE (inventaire) |
| Méthode d'inventaire | référence | campagne | — | `ref.inventory_protocol_version` | V | R | — | EXISTE |
| **(r3)** Rayon et surface de placette saisis | quantité | placette | **DÉCL** (paramètre saisi ; corrigé : MES en r2) | `inv.plot_revision` | D | P | — | EXISTE — AFI |
| **(r3)** Pente saisie | quantité | placette | MES supposé ; lecture « % » = **HYP** (cellule sans libellé) | `inv.plot_revision.slope_pct_entered` | D | P | 4C (D-10d) | EXISTE — AFI |
| Position (point, transect) | géométrie | placette | MES | `inv.plot_revision.geom` | D | P | 5D-F | PARTIEL (point seul) |
| Essence (libellé tel qu'écrit) | texte | arbre / colonne | OBS | `inv.species_label` | D | P | — | EXISTE |
| Essence canonique | référence | — | RÉF | interprétation → référentiel taxonomique | V | R, H | 5D-A3 / 5D-B1 | PARTIEL |
| Effectif par classe de diamètre | quantité | placette | MES | `inv.tally` | D | P | — | EXISTE |
| Diamètre individuel, hauteur de mesure | quantité (cm, m) | arbre | MES | `inv.tree_measurement` | D | P | — | EXISTE |
| **(r2)** Grandeur mesurée (diamètre ou circonférence à 1,30 m) ; circonférence individuelle | catégorie (protocole) ; quantité (cm) | protocole ; arbre | MES | version de protocole + mesure arbre ; conversion = CALC | D | P | 5D-D2 (D-24) | ABSENT (diamètre seulement) — G |
| **(r2)** Cépée : nombre de brins, souche rejetante | quantité, booléen | cépée (entre arbre et placette) | MES / OBS | niveau cépée (D-22) | D | P | 5D-D2 | ABSENT — G |
| **(r2)** Origine de la tige (franc-pied, rejet, drageon) | catégorie (sourcée) | arbre | OBS | mesure arbre | D | P, R | 5D-D2 | ABSENT — G |
| **(r2)** Hauteur élaguée ; arbre élagué | quantité (m), booléen | arbre | MES | mesure arbre | D | P | 5D-D2 | ABSENT — G |
| **(r2)** Hauteur de base du houppier ; proportion de houppier vivant | quantité (m) ; quantité (%) | arbre | MES ; CALC | mesure arbre ; calcul | D | P ; M | 5D-D2 / D3 | ABSENT — G |
| **(r2)** Cultivar, clone, hybride, provenance du peuplement en place | texte tel qu'écrit, référence | unité / arbre | DÉCL / OBS | attribut de peuplement | D | S ou P | 5D-D2 | ABSENT — G |
| Hauteur totale | quantité (m) | arbre | MES | `inv.tree_measurement` | D | P | 5D-D | EXISTE (aucune donnée Combes) |
| Âge connu / estimé / déclaré | quantité (an) | arbre / unité | DÉCL / MES / DIAG | observation d'âge (trois natures) | D | S ou P | 5D-D2 | ABSENT |
| Composition (parts par essence) | quantité (%) | placette / unité | CALC | `computation_result` (`share_n`, `share_g`) | D | M | — | EXISTE |
| Structure, stade de développement, origine, régime, traitement | catégorie (termes sourcés) | unité / strate | OBS puis DIAG | observation d'unité + `corpus.term` | D | R | 5D-D2 | ABSENT |
| N/ha | quantité | placette → unité | CALC | `computation_result` (`n_ha`) | D | M | — | EXISTE |
| G, G/ha | quantité | arbre → unité | CALC | `computation_result` (`g_ha`) | D | M | 5D-D3 (conventions) | EXISTE (NOT_COMPUTABLE Combes) |
| Dg, Dm | quantité | unité | CALC | `computation_result` (`dg`, `dm`) | D | M | 5D-D3 | EXISTE (NOT_COMPUTABLE Combes) |
| Hdom, hauteur moyenne | quantité | unité | CALC | `computation_result` (`hdom`, `hm`) + `ref.hdom_definition` | D | M | 5D-D3 | EXISTE (aucune hauteur) |
| Volume, capital | quantité **avec unité (m³ ou stère, sans conversion non sourcée) (r2)** | unité | CALC | `computation_result` (`v_ha`) + tarif | D | M, S | 5D-D3 | EXISTE (aucun tarif ; pas d'unité stère) — G |
| Accroissement (diamètre, circonférence, hauteur, volume) | quantité | arbre / unité | CALC (inter-mesures) ou MES (cernes) | calcul inter-inventaires | D | M | 5D-D3 | ABSENT — G (N1) |
| **(r2)** Contexte d'itinéraire (critères tels qu'écrits : station, Hdom à âge de référence, origine, produit, cultivar) | référence, catégorie | unité | DIAG | diagnostic sylvicole (contexte) | D | H, S | 5D-D3 / A3a (D-23) | ABSENT — G (N2) |
| **(r2)** Taux de reprise des plants | quantité (%) | unité (plantation) | MES | observation de suivi citant la réalisation | D | P | 5D-D2 / lot suivi | ABSENT — G (N6) |
| Qualité, forme, vigueur | catégorie | arbre | OBS / MES | `tree_measurement.quality_as_written` puis vocabulaire sourcé | D | P, R | 5D-D2 | PARTIEL (tel qu'écrit) |
| Arbres d'avenir (désignation) | booléen | arbre | DÉC (désignation) | désignation d'arbre | D | H | 5D-D2 | ABSENT |
| Densité d'arbres d'avenir | quantité | unité | CALC | calcul | D | M | 5D-D3 | ABSENT |
| Régénération (présence, semis/ha par classe de hauteur, essences, abroutissement) | quantité, catégorie | placette | OBS / MES | observation de régénération | D | P | 5D-D2 | ABSENT |
| Sous-étage | catégorie | placette | OBS | observation de placette | D | P | 5D-D2 | ABSENT |
| Mortalité, arbres morts sur pied | quantité | arbre / placette | MES | `computation_result.stem_state` (`dead_standing`) | D | P | 5D-D2 | PARTIEL |
| Bois mort au sol | quantité | placette | MES | observation de bois mort | D | P | 5D-D2 | ABSENT |
| Concurrence, couvert, trouées, hétérogénéité | catégorie, quantité | placette / unité | OBS | observation de placette / d'unité | D | P | 5D-D2 | ABSENT |
| **(r2)** Éclairement direct au sol (> 80 %, 20 à 80 %, < 20 %, nul) | catégorie (4 classes de fiche) | point | OBS (estimation en classes) | **une** observation citée par station et peuplement | D | P | 5D-C2 | ABSENT — FS |
| **(r2)** Remarque libre de la fiche d'inventaire | texte tel qu'écrit | placette | OBS | `inv.plot_revision.remark_as_written` ; aucune extraction automatique vers des champs | D | P | — | EXISTE — CL |
| Stabilité (élancement H/D, houppier) | quantité | arbre → unité | CALC (si H et D mesurés) | calcul | D | M | 5D-D3 | ABSENT |
| Diagnostic de peuplement (surdensité, capital, qualité, régénération) | catégorie, texte | unité | DIAG | diagnostic | D | H, M | 5D-D3 | ABSENT |
| Position dans un itinéraire (itinéraire + phase) | référence | unité | DIAG | diagnostic sylvicole | D | H, S | 5D-D3 | ABSENT |
| Description déclarée (PSG antérieur) | texte, quantité | unité / type | DÉCL | `core.declared_stand_*` | F | S | — | EXISTE |

### 2.1 Champs du classeur d'inventaire Combes (révision 3, AFI)

Natures : MES (mesuré), OBS (observé), DÉCL (déclaré), CALC (calcul rejoué par le moteur), **CALC-H** (calcul
historique du tableur), **HYP** (hypothèse de protocole ou de lecture). Existant : EXISTE / PARTIEL / ABSENT /
À ÉTENDRE. Détail et justification : document maître § 6.3.

| Donnée (AFI) | Nature | Niveau | Objet existant ou futur | Existant | Lot | Décision |
| --- | --- | --- | --- | --- | --- | --- |
| Campagne (2024, 30 mars → 22 septembre, 9 jours) | DÉCL (regroupement) ; dates OBS | campagne | `inv.inventory_campaign`, `inv.field_session` | EXISTE | 5D-D1 (cadre de visite) | — |
| Date (absente sur 4 placettes) | OBS (telle qu'écrite) | placette | `plot_revision.observed_on`, `date_as_written` | EXISTE | — | absente = inconnue |
| N° de fiche (27 absents de la série 1–78 ; 2 placettes sans n°) | DÉCL | placette | `field_sheet_number_as_written` | EXISTE | — | manque documentaire |
| Commune | DÉCL | placette | `commune_as_written` | EXISTE | — | — |
| Section / parcelle cadastrale telle qu'écrite | DÉCL (texte) | placette | `cadastral_ref_as_written` | EXISTE | — | — |
| Rattachement placette → parcelle cadastrale / forestière / UG | **HYP** (`candidate`, `ambiguous`, `unknown` ; `confirmed` = décision humaine) | placette | `inv.assignment_group` / `assignment_target` | EXISTE ; cible « version d'UG » **À ÉTENDRE** | 5D-D1 | D-8, D-30 |
| Remarque (16 non vides) | OBS (texte libre) | placette | `remark_as_written` | EXISTE | — | aucune extraction automatique |
| Reprise structurée d'une remarque (humain, date, provenance, lien vers la remarque source) | OBS ou MES selon le contenu | placette | nouvelle observation citant la révision et la cellule | **À ÉTENDRE** | 5D-D2 | — |
| Strate (nom de feuille) | DÉCL | strate | `inv.stratum.label_as_written` | EXISTE | — | — |
| Correspondance feuille → type du PSG | **HYP** | strate | `assignment_group` niveau `declared_stand` | EXISTE | — | D-30 |
| Surface de strate saisie (9 valeurs) | DÉCL | strate | `historical_value` aujourd'hui ; surface de référence de strate (nature + source : classeur, PSG, SIG) | PARTIEL → **À ÉTENDRE** | 5D-D3 | — |
| Rayon (17,84 m quand écrit) | DÉCL | placette | `radius_m_entered` | EXISTE | — | — |
| Surface saisie (0,1 ; 0,12 / 0,11 / 0,105 ; 0,05 ; 0,025) | DÉCL | placette | `area_entered_ha` + constat `PLOT_AREA_NOT_STANDARD` | EXISTE | — | D-27 |
| Fraction (« Perte de surface » 0,8 / 0,85 / 0,9) | DÉCL ; sémantique = décision de calcul D2 (étape 4), non confirmée par un protocole | placette ; version de protocole | `area_fraction_entered` + `area_fraction_semantics` | EXISTE | — | D-26 |
| Pente | MES supposé ; « % » = **HYP** | placette | `slope_pct_entered` ; protocole `slope_correction = unknown` | EXISTE | 4C | D-10d |
| Surface de placette du classeur (formule rayon augmenté de la pente) | **CALC-H** | placette | `historical_value` `plot_area_ha` | EXISTE | — | jamais reprise comme méthode |
| Essence telle qu'écrite (18 libellés) | OBS | colonne | `inv.species_label`, `inv.plot_column` | EXISTE | — | — |
| Taxon interprété ; état de tige tiré d'un libellé (« Douglas sec ») | **HYP** (`candidate`) ; `confirmed` = décision humaine | libellé | `species_label_interpretation` (aspects `species`, `stem_state`) | EXISTE ; aspect supplémentaire **À ÉTENDRE conditionnel** (Merisier BE / BO) | — | D-29 |
| Classe de diamètre (étiquette 10 → 90 ou 5 → 85) | DÉCL (étiquette) | schéma | `ref.dbh_class` dans `COMBES_GRID_10` / `COMBES_GRID_5` | EXISTE | — | — |
| Signification de la classe (centre / borne), hauteur de mesure | **HYP interdite** tant qu'aucune convention validée | schéma | `ref.dbh_class_convention` (0 ligne) | EXISTE (structure) | 4C | D-10a, D-10b |
| Seuil minimal d'inventaire (10 puis 5 en cours de campagne) | DÉCL implicite (première classe) | version de protocole | deux versions de protocole ; attribut explicite : à décider | PARTIEL | 4C / 5D-D2 | D-10c |
| Comptage par placette × libellé × classe | **MES** | placette | `inv.tally` | EXISTE | — | seule mesure brute |
| G relascopique noté en remarque (2) | OBS (texte) ; reprise = MES (méthode et facteur à déclarer) | placette / point | remarque ; lecture relascopique | PARTIEL → **À ÉTENDRE** | 5D-D2 | — |
| Régénération, sanitaire, couvert, gibier (remarques) | OBS (texte) | placette | remarque ; observations structurées futures | ABSENT (structuré) | 5D-D2 | aucune extraction |
| Totaux, récapitulatifs, extrapolations, taux de sondage | **CALC-H** | placette / strate | `inv.historical_value` (formule, drapeaux) | EXISTE | — | contrôle seulement |
| Densités du PSG | DÉCL | type | `core.declared_stand_value` | EXISTE | — | comparaison seulement |
| N/ha, composition en nombre | CALC | placette → strate | `computation_result` | EXISTE | — | NOT_COMPUTABLE avec motif quand il y a lieu |
| G/ha, Dg, Dm, composition en G | CALC | placette → strate | `computation_result` | EXISTE (NOT_COMPUTABLE `DBH_CLASS_CONVENTION_NOT_VALIDATED`) | 5D-D3 | D-10a, D-10b |
| Hdom, volume | CALC | strate | `computation_result` | EXISTE (NOT_COMPUTABLE `NO_HEIGHT_DATA`, `NO_ACTIVE_TARIFF`) | 5D-D3 | D-10e, D-10f |
| Erreur-type | CALC sous **HYP** de sondage aléatoire simple (méthode déclarée) | strate | `computation_result.uncertainty_*` | EXISTE | 5D-D3 | D-32 |
| Anomalie, avertissement, statut, résolution | constat (P9) | placette / strate / campagne | `inv.import_finding` (108 constats) | EXISTE | 5D-D2 / 5D-F (généralisation) | — |
| Exclusion d'un calcul et justification | décision humaine | placette | `inv.plot_calculation_decision` (aucune) ; exclusion plus fine : à décider | EXISTE (placette entière) | 5D-D3 | D-28 |
| Position et plan des placettes | MES (si fournis) | placette | `position_status` (53 `unknown`) | EXISTE (champ) ; donnée ABSENTE | 5D-F | — |

## 3. Sanitaire et dégâts

| Donnée | Type | Niveau | Nature | Objet futur | Temp. | Prov. | Lot | Existant |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Symptôme, agent supposé, intensité, photo | catégorie (**agents : vocabulaire sourcé (r2)**), quantité | arbre / placette / unité | OBS | observation sanitaire | D | P, R | 5D-D2 | ABSENT — G (C3) |
| Dégâts de gibier (abroutissement, frottis, écorçage) | catégorie, quantité | placette | OBS / MES | observation de dégâts | D | P | 5D-D2 | ABSENT |
| Pression pastorale (DA-18) | catégorie | unité | OBS | observation de dégâts | D | P | 5D-D2 | ABSENT |
| Dégâts climatiques (chablis, volis, sécheresse) | catégorie, quantité | unité | OBS | observation d'événement | D | P | 5D-D2 | ABSENT |
| Diagnostic sanitaire | catégorie, texte | unité | DIAG | diagnostic | D | H | 5D-D3 | ABSENT |
| **(r2)** Risque incendie (continuités de combustible observées ; zonage externe) | catégorie | placette / unité ; lieu | OBS ; EXT | observation de strates + couche de contraintes | D ; V | P ; S | 5D-D2 / lot contraintes | ABSENT — G (N4) |
| **(r2)** Fonction de protection, aléas gravitaires, érosion | catégorie | unité ; lieu | DÉC (objectif) ; EXT ; OBS | objectif ; couche de contraintes ; observation | V ; D | H ; S | lot objectifs / contraintes | ABSENT — G (N5) |

## 4. Sol (révision 2 : rubriques de l'aide au relevé pédologique)

Les rubriques sont celles de `Aide_releve_pedologique.pdf`, telles qu'écrites. Les « commentaires » que l'aide associe
à chaque rubrique sont des **thèmes de diagnostic** (document maître § 7.2), pas des lignes de cette matrice.

| Donnée | Type | Niveau | Nature | Objet futur | Temp. | Prov. | Lot | Existant | Src |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Point de sondage / fosse : outil, profondeur atteinte, arrêt et motif | catégorie, quantité | point | OBS / MES | fosse / sondage | D | P | 5D-C1 | ABSENT | — |
| **(r2)** Litière | catégorie (vocabulaire non fourni) | profil | OBS | profil de sol | D | P | 5D-C1 | ABSENT | AS |
| Profondeur | quantité (unité non écrite) | profil | MES | profil de sol | D | P | 5D-C1 | ABSENT | AS |
| Horizon : profondeurs haute et basse | quantité | horizon | MES | horizon | D | P | 5D-C1 | ABSENT | — (non couvert) |
| Couleur | catégorie (référentiel non fourni) | horizon | OBS | horizon | D | P, R | 5D-C1 | ABSENT | — (non couvert) |
| **(r2)** Texture : classe **et triangle cité** (D-19) ; méthode (toucher / laboratoire) | catégorie | horizon | OBS ou MES | horizon | D | P, R | 5D-C1 | ABSENT | AS, RU |
| Structure | catégorie (vocabulaire non fourni) | horizon | OBS | horizon | D | P | 5D-C1 | ABSENT | AS |
| **(r2)** Éléments grossiers (%) | quantité | horizon | **EST** (planche citée) | horizon | D | P, S | 5D-C1 | ABSENT | AS, PL |
| **(r2)** Compacité | catégorie (vocabulaire non fourni) | horizon | OBS | horizon | D | P | 5D-C1 | ABSENT | AS |
| **(r2)** Calcaire (libellé de la source ; méthode d'observation à déclarer) | catégorie | horizon | OBS | horizon | D | P | 5D-C1 | ABSENT | AS |
| **(r2)** Taches : % et profondeur d'apparition | quantité | horizon | **EST** (planche citée) / MES | horizon | D | P, S | 5D-C1 | ABSENT | PL |
| Hydromorphie | catégorie | profil / unité | **DIAG** (à partir des taches) | diagnostic sol | D | H, R | 5D-C1 | ABSENT | AS |
| Racines (enracinement) | catégorie, quantité | profil / horizon | OBS | profil de sol | D | P | 5D-C1 | ABSENT | AS |
| pH | quantité | horizon | MES **seulement si mesuré** (méthode citée) | analyse ou mesure de terrain | D | P | 5D-C1 | ABSENT | AS |
| Humus (forme) | catégorie | profil | OBS puis DIAG (référentiel) | profil / diagnostic | D | R | 5D-C1 | ABSENT | AS (cité sous pH) |
| **(r2)** Macrofaune, aération (cités comme commentaires de la litière) | catégorie | profil | OBS **ou** thème de commentaire (D-21) | — | D | P | 5D-C1 | ABSENT | AS |
| Roche-mère / matériau observé | catégorie | profil | OBS | profil | D | P | 5D-C1 | ABSENT | — |
| Géologie (carte) | catégorie | lieu | EXT | donnée externe | V | S | 5D-C2 | ABSENT | — |
| Réserve utile | quantité (mm) | profil | CALC (méthode sourcée ; la table RU est une méthode **candidate**, de portée départementale, D-6) | indicateur sol | D | M, S | 5D-C1 | ABSENT | AS, RU |
| Type de sol, hydromorphie interprétée, contraintes | catégorie | profil / unité | DIAG | diagnostic sol | D | H, R | 5D-C1 | ABSENT | AS (« Conclusion ») |
| **(r2)** Contrainte d'exploitation (portance, tassement, période d'exploitation) | catégorie | profil / unité | DIAG | diagnostic sol | D | H | 5D-C1 | ABSENT | AS |
| Mentions du PSG (substratum, types de sols) | texte | propriété / unité | DÉCL | `data_provenance` / description déclarée | F | S | — | PARTIEL | — |

## 5. Flore — **CORPUS FLORE FORESTIÈRE MANQUANT / À CONSTITUER**

Révision 2 : la fiche station porte un tableau floristique **vierge** (« N° », « NOM des espèces », « ab/do ») ; aucune
espèce n'est nommée dans les documents de terrain ; aucune n'est ajoutée. 5D-B0 reste obligatoire.

| Donnée | Type | Niveau | Nature | Objet futur | Temp. | Prov. | Lot | Existant |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Taxon : nom valide, auteur, rang, parent, identifiant TAXREF | texte, référence | référentiel | RÉF | référentiel taxonomique (couche A) | V | R | 5D-B1 | ABSENT (`ref.species` = essences seulement) |
| Noms vernaculaires, synonymes | texte | référentiel | RÉF | couche A | V | R | 5D-B1 | PARTIEL (essences) |
| Relevé : campagne, date, observateur, unité, placette, surface, localisation | référence, géométrie | relevé | OBS | relevé botanique (couche B) | D | P | 5D-B2 | ABSENT |
| Strate (arborée, arbustive, herbacée, muscinale) | catégorie | relevé | OBS | ligne de relevé | D | P | 5D-B2 | ABSENT — **non couverte par FS** (D-7) |
| **(r2)** N° de ligne ; nom tel qu'écrit (« NOM des espèces ») | entier, texte | ligne de relevé | OBS | ligne de relevé | D | P | 5D-B2 | ABSENT — FS |
| Taxon résolu ou libellé non résolu ; certitude (certaine / probable / inconnue) | référence, catégorie | ligne de relevé | OBS | ligne de relevé | D | P | 5D-B2 | ABSENT — certitude : non couverte par FS |
| Abondance-dominance (« ab/do », **échelle non écrite sur la fiche**, D-7) | catégorie | ligne de relevé | OBS | ligne de relevé | D | P, R | 5D-B2 | ABSENT — FS |
| Recouvrement %, fréquence | quantité | ligne de relevé | OBS / MES | ligne de relevé | D | P | 5D-B2 | ABSENT — non couverts par FS |
| Photo, note | pièce jointe | ligne de relevé | OBS | `core.attachment` | D | — | 5D-B2 | EXISTE (générique) |
| Valeur écologique d'un taxon ou d'un groupe (humidité, acidité, trophie, humus, milieu), force indicatrice | catégorie, quantité **telles qu'écrites** | référentiel | RÉF | valeur écologique sourcée (couche C) | V | S, R | 5D-B3 | ABSENT — **aucune valeur sans source** |
| Groupe écologique (membres, territoire, version) | référence | référentiel | RÉF | groupe sourcé (patron `ref.species_group`) | V | S | 5D-B3 | À ÉTENDRE |
| Indicateurs floristiques (moyennes pondérées, présence de groupes) | quantité | relevé | CALC | indicateur (P3) | D | M | 5D-B3 | ABSENT |
| Diagnostic floristique (cortège, conclusion, contradictions) | catégorie, texte | relevé / unité | DIAG | diagnostic (couche D) | D | H, M | 5D-B3 | ABSENT |

## 6. Station (révision 2 : variables de la fiche « RELEVE DES VARIABLES STATIONNELLES »)

| Donnée | Type | Niveau | Nature | Objet futur | Temp. | Prov. | Lot | Existant | Src |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **(r2)** Forêt, parcelle (tels qu'écrits) | texte | relevé | DÉCL | visite → `core.forest_parcel` (P2 si doute) | D | P | 5D-D1 / C2 | PARTIEL | FS |
| **(r2)** x, y tels qu'écrits ; carte citée ; système de coordonnées (D-16) | quantité, texte | point | MES ; DÉCL | point de relevé (géométrie après déclaration du système) | D | P, S | 5D-C2 | PARTIEL (point d'inventaire) | FS |
| **(r2)** Auteur, n° de relevé, date | texte, date | relevé | provenance | cadre de visite | D | P | 5D-D1 | PARTIEL | FS |
| **(r2)** Géomorphologie : forme cochée × échelle (km ; km / hm / dam), plusieurs valeurs ; « Autre » + texte ; « Indéterminé » | catégorie × échelle | voisinage | OBS | variable stationnelle multi-valeur | D | P, R | 5D-C2 | ABSENT | FS |
| Altitude | quantité (unité non écrite) | point | MES (méthode à déclarer) / EXT (MNT) | variable stationnelle | D | P ou S | 5D-C2 | ABSENT | FS |
| **(r2)** Pente au point d'observation (%) | quantité | point | MES | variable stationnelle (≠ pente de placette d'inventaire) | D | P | 5D-C2 | ABSENT | FS |
| **(r2)** Situation sur le versant (5 cases de la fiche) | catégorie | point | OBS | variable stationnelle | D | P, R | 5D-C2 | ABSENT | FS |
| **(r2)** Profil en long (convexe, légt conv., concave, légèrt conc., rectiligne, sans objet) | catégorie | point | OBS | variable stationnelle | D | P, R | 5D-C2 | ABSENT | FS |
| **(r2)** Position le long des courbes de niveau (saillant, rentrant, sans objet, autre) | catégorie | point | OBS | variable stationnelle | D | P, R | 5D-C2 | ABSENT | FS |
| **(r2)** Confinement (case libre ; vocabulaire D-17) | texte tel qu'écrit | point | OBS | variable stationnelle | D | P | 5D-C2 | ABSENT | FS |
| Exposition (case libre ; unité D-17) | quantité ou catégorie | point | MES / OBS ; EXT (MNT) | variable stationnelle | D | P ou S | 5D-C2 | ABSENT | FS |
| **(r2)** Bilan des circulations latérales (− / 0 / +) | catégorie | point | **OBS-A** (D-18) | variable stationnelle ; preuve du diagnostic hydrique | D | P | 5D-C2 | ABSENT | FS |
| **(r2)** Éclairement direct au sol (4 classes) | catégorie | point | OBS | observation partagée (voir § 2) | D | P | 5D-C2 | ABSENT | FS |
| **(r2)** Remarques ou croquis | texte ; pièce jointe | relevé | OBS | visite ; `core.attachment` | D | — | 5D-C2 | PARTIEL (pièces jointes) | FS |
| ~~Microrelief~~ | — | — | — | **remplacé** par profil en long et position le long des courbes de niveau | — | — | — | — | FS |
| Climat | quantité | lieu | EXT | donnée climatique (série, version) | V | S | 5D-C2 | ABSENT | — (non couvert) |
| Disponibilité en eau, richesse trophique | catégorie | point / unité | DIAG | composante du diagnostic stationnel | D | H, R | 5D-C3 | ABSENT | AS (thèmes « réserve en eau », « réserve en éléments minéraux », « fertilité ») |
| Station proposée, catalogue et version | référence (`corpus.term` station) | unité / point | DIAG | diagnostic stationnel | D | H, R, S | 5D-C3 | PARTIEL (terme `station` exige un catalogue) | — (la fiche n'est pas un catalogue) |
| Critères concordants, contradictoires, manquants ; alternatives ; confiance | référence, texte | diagnostic | DIAG | diagnostic stationnel | D | H | 5D-C3 | ABSENT | — |
| « Non déterminable » / « inconnue » | catégorie | diagnostic | DIAG | résultat valide | D | H | 5D-C3 | ABSENT | — |

## 7. Contraintes, références, aptitude

| Donnée | Type | Niveau | Nature | Objet futur | Temp. | Prov. | Lot | Existant |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Règle réglementaire | référence | référentiel | RÈG | `corpus.rule_version` | V | S | — | EXISTE |
| Zonage environnemental, risque | géométrie, catégorie | lieu | EXT / RÈG | couche de contraintes | V | S | lot contraintes | ABSENT |
| Résultat d'évaluation d'une règle | catégorie + motif | unité | CALC | résultat d'évaluation | D | M | moteur | ABSENT (noyau `@foret/rule-corpus` pur) |
| Référence technique CNPF | référence | référentiel | RÉF | référence (5D-A3) | V | S | 5D-A3 | PARTIEL (inventaire) |
| Aptitude essence × station (classe, facteurs, sensibilités, climat) | catégorie | référentiel | RÉF | aptitude sourcée | V | S | 5D-E | ABSENT — **aucune matrice sans source** |
| Évaluabilité d'un itinéraire pour une UG | catégorie + dimensions manquantes | unité | CALC | résultat d'évaluabilité | D | M | 5D-E | ABSENT |

## 8. Objectifs, décisions, programme, réalisations

| Donnée | Type | Niveau | Nature | Objet futur | Temp. | Prov. | Lot | Existant |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Objectif du propriétaire (thème, priorité, période) | catégorie, texte | propriété / unité | DÉC | objectif | V | H | lot objectifs | ABSENT |
| Recommandation technique (résultat d'une référence) | référence, texte | unité | CALC / RÉF | recommandation | D | M, S | moteur | ABSENT |
| Choix du gestionnaire (motif, éléments retenus / écartés) | référence, texte | unité | DÉC | choix | D | H | lot scénarios | PARTIEL (`manager_decision`, règles seulement) |
| Scénario, comparaison multicritère | référence, quantité | unité / propriété | CALC + DÉC | scénario | D | M, H | lot scénarios | ABSENT |
| Prescription PSG (opération, UG, période) | catégorie, date | unité | PROG | prescription | F | H | lot PSG | ABSENT |
| Opération prévue / programmée / reportée / annulée | catégorie, dates | unité | PROG | opération | D | H | lot programme | ABSENT |
| Réalisation (date réelle, surface, quantité, opérateur, écart, photo) | quantité, date | unité | RÉAL | réalisation | D | H | lot suivi | ABSENT |
| **(r2)** Produit visé (piquets, bois de feu, déroulage, bois d'œuvre… tels qu'écrits) | catégorie | propriété / unité | DÉC | précision de l'objectif | V | H | lot objectifs | ABSENT — G |
| **(r2)** Données économiques : coût de travaux, recette, valeur de lot (déclarés ou sourcés, jamais par défaut) | quantité (unité monétaire), date | unité / opération | DÉCL / RÉAL | scénario, réalisation | D | H, S | lot scénarios / suivi | ABSENT — G (N9) |

## 9. Décisions ouvertes rattachées à la matrice (révision 2)

D-16 (coordonnées), D-17 (confinement, exposition), D-18 (bilan des circulations latérales), D-19 (triangle de
texture), D-20 (verrouillage des documents de terrain), D-21 (rubriques interprétatives de l'aide sol), D-22 (niveau
cépée), D-23 (contexte d'itinéraire), D-24 (grandeur mesurée), D-25 (dimensions N1–N9) : voir document maître § 17.
Les décisions D-1 à D-14 restent ouvertes ; D-15 est retirée.

**(r3)** D-10 est détaillée en D-10a (convention des classes), D-10b (hauteur de mesure), D-10c (seuil minimal),
D-10d (correction de pente, lecture de la cellule de pente), D-10e (hauteurs, Hdom), D-10f (tarif). Nouvelles :
D-26 (« Perte de surface »), D-27 (surfaces atypiques), D-28 (placettes douteuses, granularité d'exclusion), D-29
(libellés), D-30 (feuille → type du PSG, rattachements), D-31 (valeurs historiques anomales), D-32 (erreur-type sous
hypothèse). Toutes ouvertes.
