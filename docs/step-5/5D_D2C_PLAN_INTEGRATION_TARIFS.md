# 5D-D2c — Plan d'intégration des tarifs de cubage réels (conception, aucune implémentation)

Date : 2026-10-12. Ce plan **réutilise** `@foret/cubage` et la migration 0036 ; il ne crée pas d'architecture parallèle. Aucun
moteur, migration, interface ou donnée n'est modifié par ce document. Références : `5D_D2C_AUDIT_TARIFS_REELS.md`,
`5D_D2C_CATALOGUE_SOURCES.md`, `5D_D2C_DECISIONS_METIER.md`.

## 1. Statut de chaque élément

| Élément | Statut |
|---|---|
| Architecture `@foret/cubage` + 0036 (choix explicite, barrières, définition du volume, contrôles rejoués) | **validé** (Docker 4/4 dans le périmètre testé) |
| Schaeffer rapide et lent (formules) | **en attente d'arbitrage** (Q-T1, D2C-D6, D2C-D12) ; sources suffisantes pour la formule |
| Cubage à DMM fixe (principe CRPF 2013) | **en attente d'arbitrage** (Q-T3 : entrées manquantes) et de confirmation de A-05 |
| Schaeffer très lent | **en attente de sources** (source primaire) |
| Schaeffer intermédiaire, à deux entrées ; ONF 1980 ; annexes d'aménagement ; Lapasse ; EMERGE | **en attente de sources** |
| Tarifs IGN, Vallet 2006, Longuetaud 2013 | **en attente de sources** (coefficients) ; droits à établir |
| Chaudé, Dagnelie, Algan (tables), Lapasse | **restreint juridiquement** (ouvrages protégés) — voie « barème propre » seulement |
| Formules géométriques de grume | **pas avant arbitrage** + absence de données de grume (`LOG_DATA_NOT_AVAILABLE`) |
| Agrégation par placette, peuplement, UG, propriété | **pas avant arbitrage** (D2C-D1, D2C-D11) ; D2c.4 |
| Stère, produits | **pas avant arbitrage** (D2C-D10) et sources |

## 2. Modèle : familles, tarifs, versions

- Une **méthode** (`methodCode`) = une famille + une source + une définition du volume. Une **version** = un contenu figé
  (formule ou table), ses contrôles et son empreinte. Une correction = nouvelle version ; l'ancienne est ARCHIVED, jamais réécrite.
