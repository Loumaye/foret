# 5D-D2c — Audit du code et recherche scientifique sur les tarifs de cubage réels

Date : 2026-10-12. Branche de recherche : `research/d2c-tarifs-reels` (créée depuis `main` @ `1f8964d`, étiquette
`baseline-5d-d2c-2026-10-12`). Nature : **audit, recherche documentaire et qualification scientifique** ; aucun moteur,
aucune migration, aucune interface, aucune donnée de `data/` n'est modifié. Aucun tarif n'est chargé ni activé.

Documents associés : `5D_D2C_CATALOGUE_SOURCES.md` (références complètes), `5D_D2C_DECISIONS_METIER.md` (D2C-D1 à D13),
`5D_D2C_PLAN_INTEGRATION_TARIFS.md` (conception et validation). Document de lot antérieur : `5D_D2C_COMPAS_CUBAGE.md`
(son § G, rédigé sans recherche Internet, est complété — pas remplacé — par le présent document).

Conventions de statut : **vérifié** = lu dans la source citée et, si chiffré, recalculé ; **rapporté** = lu dans une source
secondaire seulement ; **non vérifié** = cité de seconde main, source non consultée ; **inaccessible** = tentative d'accès
échouée (motif donné).

---

## 1. Audit du code (état `1f8964d`)

### 1.1 État Git vérifié

| Élément | Valeur constatée |
|---|---|
| `main` | `1f8964db9f55c6635c8d3e5bd3e1460ef885c19e` |
| Étiquette `baseline-5d-d2c-2026-10-12` | objet annoté pointant sur `1f8964d` (non modifiée) |
| Branche de travail | `research/d2c-tarifs-reels` = `1f8964d`, arbre propre au départ |
| Autres branches locales | `feat/inventaire-compas-cubage`, `main` (non touchées) |

### 1.2 Moteurs et paquets concernés

| Paquet | Rôle | Réel / simulé | Sélection du tarif |
|---|---|---|---|
| `@foret/inventory-engine` (4C) | dénombrements par classes, `estimate()` rapport ou moyenne | réel (calculs), sans volume | aucune : v_ha toujours `NOT_COMPUTABLE` motif `NO_ACTIVE_TARIFF` |
| `@foret/volume-tariff` | tarif = formule `Expr` ; `selectTariff` (l. 73), `evaluateTreeVolume` (l. 98) de `src/tariff.ts` | moteur réel ; **aucun tarif réel** | **automatique** : `selectTariff` choisit parmi les tarifs ACTIVE couvrant l'essence |
| `@foret/dendro` | calcul arbre par arbre ; `computeVolume` (`src/volume.ts:28`) appelle `selectTariff` ; appelé par `src/compute.ts:78`, exporté par `src/index.ts:7` | réel, sans tarif réel | **automatique** (via `selectTariff`) |
| `@foret/measurement-engine` (D2b.1) | profils et détails de mesure | réel | sans objet |
| `@foret/caliper-inventory` (D2c.1) | inventaire au compas ; dépend de `dendro` pour `basalAreaM2` seulement | réel | sans objet |
| `@foret/cubage` (D2c.2/3) | catalogue de méthodes, choix explicite (`MethodAssignment`), barrières droits / statut / contenu / tests, définition du volume (`kind`, écorce, découpe), agrégats, `compareCubage` | moteur réel ; **aucune méthode réelle chargée** | **explicite uniquement** ; absence de choix → `NO_METHOD_SELECTED` ; chevauchement → `SELECTION_AMBIGUOUS` |
| `@foret/expression` | langage de formule : `add sub mul div pow sqrt ln exp min max abs pi` | réel | sans objet ; **pas de conditionnelle** (morceaux par `min`/`max` seulement) |
| `@foret/testing` | fixture `syntheticTariff` : v = d²/1000, statut ACTIVE, `sourceRef = SYNTHETIC_SOURCE` | **simulé** | — |

Données simulées identifiées (jamais présentables comme réelles) : `syntheticTariff` (`@foret/testing`), méthodes
`SYNTHETIC_TEST_ONLY` des tests et de `tooling/inventory/demo-compas-cubage.ts`, jeux du test SQL
`step5d_d2c_volume_catalogue.test.sql` et de `selftest-d2c-mutations.sh`. Aucune de ces valeurs n'est un tarif publié.

