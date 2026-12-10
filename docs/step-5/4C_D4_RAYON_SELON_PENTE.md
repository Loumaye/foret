# Lot 4C-D4 — rayon de placette à tendre selon la pente (2026-12-10)

Statut : **IMPLÉMENTÉ ; CONTRÔLES LOCAUX PASS ; DOCKER DE L'UTILISATEUR À FAIRE.**

## Demande

Message de l'utilisateur (2026-12-10, 12:00 UTC) : l'application doit, à partir du pourcentage de pente, donner la taille de
placette à faire. Puis (12:26 UTC) : utiliser la formule de référence trouvée sur Internet.

## Réalisation

- Module pur `packages/inventory-engine/src/slope-radius.ts` :
  - `slopeCorrectedRadiusM(R, pente)` = R / √cos(atan(pente/100)) = R (1 + p²)^¼ : rayon à tendre le long du sol pour que la
    placette couvre à plat la surface π R² (identité géométrique ; même formule que la décision D3-2,
    `4C_D3_DECISIONS_COMBES.md` § 1, sources citées) ;
  - `radiusForAreaM(surface)` = √(surface / π) ; `slopeRadiusTable(R, de, à, pas)`.
  - Entrées invalides refusées (rayon ≤ 0, pente négative ou non numérique, surface ≤ 0, pas nul) ; aucun seuil de pente.
- Outil `tooling/inventory/slope-radius-table.ts` : table CSV pour Excel français (`pente_pct;rayon_a_tendre_m;allongement_cm`),
  rayon par défaut 17,84 m (fiches Combes), ou `--radius`, ou `--area-ha`. Aucune base, aucun écran.
- Tests `packages/inventory-engine/test/slope-radius.test.ts` : SR01 à SR05 (valeurs recalculées indépendamment, surface à plat
  conservée, refus, table).

Extrait (17,84 m à plat) : 10 % → 17,88 m ; 20 % → 18,02 m ; 30 % → 18,23 m ; 50 % → 18,86 m ; 100 % → 21,22 m.

## Contrôles locaux (PAS une validation Docker)

Tests unitaires du dépôt sur le PC : 502/502 ; garde du cœur pur et garde dendro : aucune violation.

## Limites

- Un seul rayon dans toutes les directions (cercle sur la pente). La variante « ellipse » (rallonger seulement dans le sens de
  la pente, R / cos θ) n'est pas proposée ; elle donne la même surface à plat.
- La pente doit être celle du terrain de la placette, en %, mesurée par l'utilisateur.
