-- 5D-D2c lot M3 : lecture, par le chemin applicatif (foret_app, contexte de l'utilisateur, RLS active), de ce qu'il faut pour la
-- feuille de notation et l'import des notes d'une campagne : la campagne, son échelle de qualité EN VIGUEUR et les arbres des
-- révisions ACTIVES de ses placettes (comme l'orchestrateur), avec leur note EN VIGUEUR (toute échelle). Lecture seule
-- (transaction annulée). Sortie : UN document JSON. Variables : issuer, subject, org, campaign_code.
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
CREATE TEMP TABLE x_c ON COMMIT DROP AS SELECT id, code FROM inv.inventory_campaign WHERE code = :'campaign_code';
SELECT json_build_object(
  'spec', 'grading-sheet-export/1',
  'campaigns', (SELECT count(*) FROM x_c),
  'campaign', (SELECT c.code FROM x_c c WHERE (SELECT count(*) FROM x_c) = 1),
  'scale', (SELECT json_build_object('id', s.id, 'name', s.scale_name, 'grades', s.grades)
              FROM inv.campaign_quality_scale_current s WHERE s.campaign_id = (SELECT id FROM x_c) AND (SELECT count(*) FROM x_c) = 1),
  'trees', coalesce((SELECT json_agg(json_build_object(
       'id', t.id, 'sheet', r.field_sheet_number_as_written, 'ref', t.tree_ref_as_written,
       'species', coalesce((SELECT i.species_code FROM inv.species_label_interpretation i
                             WHERE i.species_label_id = t.species_label_id AND i.aspect = 'species' AND i.status = 'confirmed' AND i.superseded_at IS NULL), sl.label_as_written),
       'dbh_cm', t.dbh_cm,
       'current', (SELECT json_build_object('grade_id', g.id, 'scale_id', g.scale_id, 'code', g.grade_code, 'note', g.note)
                     FROM inv.tree_quality_grade_current g WHERE g.tree_measurement_id = t.id)) ORDER BY t.id)
     FROM inv.plot_active_revision r JOIN inv.tree_measurement t ON t.plot_revision_id = r.id JOIN inv.species_label sl ON sl.id = t.species_label_id
    WHERE r.campaign_id = (SELECT id FROM x_c) AND (SELECT count(*) FROM x_c) = 1), '[]'::json)
);
ROLLBACK;