### 1.3 Catalogues existants en base

| Table | Migration | Contenu réel | Liens |
|---|---|---|---|
| `ref.volume_tariff_version` | 0010 (formule, `species_scope`, `geographic_scope`, tests ; ACTIVE exige des tests) | aucun tarif réel | `inv.computation_run.tariff_version_ids` ; garde v_ha de `check_result` (0012) ; branche `content_hash` (0034) |
| `ref.volume_method_version` | 0036 | aucune méthode réelle | `inv.volume_method_assignment` |
| `inv.volume_method_assignment` (+ vue `_current`), `inv.volume_manual_entry`, `inv.volume_calculation_run`, `inv.volume_calculated_value` | 0036 | aucune donnée de production | **campagne** et `tree_measurement` ; **aucun lien** vers strate, unité de gestion (UG), parcelle ou peuplement |

Conséquence : l'agrégation par essence est possible dans le moteur ; l'agrégation par placette, peuplement, UG ou
propriété **n'existe pas** et relève de l'orchestrateur D2c.4 (non écrit).

### 1.4 Écarts entre `@foret/cubage` et `@foret/dendro` / `@foret/volume-tariff`

| Point | `dendro` + `volume-tariff` | `cubage` |
|---|---|---|
| Choix du tarif | automatique (`selectTariff`) | explicite, motivé, horodaté par la base |
| Définition du volume | non portée | nature, écorce, découpe, unité |
| Droits, statut scientifique | non portés | barrières bloquantes |
| Valeurs de contrôle | tests à l'activation (0010) | rejouées à **chaque** calcul |
| Domaine de validité | portée essence / géographie | bornes par entrée, `OUT_OF_VALIDITY_DOMAIN`, aucune extrapolation |
| Tables | non | `TABLE` sans interpolation (`TABLE_CELL_MISSING`) |
| Catalogue SQL | `ref.volume_tariff_version` (0010) | `ref.volume_method_version` (0036) |

Deux catalogues de tarifs coexistent. **Risque de contournement** : si un futur orchestrateur appelait
`dendro.computeInventoryUnit` avec `input.volume`, `selectTariff` choisirait un tarif sans acte de l'utilisateur.
Constat : aucun outil de production n'appelle aujourd'hui `computeInventoryUnit` (seuls les tests de `dendro`) ; le risque est
**latent**. Traitement proposé dans le plan d'intégration (§ 5), sans modification du moteur à ce stade.

### 1.5 Sélections implicites ou automatiques restantes

