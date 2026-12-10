-- Lot 5D-C3c : observation de la décision DC3-01 sur la base Combes (lecture seule, super-utilisateur).
-- Produit un objet JSON sans identifiant ni horodatage (comparable entre deux reconstructions).
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned
SELECT jsonb_build_object(
  'decisions', (SELECT coalesce(jsonb_agg(jsonb_build_object(
      'rule_code', r.code, 'rule_family', v.rule_family, 'normative_force', v.normative_force, 'rule_kind', v.rule_kind,
      'version', v.version, 'version_status', v.status, 'review_status', v.review_status,
      'statement', v.statement_as_written, 'motive', d.motive, 'effective_from', v.effective_from::text,
      'property', p.name, 'decided_by', u.auth_subject, 'superseded', d.superseded_at IS NOT NULL,
      'audit_insert_actors', (SELECT coalesce(jsonb_agg(DISTINCT au.auth_subject), '[]'::jsonb)
                                FROM audit.audit_event e JOIN core.app_user au ON au.id = e.actor_user_id
                               WHERE e.table_schema = 'corpus' AND e.table_name = 'manager_decision'
                                 AND e.operation = 'INSERT' AND e.row_id = d.id::text),
      'audit_insert_events', (SELECT count(*) FROM audit.audit_event e
                               WHERE e.table_schema = 'corpus' AND e.table_name = 'manager_decision'
                                 AND e.operation = 'INSERT' AND e.row_id = d.id::text))
      ORDER BY r.code, v.version), '[]'::jsonb)
    FROM corpus.manager_decision d
    JOIN corpus.rule_version v ON v.id = d.rule_version_id
    JOIN corpus.rule r ON r.id = v.rule_id
    LEFT JOIN core.property p ON p.id = d.property_id
    JOIN core.app_user u ON u.id = d.decided_by),
  'station_terms', (SELECT count(*) FROM corpus.term WHERE term_kind = 'station'),
  'rule_station_rows', (SELECT count(*) FROM corpus.rule_station),
  'rules_outside_manager_family', (SELECT count(*) FROM corpus.rule WHERE rule_family <> 'manager_decision'));
