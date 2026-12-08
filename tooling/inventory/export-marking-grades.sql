-- 5D-D2c lot M2 : export de l'échelle de qualité EN VIGUEUR d'une campagne et des notes EN VIGUEUR de ses arbres, lu par le chemin
-- applicatif (foret_app, contexte de l'utilisateur, RLS active). Lecture seule (transaction annulée). Sortie : UN document JSON.
-- Variables : issuer, subject, org, campaign_code. Aucune valeur supposée : pas d'échelle → « scale » nul.
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
SELECT json_build_object(
  'spec', 'marking-grades-export/1',
  'campaign', (SELECT c.code FROM inv.inventory_campaign c WHERE c.code = :'campaign_code'),
  'scale', (SELECT json_build_object('id', s.id, 'name', s.scale_name, 'grades', s.grades, 'declared_at', s.declared_at, 'reason', s.reason)
              FROM inv.campaign_quality_scale_current s JOIN inv.inventory_campaign c ON c.id = s.campaign_id WHERE c.code = :'campaign_code'),
  'grades', coalesce((SELECT json_agg(json_build_object('tree_id', g.tree_measurement_id, 'scale_id', g.scale_id, 'grade_code', g.grade_code) ORDER BY g.tree_measurement_id)
              FROM inv.tree_quality_grade_current g JOIN inv.inventory_campaign c ON c.id = g.campaign_id WHERE c.code = :'campaign_code'), '[]'::json)
);
ROLLBACK;
