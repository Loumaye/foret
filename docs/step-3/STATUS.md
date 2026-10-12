# Étape 3 — Foncier et cartographie : statut

**Étape 3 VALIDÉE par l'utilisateur le 2026-10-03, pour le périmètre couvert par les tests.**
Condition fixée : PostGIS disponible et tests spatiaux réellement exécutés. Remplie par l'exécution Docker Desktop
(PostgreSQL 16 + PostGIS 3.4) du 2026-10-03 : 189/189 contrôles base PASS, S01–S08 + G01–G13 21/21 PASS,
SR01–SR18 18/18 PASS, 17/17 migrations APPLIED. Preuve archivée avec empreintes :
`docs/step-3/evidence/docker-postgis-2026-10-03/` (voir `MANIFEST.md`).

## Couvert et testé

| Élément | Statut | Preuve |
| --- | --- | --- |
| Owner, owner_private, Property, PropertyOwner, PropertyCommitment, PropertyAccess | TESTED | L01–L32 (0006) |
| CadastralParcel (INSEE / préfixe / section / numéro, unicité ; INSEE et préfixe facultatifs si commune nommée) | TESTED | L04–L07, V01–V03 |
| ForestParcel, ManagementUnit, liens UG ↔ cadastre et parcelle forestière ↔ cadastre (même propriété) | TESTED | L08–L10, L14, V06 |
| Accès par propriété (collaborateur, lecture seule), isolement entre organisations | TESTED | L18–L28, V09 |
| Contrôle des surfaces déclarées (écarts affichés, sans seuil) | TESTED | L15–L16 |
| Chargement CSV tout-ou-rien | TESTED | LD01–LD04 (exemple synthétique) |
| Contrôle GeoJSON côté TypeScript (structure, CRS, plausibilité, attributs) | TESTED | GJ01–GJ25 (tests unitaires) |
| Provenance champ par champ, constats de reconstruction, statut de géométrie explicite | TESTED | V01–V09 (0007) |
| Valeurs déclarées par l'utilisateur, clôture tracée des constats | TESTED | U01–U15 (0008) |
| Géométries EPSG:2154 valides, surfaces SIG calculées, index GiST | TESTED (Docker PostGIS) | S01–S08, G01, G13 |
| Recouvrements, trous, débordements, couverture cadastrale | TESTED (Docker PostGIS) | G02–G04, G06–G07 |
| Comparaison surface déclarée / SIG | TESTED (Docker PostGIS) | G05 |
| Géométrie invalide refusée ; réparation seulement si autorisée, consignée et listée à relire | TESTED (Docker PostGIS) | G08, G10, G11, G11a/b |
| Import GeoJSON en base : reprojection EPSG:4326 → 2154, géométrie originale conservée, une ligne par import | TESTED (Docker PostGIS) | G09, G09a/b |
| Isolement des contrôles spatiaux entre organisations | TESTED (Docker PostGIS) | G12 |
| Accès de foret_app à PostGIS, indépendance vis-à-vis du search_path (0008s) | TESTED (Docker PostGIS) | SR01–SR18 |
| Ordre d'application des migrations spatiales | TESTED | `tooling/check-migration-order.ts` |
| Domaine des Combes — partie non spatiale | TESTED (base de développement locale) | 27 parcelles cadastrales, 12 parcelles forestières, 28 liens, 27 UG, 8 liens UG ↔ cadastre, provenance complète, 49 constats ; INSEE 71426 / 71115 sur déclaration utilisateur ; préfixe vide |

Toutes les vérifications spatiales portent sur des géométries **synthétiques** de test (carrés en Lambert-93, polygone WGS84, polygone auto-intersectant).

## Hors périmètre validé

| Élément | Statut | Ce qu'il manque |
| --- | --- | --- |
| **Géométries réelles du Domaine des Combes** (parcelles cadastrales, parcelles forestières, UG) | NOT_STARTED | Un fichier SIG (GeoJSON, Shapefile ou GeoPackage) avec son système de coordonnées. Les cartes annexes du PSG ne sont pas géoréférencées ; aucune géométrie n'a été créée, toutes les entités sont en statut « absent ». |
| Surfaces SIG et écarts déclaré / SIG du Domaine des Combes | NOT_STARTED | Dépend du fichier SIG |
| Rattachement de H 12 et H 40 ; répartition de H 4, H 50, H 51 ; limites des UG dans les parcelles partagées | NOT_STARTED (constats ouverts) | Dépend du fichier SIG ; aucune hypothèse retenue |
| Liens UG ↔ cadastre non déductibles des tableaux du PSG (20 UG sur 27 sans lien ; les 8 liens créés concernent 7 UG) | NOT_STARTED | Dépend du fichier SIG |
| Préfixes cadastraux du Domaine des Combes | Laissé vide (décision utilisateur) | — |
| Import Shapefile / GeoPackage | NOT_STARTED | Seul GeoJSON est importé en base (G09) |
| Carte MapLibre | BLOCKED_BY_ENVIRONMENT | Registre npm inaccessible dans l'environnement de développement |
| Chiffrement de owner_private | NOT_STARTED | Gestion de clés (Phase B) ; aucune donnée personnelle du propriétaire Combes chargée |
| Test dédié au refus d'une incohérence statut ↔ géométrie (0007s) | Contrainte appliquée, refus non testé | À ajouter |
| CI GitHub Actions | WRITTEN_NOT_EXECUTED | — |

## Données encore nécessaires pour le Domaine des Combes

Le fichier SIG des limites, avec son système de coordonnées, une entité par parcelle forestière et si possible par peuplement, portant les codes du PSG (1 à 9, 10A, 10B, 10C ; types 1 à 13). Import : `@foret/geo-import` puis `core.import_geojson_polygon`.

## Relancer les tests avec PostGIS

`docs/postgis-docker/WINDOWS.md` ; validation : `node tooling/verify-spatial.ts` (21/21 + 18/18, 0 FAIL).
