-- 0011s — SPATIAL. Position des placettes d'inventaire (Lambert-93), jamais inventée.
-- Remplace la contrainte de 0011 (« aucune position sans PostGIS ») par la cohérence
-- statut ↔ géométrie : position inconnue ⇔ pas de géométrie ; position connue ⇒ source et méthode (0011).

SET ROLE foret_owner;

ALTER TABLE inv.plot_revision DROP CONSTRAINT plot_revision_position_needs_geometry;
ALTER TABLE inv.plot_revision ADD COLUMN geom geo.point_l93;
ALTER TABLE inv.plot_revision ADD CONSTRAINT plot_revision_position_geometry
  CHECK ((position_status = 'unknown') = (geom IS NULL));
CREATE INDEX plot_revision_geom_gix ON inv.plot_revision USING gist (geom);

-- La vue des révisions actives expose aussi la géométrie (colonne ajoutée en fin de liste).
CREATE OR REPLACE VIEW inv.plot_active_revision WITH (security_invoker = true) AS
  SELECT r.* FROM inv.plot_revision r
   WHERE NOT EXISTS (SELECT 1 FROM inv.plot_revision n WHERE n.supersedes_revision_id = r.id);

RESET ROLE;