- Tarifs indexés (Schaeffer) : une méthode par type (rapide, lent…) **et** par nature de calage (Q-T1) ; le numéro est un
  `SELECTION_PARAMETER` fourni dans le choix (D2C-D12), borné par la source (1 à 20 si l'arbitrage retient Massenet).
- Paramètres explicites : toutes les entrées déclarées avec leur unité ; aucun paramètre implicite ; aucune valeur par défaut.
- Fiches DRAFT à créer **après arbitrage** pour chaque méthode de l'audit (§ 6), avec contenu `NOT_LOADED` motivé : elles
  documentent l'existence de la méthode sans permettre de calcul.

## 3. Sélection, recommandation, calcul

- **Sélection manuelle uniquement** (déjà en place) : `inv.volume_method_assignment`, motif obligatoire, immuable.
- **Recommandations non contraignantes** : un futur service peut lister les méthodes compatibles (essence, territoire, domaine,
  entrées disponibles) et afficher les règles de calage sourcées (V50 = H/10…) ; il n'écrit **jamais** de choix.
- Calcul par arbre (arbres relevés) et par classe (diamètre représentatif accepté, D2C-D4) : inchangé.
- Agrégation par essence (en place) ; par placette, peuplement, UG, propriété : orchestrateur D2c.4 après D2C-D11, en
  reliant la campagne au rattachement existant des placettes (sans nouvelle colonne dans 0036 tant que la correspondance
  n'est pas validée).
- Comparaison : `compareCubage` entre simulations du même inventaire, la simulation de référence n'est jamais écrasée
  (exécutions immuables) ; règles de comparabilité selon D2C-D7.
- Données manquantes : motifs `NON_EVALUABLE` existants ; aucune extrapolation hors domaine, aucune interpolation de table.
- Reproductibilité PSG : le document cite l'identifiant d'exécution, les versions de méthode, leurs empreintes et la
  définition du volume. Hors ligne : le moteur est pur (aucun accès réseau) ; les méthodes sont des données locales.

## 4. Extensions de modèle à arbitrer (Q-T3), sans les faire maintenant

1. `InputQuantity` : `MERCHANTABLE_HEIGHT` (hauteur de découpe / décrochement), `GIRTH_1_30` (circonférence mesurée,
   distincte de π·D), `TAPER_PER_METRE` (DMM, paramètre de choix).
2. `VOLUME_KINDS` : valeurs pour « volume aménagement » et « bois d'œuvre à découpe commerciale », ou maintien de `OTHER` + libellé
   (à décider).
3. `TopCut` : découpe en circonférence et « fin bout commercial ».
4. Chaque extension : nouvelle version de `METHOD_CONTENT_SPEC` / `CUBAGE_INPUT_SPEC`, nouvelle migration (0037 ou suivante),
   aucune migration existante modifiée ; rejeu complet des tests SQL D2C, des mutations et de la non-régression en Docker.

## 5. Risque de contournement par `@foret/dendro`

`dendro.computeVolume` → `volume-tariff.selectTariff` choisit automatiquement. Aucun appel de production aujourd'hui.
Options (Q-T5) : (a) règle d'architecture : aucun orchestrateur n'appelle `computeVolume`, contrôle par un test de garde
statique ; (b) dépréciation documentée de la voie volume de `dendro` ; (c) adaptation de `dendro` pour exiger un choix explicite
(touche les empreintes Combes — à éviter). Recommandation : (a) puis (b). Le catalogue 0010 (`ref.volume_tariff_version`) n'est
pas alimenté en tarifs réels : les tarifs réels vont exclusivement dans `ref.volume_method_version` (0036).

## 6. Barèmes propres du gestionnaire

Voie existante : famille `LOCAL_TARIFF` (ou `VOLUME_TABLE`), droits `OWN_DATA` (ou `INTERNAL_USE_GRANTED` sur accord),
statut `PROVIDED_BY_MANAGER`, diffusion `NOT_DIFFUSIBLE` par défaut, portée organisation (jamais plateforme). Provenance exigée
(Q-T4) : intitulé et auteur du document, date telle qu'écrite, page ou feuille, définition du volume (nature, écorce, découpe),
domaine, au moins trois valeurs de contrôle relevées dans le document (pas calculées), nom de la personne qui a saisi et de
celle qui a vérifié. Table saisie cellule par cellule sans interpolation. Tables protégées (Chaudé…) : saisie seulement par
l'utilisateur pour son usage, après arbitrage Q-T6 ; jamais livrées avec l'application.

## 7. Phasage proposé

| Phase | Contenu | Préalable |
|---|---|---|
| R (fait) | audit, recherche, catalogue des sources, décisions | — |
| P1 | arbitrages D2C-D1 à D13, Q-T1 à Q-T6 | réponses de François |
| P2 | re-relevé des URL manquantes ; consultation FAO pp. 104–116, ONF 1980, annexes d'aménagement, RFF hal-03382015 | accès (éventuellement bibliothèque) |
| P3 | fiches DRAFT `NOT_LOADED` de toutes les méthodes | P1 |
| P4 | chargement de Schaeffer rapide et lent (FORMULA) avec contrôles tirés de Massenet pp. 19 et 21 ; passage ACTIVE par acte humain | P1 (Q-T1, D6, D12), vérification humaine des pages |
| P5 | extensions d'entrées (Q-T3) ; cubage à DMM fixe | P1, nouvelle migration, Docker |
| P6 | orchestrateur D2c.4 et agrégats par placette, peuplement, UG, propriété | D2C-D1, D2C-D11 |
| P7 | barèmes propres du gestionnaire | Q-T4, Q-T6 |
| P8 | équations IGN / Vallet / Longuetaud | sources et droits |

## 8. Plan de validation

Deux catégories **séparées et jamais mélangées** :

1. **Données fictives** : méthodes `SYNTHETIC_TEST_ONLY`, interdites au niveau plateforme (0036), marquées dans chaque
   exécution ; servent aux tests de barrières, de mutation et de non-régression. Aucune valeur fictive ne ressemble à un numéro
   de tarif réel présenté comme tel.
2. **Données authentifiées** : valeurs de contrôle relevées dans la source (document, page, ligne), par exemple Massenet p. 19
   (SchR, D = 45, tarifs 1 à 20) et CRPF 2013 (exemples K-05 à K-08). Chaque valeur porte sa référence ; la tolérance est celle de
   l'arrondi imprimé. Un contrôle authentifié qui échoue bloque l'activation (comportement actuel de 0036).

Tests à prévoir par phase : rejeu des contrôles de la source (P4) ; mutations sur coefficients et unités (P4) ; refus des
méthodes B/C/D ; refus d'une définition du volume non précisée (si D2C-D6 b) ; absence de toute sélection automatique (garde
statique Q-T5) ; non-régression complète (Combes, 5C, D2b.1, D2c) en **Docker** — les exécutions locales ne valent pas
validation Docker.

## 9. Chaîne globale

Le cubage ne dépend ni des stations, ni de la pédologie, ni de la flore, ni du SRGS ; il les
alimente seulement via le document PSG. Aucune phase ci-dessus ne touche ces modules. **Le chantier flore reste un travail majeur non terminé**, notamment l'intégration du très grand nombre d'espèces encore
absentes du référentiel ; il conditionne la qualité du diagnostic de station et du PSG, pas le calcul de cubage. Le document
PSG final devra assembler ces chaînes ; le cubage y apparaîtra avec sa méthode, sa version et ses limites.
