-- Sonde 5D-S1 — inventaire (inv.before_stand_record), observations C1 (pièces sources), versions et successions d'UG,
-- visibilité des liens de pièces jointes, types de liens non vérifiés. Chemin applicatif réel. Transaction annulée.
\set ON_ERROR_STOP 1
\pset format unaligned
\pset tuples_only on
BEGIN;
CREATE FUNCTION pg_temp.try(p text) RETURNS text LANGUAGE plpgsql AS $$
BEGIN EXECUTE p; RETURN 'NO_ERROR'; EXCEPTION WHEN OTHERS THEN RETURN SQLSTATE || ' ' || SQLERRM; END $$;
CREATE FUNCTION pg_temp.n(t text) RETURNS text LANGUAGE sql AS $$
  SELECT regexp_replace(t, '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', '<uuid>', 'g') $$;
CREATE FUNCTION pg_temp.t(p text) RETURNS text LANGUAGE sql AS $$ SELECT left(pg_temp.n(pg_temp.try(p)), 220) $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pg_temp TO foret_app;
\i :fixture
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

\echo '[I1] inv.before_stand_record — état cité par une observation (Carol, PA1) : inexistant | actif de B | actif de PA2 (non autorisée) | remplacé de PA2'
SELECT pg_temp.t(format($i$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', %L, 'STAND', 'x', 'LOW')$i$, s))
  FROM unnest(ARRAY['5e230000-0000-0000-0000-0000000000ff', '5e230000-0000-0000-0000-0000000000b1', '5e230000-0000-0000-0000-0000000000a2', '5e230000-0000-0000-0000-0000000000a3']) s;
\echo '[I2] inv.before_stand_record — correction d''un état (Carol, PA1, supersedes_id) : inexistant | actif de B | actif de PA2 | remplacé de PA2'
SELECT pg_temp.t(format($i$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, supersedes_id, supersede_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-02', 'LOW', %L, 'sonde')$i$, s))
  FROM unnest(ARRAY['5e230000-0000-0000-0000-0000000000ff', '5e230000-0000-0000-0000-0000000000b1', '5e230000-0000-0000-0000-0000000000a2', '5e230000-0000-0000-0000-0000000000a3']) s;
\echo '[I3] inv.before_stand_record — pièce source d''un état (Carol, PA1) : inexistante | de B | confidentielle de A (invisible) | publique de A'
SELECT pg_temp.t(format($i$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-03', 'LOW', %L)$i$, s))
  FROM unnest(ARRAY['10000000-0000-0000-0000-0000000000ff', '10000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-0000000000a1']) s;
\echo '[I4] inv.before_stand_record — libellé d''espèce cité (Carol, PA1) : inexistant | de B avec son texte exact | de B avec un autre texte'
SELECT pg_temp.t(format($i$INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, role, species_label_id, species_label_as_written, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e230000-0000-0000-0000-0000000000a1', 'MAIN', %L, %L, 'LOW')$i$, s[1], s[2]))
  FROM (VALUES (ARRAY['5e240000-0000-0000-0000-0000000000ff', 'Chêne secret de B']), (ARRAY['5e240000-0000-0000-0000-0000000000b1', 'Chêne secret de B']), (ARRAY['5e240000-0000-0000-0000-0000000000b1', 'Autre texte'])) v(s);
\echo '[I5] inv : la même tentative par un gestionnaire de B déclarant l''organisation A (Bob) : état inexistant | état de A'
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT pg_temp.t(format($i$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', %L, 'STAND', 'x', 'LOW')$i$, s))
  FROM unnest(ARRAY['5e230000-0000-0000-0000-0000000000ff', '5e230000-0000-0000-0000-0000000000a1']) s;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

\echo '[S1] core.before_soil_record — pièce source (Carol, PA1) : soil_observation, soil_measurement, site_topography_observation ; inexistante | de B | confidentielle de A | publique de A'
SELECT 'soil_observation : ' || pg_temp.t(format($i$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-03', 'LOW', %L)$i$, s))
  FROM unnest(ARRAY['10000000-0000-0000-0000-0000000000ff', '10000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-0000000000a1']) s;
SELECT 'site_topography_observation : ' || pg_temp.t(format($i$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, slope_value, slope_unit, slope_method, confidence, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', 'x', '2026-05-03', 10, 'deg', 'MAP', 'LOW', %L)$i$, s))
  FROM unnest(ARRAY['10000000-0000-0000-0000-0000000000ff', '10000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-0000000000a1']) s;

\echo '[U1] core.before_mu_version — version remplacée (Carol, PA1) : inexistante | active de B | remplacée de B | active de PA2 | remplacée de PA2'
SELECT pg_temp.t(format($i$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e202000-0000-0000-0000-0000000000a1', '5e201000-0000-0000-0000-0000000000a1', 1, 2, '2020-01-01', 'U1', 'document', %L, 1, 'sonde')$i$, s))
  FROM unnest(ARRAY['5e210000-0000-0000-0000-0000000000ff', '5e210000-0000-0000-0000-0000000000b1', '5e210000-0000-0000-0000-0000000000b0', '5e210000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a0']) s;
\echo '[U2] core.after_mu_succession — succession remplacée (Carol, PA1) : inexistante | de B | de PA2'
SELECT pg_temp.t(format($i$INSERT INTO core.management_unit_succession (organization_id, property_id, kind, justification, basis, supersedes_succession_id, supersede_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', 'rectification', 'sonde', 'document', %L, 'sonde')$i$, s))
  FROM unnest(ARRAY['5e250000-0000-0000-0000-0000000000ff', '5e250000-0000-0000-0000-0000000000b1', '5e250000-0000-0000-0000-0000000000a2']) s;

\echo '[L1] Liens de pièces jointes lisibles par Carol (collaboratrice) : vers la pièce confidentielle | vers un objet de PA2 | vers sa propriété (total)'
SELECT (SELECT count(*) FROM core.attachment_link WHERE attachment_id = '10000000-0000-0000-0000-0000000000a2') || ' | '
    || (SELECT count(*) FROM core.attachment_link WHERE entity_id IN ('5e220000-0000-0000-0000-0000000000a2', '5e230000-0000-0000-0000-0000000000a2')) || ' | '
    || (SELECT count(*) FROM core.attachment_link WHERE entity_id IN ('5e220000-0000-0000-0000-0000000000a1', '5e230000-0000-0000-0000-0000000000a1'));
SELECT 'détail lisible : ' || string_agg(entity_type || '→' || left(attachment_id::text, 8) || '…' || right(attachment_id::text, 2), ', ' ORDER BY entity_type, attachment_id) FROM core.attachment_link WHERE entity_id::text LIKE '5e2%';
\echo '[L2] Pièce confidentielle et objet de PA2 eux-mêmes lisibles par Carol ?'
SELECT (SELECT count(*) FROM core.attachment WHERE id = '10000000-0000-0000-0000-0000000000a2') || ' | ' || (SELECT count(*) FROM core.soil_observation WHERE id = '5e220000-0000-0000-0000-0000000000a2');
\echo '[L3] Types non vérifiés (property, management_unit) : Carol lie la pièce publique à une propriété inexistante | de B | PA2 ; à une UG inexistante | de B'
SELECT pg_temp.t(format($i$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', %L, %L)$i$, s[1], s[2]))
  FROM (VALUES (ARRAY['property', '5e200000-0000-0000-0000-0000000000ff']), (ARRAY['property', '5e200000-0000-0000-0000-0000000000b1']), (ARRAY['property', '5e200000-0000-0000-0000-0000000000a2']),
               (ARRAY['management_unit', '5e202000-0000-0000-0000-0000000000ff']), (ARRAY['management_unit', '5e202000-0000-0000-0000-0000000000b1'])) v(s);
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT 'liens vers des objets de B lisibles par Bob (dont ceux posés par Carol dans A) : ' || count(*) FROM core.attachment_link WHERE entity_id::text LIKE '5e2%b1';
ROLLBACK;
