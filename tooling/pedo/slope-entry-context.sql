-- 5D-C2e : lecture du contexte d'une saisie ou d'une correction d'observation de pente (LECTURE SEULE).
-- Chemin applicatif : rôle foret_app, contexte de l'utilisateur, RLS et habilitation par propriété. Seuls les éléments
-- VISIBLES par l'utilisateur et rattachés à la propriété demandée sont rendus ; rien n'est écrit (ROLLBACK final).
-- Variables (texte vide = non fourni ; identifiants déjà contrôlés par la couche TypeScript) :
--   issuer, subject, org, property, mu, revision, attachment, soil, target.
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
\pset tuples_only on
\pset format unaligned
WITH p AS (SELECT pr.id FROM core.property pr WHERE pr.id = :'property'::uuid),
     tgt AS (SELECT t.* FROM core.site_topography_observation t WHERE t.id = NULLIF(:'target', '')::uuid AND t.property_id = (SELECT id FROM p))
SELECT json_build_object(
  'organizationId', :'org',
  'propertyVisible', EXISTS (SELECT 1 FROM p),
  'propertyWritable', EXISTS (SELECT 1 FROM p) AND app.can_access_property(:'property'::uuid, 'write'),
  'muVersion', (SELECT json_build_object('id', v.id, 'code', v.code, 'active', v.superseded_at IS NULL, 'closed', v.valid_to IS NOT NULL)
                  FROM core.management_unit_version v WHERE v.id = NULLIF(:'mu', '')::uuid AND v.property_id = (SELECT id FROM p)),
  'revision', (SELECT json_build_object('id', r.id, 'visitId', r.visit_id, 'revisionNo', r.revision_no,
                                        'active', EXISTS (SELECT 1 FROM core.field_visit_active_revision a WHERE a.id = r.id))
                 FROM core.field_visit_revision r WHERE r.id = NULLIF(:'revision', '')::uuid AND r.property_id = (SELECT id FROM p)),
  'attachmentVisible', EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = NULLIF(:'attachment', '')::uuid),
  'soilObservation', (SELECT json_build_object('id', s.id, 'active', s.superseded_at IS NULL)
                        FROM core.soil_observation s WHERE s.id = NULLIF(:'soil', '')::uuid AND s.property_id = (SELECT id FROM p)),
  -- Ligne complète de l'observation visée par une correction ; nombres rendus en texte (aucune perte de précision).
  'target', (SELECT json_build_object(
                'row', (SELECT jsonb_object_agg(e.key, CASE WHEN jsonb_typeof(e.value) = 'number' THEN to_jsonb(e.value #>> '{}') ELSE e.value END)
                          FROM jsonb_each(to_jsonb(tgt)) e),
                'active', tgt.superseded_at IS NULL,
                'currentId', (SELECT c.id FROM core.site_topography_observation c WHERE c.lineage_id = tgt.lineage_id AND c.superseded_at IS NULL))
               FROM tgt)
);
ROLLBACK;
