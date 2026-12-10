# Lot 4C-D7 — placettes en pente : ovale tendu selon la fiche de terrain de l'utilisateur (2026-12-10)

Statut : **VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10)** : `run-combes-e2e` de l'utilisateur sur `c05ff02` (34/34, harnais 4/4), preuve `evidence/docker-postgis-4cd7-e2e-2026-12-10/`.

## 1. Décision D6 de l'utilisateur (2026-12-10)

L'utilisateur a déposé dans le projet sa fiche de terrain « Classification » (15:53 UTC) : « Correction de pente = Rayon
initial × Pente en décimale », rayon corrigé = rayon initial + correction (table 0 à 50 % pour 18 m), correctif appliqué
« perpendiculairement », « après correctif, le cercle sera ovale ». Question posée : cette fiche a-t-elle servi sur les
placettes des Combes 2024, avec quel rayon de base ? Réponse (15:59 UTC) : « 1 oui j'ai utiliser ça ».

Retenu (recommandation de l'assistant demandée par l'utilisateur, sans objection) : calculer la surface **réellement
parcourue**, avec le rayon **saisi sur chaque fiche** (17,84 m sur les fiches de septembre ; les fiches de mars à août
portent directement leur surface et ne changent pas).

Cette décision remplace l'hypothèse D3-2 du même jour (rayon corrigé R / √cos θ, surface à plat visée), prise quand la
longueur tendue n'était pas retrouvée.

## 2. Calcul

Placette ovale : R en travers de la pente ; L = R × (1 + pente/100) le long du sol dans le sens de la pente. Projetée à
plat, c'est une ellipse de demi-axes R et L cos θ (θ = atan(pente/100)) : surface π R L cos θ × fraction réalisée.

- Moteur `@foret/inventory-engine` 4c.6 : convention `along_ground_radius_lengthened_by_slope_pct_along_slope_only`,
  méthode `area_oval_lengthened_along_slope_projected` ; pente négative refusée (`SLOPE_NOT_POSITIVE`) ; tests IE04i, IE04j,
  IE41 (17 variantes), IE45.
- `tooling/inventory/combes-referentials.sql` : décision D6 (version 2 du protocole Combes), citation de l'utilisateur.
- La formule du classeur (π (R (1 + pente))² × fraction, cercle entier rallongé, sans projection) n'est pas reprise : elle
  donne (1 + p) √(1 + p²) fois la surface retenue (+5,1 % à 5 %, +22,4 % à 20 %).
- Contrôles : K10, K11 (recalcul Python indépendant), K12 (42 surfaces saisies, 3 cercles, 8 ovales), K27.

## 3. Effet (politique strict, estimateur du rapport)

Seules les 8 placettes en pente (5 à 20 %) changent ; leur surface augmente (à 20 % : 11,7 ares au lieu de 10 × fraction).

| Strate | N/ha avant (D3) | N/ha après (D6) | G/ha après |
|---|---|---|---|
| Aulnaie | 304,5 ± 84,8 | 298,7 ± 82,5 | 12,79 ± 3,55 |
| Futaie adulte de chêne | 361,8 ± 30,8 | 357,6 ± 30,9 | 24,69 ± 1,39 |
| Haut-perchis de robinier | 1 413,5 ± 148,6 | 1 283,9 ± 143,3 | 9,94 ± 1,68 |

Autres strates inchangées. Compositions (parts) quasi inchangées : elles ne dépendent des surfaces que par le poids des
placettes.

## 4. Table pour les inventaires futurs (demande implicite, information)

`tooling/inventory/slope-radius-table.ts --mode oval` : ovale à 10 ares au sol, R en travers, L = R √(1 + p²) dans la
pente (identité géométrique ; `ovalAlongSlopeRadiusM`, tests SR06, SR07). 17,84 m : 18,19 m à 20 %, 18,63 m à 30 %,
19,95 m à 50 %. La fiche de l'utilisateur (R (1 + p)) agrandit la placette au-delà de 10 ares ; ce n'est pas une erreur
tant que le calcul le sait.

## 5. Contrôles locaux (PAS une validation Docker)

`evidence/local-4cd7-2026-12-10/` : unitaires 506/506 ; base 2049/2049 ; concordance 23/23 ; contrôles 4C 39/39 ;
référence dorée régénérée volontairement (34/34).

## 6. Limites

- La pente est celle saisie sur la fiche ; l'orientation de l'ovale sur le terrain n'est pas vérifiable.
- Le rayon de base de la fiche Classification (18 m) n'est pas celui des fiches (17,84 m) : le rayon saisi fait foi.
