-- 5D-C2e : écriture d'UNE observation brute de pente (création ou correction) par le chemin applicatif.
-- Rôle foret_app, contexte de l'utilisateur, RLS (écriture exigée sur la propriété). Aucun SECURITY DEFINER ajouté.
-- La base pose lineage_id, recorded_at, recorded_by et, pour une correction, la clôture de la version remplacée
-- (trigger existant core.before_soil_record, 0022). Variables : issuer, subject, org, payload (objet JSON),
-- cols (liste FERMÉE de colonnes, fournie par @foret/slope-entry, jamais par la saisie).
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
\pset tuples_only on
\pset format unaligned
WITH ins AS (
  INSERT INTO core.site_topography_observation (:cols)
  SELECT :cols FROM jsonb_populate_record(NULL::core.site_topography_observation, :'payload'::jsonb)
  RETURNING id, lineage_id, supersedes_id, recorded_at, recorded_by)
SELECT json_build_object('observationId', ins.id, 'lineageId', ins.lineage_id, 'supersedesId', ins.supersedes_id,
                         'recordedAt', ins.recorded_at::text, 'recordedByCurrentUser', ins.recorded_by = app.current_user_id())
  FROM ins;
COMMIT;
