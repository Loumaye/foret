-- 0022s — SPATIAL (5D-C1). Position propre d'une observation de sol (Point Lambert-93, EPSG:2154), utile quand plusieurs
-- sondages d'une même visite ont des positions distinctes. N'utilise que des objets créés par 0022 ou antérieurs.
-- Statut tant que PostGIS est absent : NOT_EXECUTED_MISSING_POSTGIS.
-- Règles :
--   * SAME_AS_VISIT : aucune géométrie copiée ; la position est lue sur la révision de visite (vue soil_observation_position) ;
--   * MEASURED / ESTIMATED : géométrie propre obligatoire (méthode et source exigées par 0022) ;
--   * DESCRIBED / UNKNOWN : aucune géométrie ; jamais de coordonnées générées depuis un texte ;
--   * les X / Y tels qu'écrits d'une fiche ne sont jamais convertis sans système de coordonnées établi (contrainte 0022).
SET ROLE foret_owner;

ALTER TABLE core.soil_observation DROP CONSTRAINT soil_observation_position_needs_geometry;
ALTER TABLE core.soil_observation ADD COLUMN geom geo.point_l93;
ALTER TABLE core.soil_observation ADD CONSTRAINT soil_observation_position_geometry
  CHECK ((position_status IN ('MEASURED', 'ESTIMATED')) = (geom IS NOT NULL));
CREATE INDEX soil_observation_geom_gix ON core.soil_observation USING gist (geom);
COMMENT ON COLUMN core.soil_observation.geom IS 'Position propre (EPSG:2154) si MEASURED ou ESTIMATED ; NULL sinon (SAME_AS_VISIT : position de la révision de visite, non copiée).';

-- La vue « courante » expose la nouvelle colonne (ajoutée en fin de liste).
CREATE OR REPLACE VIEW core.soil_observation_current WITH (security_invoker = true) AS
  SELECT o.* FROM core.soil_observation o WHERE o.superseded_at IS NULL;

-- Position effective : propre, ou celle de la révision de visite (sans duplication). Aucune position inventée.
CREATE VIEW core.soil_observation_position WITH (security_invoker = true) AS
  SELECT o.id AS soil_observation_id, o.lineage_id, o.position_status,
         CASE o.position_status WHEN 'SAME_AS_VISIT' THEN 'VISIT_REVISION' WHEN 'MEASURED' THEN 'OWN' WHEN 'ESTIMATED' THEN 'OWN' ELSE 'NONE' END AS position_origin,
         CASE o.position_status WHEN 'SAME_AS_VISIT' THEN r.geom WHEN 'MEASURED' THEN o.geom WHEN 'ESTIMATED' THEN o.geom END AS geom
    FROM core.soil_observation o
    LEFT JOIN core.field_visit_revision r ON r.id = o.field_visit_revision_id
   WHERE o.superseded_at IS NULL;
GRANT SELECT ON core.soil_observation_current, core.soil_observation_position TO foret_app;

RESET ROLE;
