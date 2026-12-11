# PSG-G12 — Visite de terrain par unité pour les rubriques 2.4 et 5.5 : CADRAGE (2026-12-11)

**Statut : PROPOSÉ, en attente de l'accord de François. Aucune implémentation.**

> Mise à jour du 2026-12-11 : cadrage accepté par François à 12 h 12 (Paris) ; réalisé le même jour, voir
> [PSG_G12_VISITE_TERRAIN.md](PSG_G12_VISITE_TERRAIN.md) (écarts au cadrage en section 3). Le texte ci-dessous est conservé tel quel.

## 1. Point de départ

Le brouillon v15 des Combes compte 21 rubriques remplies, 4 partielles et 2 à compléter
(`data/combes/psg-2026-12-10/PSG_Combes_brouillon_v15_manifest.json`, hors git). Ce qui manque :

| Rubrique | Manque | Qui peut le fournir |
| --- | --- | --- |
| SIG, 1.1, A1 | identité, signature et date du propriétaire | François seul (données personnelles) |
| 4.4 | classement des types dans la nomenclature du formulaire ; classe de hauteur proposée d'après le LiDAR à confirmer | François (décision) |
| 2.4 | espèces végétales caractéristiques | observation de terrain ; l'ancien PSG ne cite que le genêt, le bouleau et le tremble comme concurrents |
| 5.5 | unité stationnelle de chaque unité de gestion, et relevé du guide du Morvan vérifié | observation de terrain, puis choix de François avec la clé du guide |

Les deux rubriques à compléter dépendent donc d'une visite de terrain que l'application ne peut pas remplacer : elle ne
détermine pas la station et n'interprète pas la flore, faute de règles validées (module flore très loin d'être terminé).

## 2. Proposition

Préparer la visite, puis en exploiter le résultat dans le brouillon, sans rien déduire à la place du rédacteur.

1. **Fiche de terrain imprimable, une page par unité de gestion (13 unités)** : code, surface, type de peuplement,
   hauteur LiDAR, carte de situation ; cases d'observation du sol à la tarière (profondeur d'arrêt, texture par
   horizon, taches d'hydromorphie et profondeur d'apparition, effervescence à l'acide, charge en cailloux) ; position
   topographique ; liste d'espèces à cocher avec classe d'abondance, et lignes libres. La liste d'espèces reprend les
   noms botaniques utiles à la clé du guide du Morvan (usage personnel, régime Q5 du cadrage 5D-C3a : la fiche n'est pas
   exportée hors du poste) ; aucun extrait de texte ou de tableau du guide n'est recopié.
2. **Fiche de saisie Excel** : feuilles « Flore » (unité, espèce telle qu'écrite, abondance, date, observateur) et
   « Sol » (mêmes champs que la fiche de terrain). Les écrans de saisie G9 lisent et écrivent ces feuilles.
3. **Générateur** :
   - 2.4 remplie à partir des espèces saisies, par unité, telles qu'écrites, avec la date et l'observateur. Une visite
     entre novembre et février est signalée comme hivernale, donc incomplète pour la strate herbacée. Sans saisie, la
     rubrique reste « à compléter ».
   - 5.5 : règle G6 inchangée (remplie quand toutes les unités ont une station saisie par le rédacteur et que le relevé
     du guide est vérifié). À côté de chaque unité, le brouillon rappelle les observations saisies, pour relecture.
4. **Feuille de vérification du relevé du guide** (13 unités stationnelles, essences par objectif, page) pour que
   François coche ce qu'il a contrôlé ; le relevé passe à « vérifié » seulement sur sa saisie.

## 3. Hors périmètre

Pas de détermination automatique de la station, pas de calcul d'indice floristique ou pédologique bloqué (Bruand, D-19,
RP 2008), pas de nouvelle migration ni de table de flore en base (5D-B1 reste non commencé), pas d'interface autre que
les écrans locaux G9 existants.

## 4. Critères d'acceptation

- Fiche de terrain générée pour les 13 unités des Combes, une page chacune, sans texte recopié du guide.
- Lecture et écriture des feuilles « Flore » et « Sol » testées (valeurs inconnues refusées et listées, jamais corrigées).
- 2.4 : remplie seulement depuis des saisies ; mention hivernale testée ; « à compléter » sans saisie.
- 5.5 : comportement G6 conservé (tests existants PASS) ; observations rappelées par unité.
- Tests du générateur : 65 existants + nouveaux, tous PASS en local. Pas de validation Docker possible pour ce
  périmètre (outil local hors base), comme les lots G1 à G11.

## 5. Preuves prévues

`docs/step-5/PSG_G12_VISITE_TERRAIN.md`, journal des tests dans `docs/step-5/evidence/local-psg-g12-*/`, ligne STATUS.
Fiches des Combes générées hors git (`data/combes/`).

## 6. Dépendances côté François

La visite elle-même ; la vérification du relevé du guide ; les rubriques SIG, 1.1, A1 et 4.4, qui ne demandent que lui.