1. `volume-tariff.selectTariff` / `dendro.computeVolume` : automatique (ci-dessus).
2. `syntheticTariff` porte le statut ACTIVE : acceptable en fixture de test seulement ; à ne jamais exposer en base
   plateforme (0036 l'interdit déjà pour `SYNTHETIC_TEST_ONLY`, 0010 ne porte pas cette notion).
3. 4C : aucune sélection (volume non calculé) — pas de risque.
4. `@foret/cubage` : aucune sélection implicite constatée (préséance absente, voir D2C-D5).

### 1.6 Lacunes du modèle `@foret/cubage` révélées par la recherche (constat, aucun changement fait)

| Lacune | Méthodes concernées | Effet aujourd'hui |
|---|---|---|
| `InputQuantity` = `DBH`, `TOTAL_HEIGHT`, `SELECTION_PARAMETER` seulement : **pas de hauteur de découpe / hauteur marchande**, pas de circonférence mesurée, pas de décroissance métrique (DMM) | Chaudé (hauteur à la découpe bois d'œuvre), CNPF « vente de bois » (hauteur marchande), tarifs IGN (hauteur de décrochement), cubage à DMM | non représentable ; méthode non chargeable fidèlement |
| Définition du volume portée par la **version de méthode** ; pour Schaeffer / Algan la nature du volume dépend du **calage du numéro** (voir § 3.1) | Schaeffer, Algan, tout tarif indexé | risque de déclarer une définition fausse ; question Q-T1 |
| `VOLUME_KINDS` ne contient pas « volume aménagement », « bois d'œuvre à découpe commerciale » | ONF, Chaudé, CNPF | seulement `OTHER` + libellé |
| `TopCut` = diamètre, aucune, autre ; pas de découpe exprimée en **circonférence** (22 cm, 30/50 cm) ni « fin bout commercial » | CNPF, eforOwn | `OTHER` + description |
| Langage `Expr` sans conditionnelle | Algan à deux entrées (règle par tranche de hauteur) | représentable par plusieurs méthodes ou par `min`/`max`, à décider |
| Aucune agrégation au-delà de la campagne | toutes | D2c.4 |

### 1.7 Risques de régression

- Ajouter une méthode réelle ne modifie aucun moteur ; risque nul si l'insertion passe par le cycle DRAFT → ACTIVE de 0036.
- Étendre `InputQuantity`, `VOLUME_KINDS` ou `TopCut` touche les empreintes canoniques (`METHOD_CONTENT_SPEC`,
  `CUBAGE_INPUT_SPEC`) et les contraintes de 0036 : nouvelle migration et nouvelle version de spécification obligatoires ;
  les 91 contrôles SQL D2C et les 29 mutations devront être rejoués (Docker).
- Toucher `dendro` ou `volume-tariff` peut modifier les empreintes Combes (26/26) et la garde 5C : à éviter, ou à isoler.
- Le module flore est loin d'être terminé ; le cubage n'a aucune dépendance vers stations, pédologie, flore ou SRGS : aucune
  régression croisée attendue, mais le document PSG devra citer la version de méthode utilisée.

---

## 2. Inventaire des méthodes

Les trois familles restent **séparées** : un tarif d'arbre sur pied n'est pas une formule de cubage de grume, et une
équation allométrique n'est pas un barème commercial.

### 2.A Tarifs d'arbres sur pied

| Méthode | Entrées | Forme | État documentaire |
|---|---|---|---|
| Schaeffer rapide (SchR) | D (cm), numéro N | V = (N+8)/14000·(D−5)(D−10) m³ | vérifié dans 3 sources concordantes (Gaudin 1996 ; Massenet 2010 p. 18 ; PPtools) |
| Schaeffer lent (SchL) | D, N | V = (N+8)/18000·D(D−5) | vérifié, 3 sources (Massenet p. 20) |
| Schaeffer intermédiaire (SchI) | D, N | V = (N+8)/16000·(D−2,5)(D−7,5) | **une seule source (PPtools, code)** ; anomalie A-01 |
| Schaeffer très lent (SchTL) | D, N | V = (N+8)/20250·D² | une seule source (PPtools) ; cohérent avec la convention V45 |
| Schaeffer à deux entrées (TarifSch2) | D, hauteur de découpe, numéro ∈ {1, 2, 3, 4.1, 4.2, 5.1, 5.2, 6, 7, 8.1, 8.2, 9, 10} | formule **non obtenue** | non vérifié |
| Algan (tables, 1894/1901) | D, numéro (20 tarifs) | **tables**, non lissées | rapporté (Massenet p. 15–16 ; Gaudin) ; tables non obtenues |
| Algan à deux entrées (règles) | D (m), h (m) | feuillus h 4–12 : V = D²/2·(h+2) ; h > 12 : V = 0,4·D²·(h+5) ; sapin total : V = 0,4·D²·H | rapporté (Schouver 2016 p. 9–10), source primaire non consultée ; anomalie A-03 |
| Bouvard (chêne de TSF) | D (m), H | V = 0,5·D²·H | rapporté (Schouver p. 10) |
| Chaudé (tarifs numérotés à décroissance variable, 24 barèmes ; tarifs n° 1–20, 4 spéciaux A–D, 20 à DMM fixe) | C1,30, hauteur à la découpe bois d'œuvre | tables fondées sur une décroissance métrique moyenne | rapporté (CNPF NA ; CRPF IdF-Centre 2013 ; Schouver p. 12) ; **ouvrage protégé** |
| Cubage à décroissance métrique fixe (principe) | C1,30 (m), L (m), DMM (cm/m) | V = (C1,30 − DMM·(L/2 − 1))²·L/(4π) | **vérifié** : exemples CRPF reproduits exactement (§ 4) |
| Lapasse (pin maritime, Landes de Gascogne) | classes de circonférence, hauteur | tronc de cône (CNPF NA) ; barème en image | édition et date inconnues |
| ONF « Barèmes de cubage des arbres sur pied » (réédition 1980) | — | A0.5, A1, A1.5, A2, A3, A4 à Dmm fixe 0,005–0,04 (unité telle qu'imprimée, à vérifier) | rapporté (Schouver p. 12) ; document non consulté |
| Annexes d'aménagement ONF (Schaeffer / Algan par essence et forêt) | — | numéros locaux | **non obtenues** |
| Règles empiriques de choix du numéro (épicéa/sapin V50 = H/10 ; hêtre V45 = H/10 ; mélèze V55) | H dominante | règle de calage, pas un tarif | rapporté (Gaudin ; Massenet) |
| Tarifs belges (Dagnelie, Palm, Rondeux 2013) | C1,30, H | tables et équations | non consulté (ouvrage) |

### 2.B Formules géométriques (cubage de grume abattue ou de billon)

| Formule | Expression | État |
|---|---|---|
| Huber (section médiane) | V = g_m·L | forme standard ; page primaire (FAO 1981 p. 107) **non lue** ; CNPF NA la décrit pour la grume (L et circonférence médiane, m³ réels sur écorce) |
| Smalian | V = (g₁ + g₂)/2·L | forme standard ; page primaire non lue |
| Newton | V = (g₁ + 4·g_m + g₂)/6·L | forme standard ; page primaire non lue |
| Cylindre de section médiane | identique à Huber | CNPF NA |
| Tronc de cône | V = π·L/12·(D₁² + D₁D₂ + D₂²) | forme standard ; CNPF NA (Lapasse) |
| Billons successifs | V = Σ Vᵢ (Huber par billon) | CNPF NA |

Ces formules demandent des mesures de grume (longueurs, diamètres ou circonférences en plusieurs points) absentes d'un
inventaire sur pied : famille `LOG_SCALING`, `LOG_DATA_NOT_AVAILABLE` tant qu'aucune saisie de grume n'existe.

### 2.C Modèles dendrométriques

| Modèle | Entrées | Volume estimé | État |
|---|---|---|---|
| Tarifs à une entrée (Schaeffer, Algan, locaux) | D (+ numéro) | dépend du calage | voir 2.A |
| Tarifs à deux entrées (Algan, ONF, IGN, Dagnelie) | D ou C, H | selon source | voir 2.A ; IGN ci-dessous |
| Tarifs IGN (IFN) | C1,30, hauteur totale, hauteur de décrochement (FCBA-IGN 2019 p. 12) | **bois fort tige sur écorce, depuis le sol jusqu'à la découpe 7 cm** ; arbres recensables C1,30 ≥ 23,5 cm (≈ 7,5 cm de diamètre) | **définition vérifiée** (IGN 2014 ; FCBA-IGN 2019 p. 11–12) ; **équations et coefficients non publiés** dans les documents obtenus |
| Vallet et al. 2006 (volume aérien total, 7 essences) | d, h | volume aérien total | référence vérifiée (DOI) ; coefficients non obtenus (HAL inaccessible) |
| Longuetaud et al. 2013 (facteurs d'expansion, 19 essences, 8 192 arbres) | d, h | rapport volume total / bois fort | référence vérifiée ; coefficients non obtenus |
| Deleuze et al. 2014 (EMERGE, RDV techniques ONF n° 44) | d, h, … | volume total toutes essences | **inaccessible** (robots) |
| Équations allométriques génériques | d, h, … | variable | aucune retenue |
| Calage local (70 à 100 tiges, Schouver 2016) | mesures du gestionnaire | définie par le gestionnaire | voie « barème propre » (plan § 6) |

---

## 3. Contrôle scientifique par méthode

### 3.1 Schaeffer — variantes et numéros

- **Convention de numérotation** : 10·V45 = N + 8, soit V45 = (N+8)/10 m³ (Gaudin 1996 p. 13–17 ; Massenet 2010 p. 17).
  Tables rapides et lentes à 45 cm : 0,9 à 2,8 m³ pour les tarifs 1 à 20 (Massenet p. 19 et 21). Recalcul : identique (§ 4).
- **Forme** : V = (N+8)·P(D)/K, où P est un polynôme du second degré en D et K = P(45)·10 pour que V(45) = (N+8)/10.
  Rapide : P = (D−5)(D−10), P(45) = 1400 ✓. Lent : P = D(D−5), P(45) = 1800 ✓. Très lent : P = D², P(45) = 2025 ✓.
  Intermédiaire : P = (D−2,5)(D−7,5), P(45) = 1593,75, **K publié = 16000 ≠ 15937,5** → anomalie A-01.
- **Profil** : les quatre courbes se croisent en D = 45 cm (sauf SchI, −0,39 %) ; sous 45 cm, rapide < lent < très lent ;
  au-dessus, l'ordre s'inverse (ex. N = 10 : D = 20 → 0,193 / 0,300 / 0,356 ; D = 60 → 3,536 / 3,300 / 3,200 m³). Conforme
  au sens « rapide » = volume croissant vite avec le diamètre.
- **Nature du volume : non intrinsèque.** Elle est celle du volume utilisé pour caler le numéro : volume aménagement
  (tige + houppier), bois fort (découpe 7 cm) ou bois d'œuvre (Gaudin) ; volume total grume + houppier (Schouver 2016) ;
  « bois fort tige » pour le calage IFN de `TarifIFNSER` (gftools). Les numéros calés sur un volume bois d'œuvre sont plus
  faibles (Gaudin). **Deux barèmes portant le même nom ne sont donc pas une même définition** si leurs calages diffèrent.
- **Écorce, découpe** : non précisées par les sources lues pour la formule elle-même ; héritées du calage.
- **Unités** : D en cm (formules de Massenet et PPtools) ou en m (Gaudin : V = V45/0,14·(D−0,05)(D−0,10)) — équivalentes.
- **Domaine** : non borné par les sources lues ; Schouver rappelle qu'un tarif à une entrée « s'applique donc à un
  peuplement et non à un seul arbre ». Le volume par arbre est une **approximation de peuplement** ; seule la somme est
  interprétable.
- **Essences, géographie** : formule générique ; l'adaptation passe par le numéro (calage local) — aucune portée territoriale
  intrinsèque.
- **Arrondi / interpolation** : la formule est continue ; les tables de Massenet sont arrondies (à vérifier sur la page) ;
  le moteur ne doit pas arrondir.

### 3.2 Algan

Tables (20 tarifs), non formules, construites sur des peuplements résineux de l'Est (Gaudin) ; irrégulières ; Schaeffer
rapide en est un lissage. Volume : total houppier compris (Massenet p. 16) ou tige jusqu'à une découpe (note de Massenet) —
**ambigu, à établir sur la source primaire** (Revue des Eaux et Forêts, 1894 ; tables 1901 — non consultées). Les règles
à deux entrées rapportées par Schouver (feuillus, sapin) sont une autre méthode que les tables et ont une discontinuité
(A-03).

### 3.3 Chaudé

Volume commercial des arbres sur pied en m³ à 3 décimales, entrées C1,30 et hauteur à la découpe bois d'œuvre ; fondé sur
une décroissance métrique moyenne (DMM) de la circonférence ; 24 barèmes (CNPF NA). Tarifs n° 1–20 à DMM variable selon la
grosseur, 4 spéciaux, 20 à DMM fixe (Schouver p. 12). Écorce et nature exacte non précisées par les pages lues. Le principe
géométrique à DMM fixe est reproductible (§ 4) ; **la correspondance numéro → DMM variable est dans l'ouvrage protégé**
et n'est pas reproduite. Le cubage « à la Chaudé » ne peut donc pas être déclaré sans l'ouvrage et un accord de droits.

### 3.4 Cubage à décroissance métrique fixe (CRPF Île-de-France et Centre, 2013)

V = Cm²/(4π)·H, Cm = C1,30 − DMM·(½L − 1). Le terme « −1 » (et non −1,30) est compatible avec une hauteur comptée depuis une
souche de 0,30 m (milieu de la bille à 0,30 + L/2) : **hypothèse, non écrite dans la fiche** — à confirmer. Volume
géométrique de la bille mesurée (Huber), écorce non précisée, découpe = hauteur L choisie. DMM : paramètre du choix
utilisateur (5 à 7 cm/m dans les exemples). Résultats reproduits exactement.

### 3.5 Tarifs IGN

Volume bois fort tige sur écorce, depuis le sol, découpe 7 cm ; arbres C1,30 ≥ 23,5 cm ; tarif par essence (IGN 2014 ;
FCBA-IGN 2019 p. 11–12) ; part de bois pourri déduite dans les résultats publiés (IGN 2014). Entrées : C1,30, hauteur
totale, hauteur de décrochement. Domaine : échantillon IFN par essence, zone, type de peuplement. **Formes et coefficients
non publiés dans les documents obtenus** ; l'IGN annonce des tarifs futurs fondés sur le LIDAR terrestre (IGN 2014).

### 3.6 Équations publiées (Vallet 2006, Longuetaud 2013, Deleuze 2014)

Volume aérien total (Vallet) ou facteur d'expansion vers le volume total (Longuetaud) ; entrées d, h ; essences françaises ;
coefficients non obtenus. Aucune ne peut être chargée.

### 3.7 Formules géométriques

Mathématiquement exactes pour leur solide de référence (cylindre, paraboloïde, tronc de cône) ; l'erreur dépend de la
forme réelle de la grume. Écorce : celle de la mesure. Unités : g en m², L en m. Arrondi commercial (circonférence au cm
inférieur, longueur au décimètre, etc.) : **convention commerciale non établie** — non implémentée.

---

## 4. Calculs de contrôle (recalculés le 2026-10-12, Python, précision double)

| # | Contrôle | Calcul | Résultat | Source comparée | Verdict |
|---|---|---|---|---|---|
| K-01 | SchR, D = 45 | (N+8)·40·35/14000 | 0,9 / 1,8 / 2,8 pour N = 1 / 10 / 20 | Massenet p. 19 (0,9 à 2,8) | conforme |
| K-02 | SchL, D = 45 | (N+8)·45·40/18000 | 0,9 / 1,8 / 2,8 | Massenet p. 21 | conforme |
| K-03 | SchTL, D = 45 | (N+8)·2025/20250 | 0,9 / 1,8 / 2,8 | convention V45 | conforme |
| K-04 | SchI, D = 45 | (N+8)·1593,75/16000 | 0,896484 / 1,792969 / 2,789063 | convention V45 | **écart −0,390625 %** (A-01) |
| K-05 | DMM fixe, C = 1,80 m, L = 8 m, DMM 7 | (1,80 − 0,07·3)²·8/(4π) | 1,6094 | CRPF 2013 (tarif 10 : 1,609) | conforme |
| K-06 | idem, DMM 6 | (1,80 − 0,18)²·8/(4π) | 1,6707 | CRPF (tarif 12 : 1,671) | conforme |
| K-07 | idem, DMM 5 | (1,80 − 0,15)²·8/(4π) | 1,7332 | CRPF (tarif 14 : 1,733) | conforme |
| K-08 | DMM fixe, C = 1,70, H = 10, DMM 5 | (1,70 − 0,05·4)²·10/(4π) | 1,7905 | CRPF (1,79) | conforme |
| K-09 | Algan 2 entrées à h = 12, D = 0,45 m | D²/2·14 = 7·D² ; 0,4·D²·17 = 6,8·D² | 1,4175 / 1,3770 | continuité attendue | **discontinuité −2,86 %** (A-03) |

Nota : K-05 à K-07 montrent que les tarifs Chaudé 10, 12, 14 **à C = 180 cm et H = 8 m** coïncident avec une DMM de 7, 6, 5 ;
cela ne permet pas d'en déduire la DMM pour une autre grosseur (DMM variable).

---

## 5. Registre des anomalies (aucune valeur corrigée)

| Id | Objet | Constat | Contrôle | Hypothèses | Statut / action |
|---|---|---|---|---|---|
| A-01 | Schaeffer intermédiaire à 45 cm | V45 = 0,0996094·(N+8) au lieu de 0,1·(N+8) ; diviseur cohérent : 15 937,5 | K-04 | (a) diviseur arrondi volontairement dans la source d'origine ; (b) erreur de transcription dans PPtools ; (c) autre définition du tarif | **ouverte** ; source primaire indépendante introuvable ; méthode classée D ; ne pas corriger |
| A-02 | eforOwn 2019 | formule écrite V = Cm·H/(4π) (carré manquant) | analyse dimensionnelle : m·m ≠ m³ | coquille | constat ; source non utilisée pour la formule |
| A-03 | Algan à deux entrées (Schouver 2016) | discontinuité à h = 12 m (7·D² contre 6,8·D²) | K-09 | rapport secondaire ; bornes peut-être différentes dans la source primaire | ouverte ; méthode classée B |
| A-04 | ONF barèmes 1980 (Schouver p. 12) | Dmm fixes « 0,005 à 0,04 » : unité non précisée (m/m ? m de circonférence par m ?) | — | — | ouverte ; document à consulter |
| A-05 | CRPF 2013 : Cm = C1,30 − DMM·(½L − 1) | « −1 » au lieu de « −1,3 » | cohérent si souche à 0,30 m | hypothèse souche | à confirmer ; ne pas modifier |
| A-06 | Nature du volume Schaeffer / Algan | sources divergentes (aménagement, total, bois fort, bois d'œuvre) | — | dépend du calage | structurel ; décision Q-T1 |
| A-07 | CRPF 2013 : « tarifs 8 à 20 » ; CNPF NA : « 24 barèmes » ; Schouver : 20 + 4 + 20 | dénombrements différents des tarifs Chaudé | — | éditions différentes ou périmètres différents | ouverte ; ouvrage à consulter |

---

## 6. Classification

- **A** : formule vérifiée dans au moins deux sources indépendantes, valeurs de contrôle reproduites, aucun obstacle de droit
  identifié pour la formule ; intégrable **après arbitrage** (définition du volume à déclarer).
- **B** : décrite mais incomplète (source unique, secondaire, coefficients ou définition manquants).
- **C** : accessible sous restriction (ouvrage protégé, licence inconnue, accès payant).
- **D** : non vérifiée, contradictoire ou anomalie ouverte.

| Méthode | Classe | Motif | Activable officiellement ? |
|---|---|---|---|
| Schaeffer rapide | **A** (formule) | 3 sources concordantes, K-01 | après Q-T1 et D2C-D6/D12 ; jamais avec une définition de volume implicite |
| Schaeffer lent | **A** (formule) | idem, K-02 | idem |
| Cubage à DMM fixe (principe CRPF 2013) | **A** (formule) avec réserve A-05 | K-05 à K-08 reproduits | après ajout d'entrées C1,30 / L / DMM (plan) ; ne pas l'appeler « Chaudé » |
| Schaeffer très lent | B | source unique (code), cohérent avec V45 | non |
| Schaeffer intermédiaire | D | A-01, source unique | non |
| Schaeffer à deux entrées | D | formule non obtenue | non |
| Algan (tables) | C/D | tables non obtenues, ancienneté, droits non établis | non |
| Algan à deux entrées, Bouvard | B | source secondaire, A-03 | non |
| Chaudé (tarifs numérotés) | C | ouvrage protégé (EAN 9782916525181) | non, sauf barème du gestionnaire sous droits établis |
| Lapasse | D (et C probable) | édition, date inconnues | non |
| ONF barèmes 1980, annexes d'aménagement | D | non consultés | non |
| Tarifs IGN | B | définition vérifiée ; équations non obtenues | non |
| Vallet 2006, Longuetaud 2013 | B/C | coefficients non obtenus ; accès restreint | non |
| Deleuze 2014 (EMERGE) | D | inaccessible | non |
| Dagnelie et al. 2013 | C | ouvrage ; portée belge | non |
| Huber, Smalian, Newton, tronc de cône, billons | B | formes standard ; page primaire non lue ; aucune donnée de grume | non (`LOG_DATA_NOT_AVAILABLE`) |
| Implémentations PPtools, GCubeR, gftools | C | licence non indiquée / non obtenue | jamais comme source ; seulement comme recoupement |

Aucune méthode B, C ou D ne peut être activée comme officielle. Les tables protégées ne sont pas reproduites ; le mécanisme
de barème propre au gestionnaire est décrit dans le plan (§ 6).

## 7. Limites de cette recherche

- Accès impossibles (rapportés tels quels) : foret.ign.fr IGD 3.1 (erreur serveur) ; hal.science hal-03382015 et hal-02664812
  (refus Anubis) ; documentation.ensg.eu (robots) ; CRAN GCubeR (robots) ; ResearchGate (erreur client) ; FAO ap358f : seule la
  table des matières a été extraite (pp. 104–116 non lues) ; PPtools : formules obtenues, code non recopié.
- Non trouvés : annexes d'aménagement ONF, source primaire de Schaeffer intermédiaire et très lent, formule à deux entrées de
  Schaeffer, Massenet DENDRO7-2012, tables Algan, édition de Lapasse, ouvrage ONF 1980.
- Les formes standard des formules géométriques sont citées de connaissance générale, non d'une page lue.
