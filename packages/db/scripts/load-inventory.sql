-- Chargement d'un inventaire extrait d'un classeur (étape 4B), par le chemin applicatif :
-- rôle foret_app, contexte établi depuis une identité, RLS et audit actifs. Tout ou rien.
-- Ne crée AUCUN rattachement confirmé, aucune décision humaine, aucune position, aucun calcul.
-- Variables : issuer, subject, org, property_name, campaign_code, campaign_label, protocol_code,
--             xlsx_name, xlsx_sha, xlsx_size, psg_storage_key, parser_version.
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null

CREATE TEMP TABLE s_plots (plot_key text, stratum text, block_index int, source_locator text, first_class_label text, first_class_cell text, field_sheet_number_as_written text,
  observed_on text, date_as_written text, commune_as_written text, cadastral_ref_as_written text, remark_as_written text, area_entered_ha text, radius_m_entered text,
  slope_pct_entered text, area_fraction_entered text, area_cell text, area_is_formula text, area_formula text) ON COMMIT DROP;
CREATE TEMP TABLE s_columns (plot_key text, species_label text, source_locator text) ON COMMIT DROP;
CREATE TEMP TABLE s_tallies (plot_key text, species_label text, dbh_class_label text, stem_count int, source_locator text) ON COMMIT DROP;
CREATE TEMP TABLE s_hist (metric_code text, plot_key text, stratum text, species_label text, dbh_class_label text, value text, value_as_cached text, formula text, flags text, source_locator text) ON COMMIT DROP;
CREATE TEMP TABLE s_strata (label text, source_locator text) ON COMMIT DROP;
CREATE TEMP TABLE s_labels (label text) ON COMMIT DROP;
CREATE TEMP TABLE s_interp (label text, aspect text, value text, evidence jsonb) ON COMMIT DROP;
CREATE TEMP TABLE s_pgroups (plot_key text, level text, status text, basis text, rule_code text, evidence jsonb, targets text) ON COMMIT DROP;
CREATE TEMP TABLE s_sgroups (stratum text, level text, status text, basis text, rule_code text, evidence jsonb, targets text) ON COMMIT DROP;
CREATE TEMP TABLE s_findings (code text, severity text, message text, stratum text, plot_key text, evidence jsonb, source_locator text) ON COMMIT DROP;
CREATE TEMP TABLE s_declared (type_code text, label text, area numeric, description text, page int, locator text) ON COMMIT DROP;
CREATE TEMP TABLE s_dvalues (type_code text, quantity text, value numeric, unit text, qualifier text, subject text, page int, locator text, excerpt text) ON COMMIT DROP;

\copy s_plots FROM '__DIR__/plots.csv' WITH (FORMAT csv, HEADER true)
\copy s_columns FROM '__DIR__/plot_columns.csv' WITH (FORMAT csv, HEADER true)
\copy s_tallies FROM '__DIR__/tallies.csv' WITH (FORMAT csv, HEADER true)
\copy s_hist FROM '__DIR__/historical.csv' WITH (FORMAT csv, HEADER true)
\copy s_strata FROM '__DIR__/strata.csv' WITH (FORMAT csv, HEADER true)
\copy s_labels FROM '__DIR__/species_labels.csv' WITH (FORMAT csv, HEADER true)
\copy s_interp FROM '__DIR__/interpretations.csv' WITH (FORMAT csv, HEADER true)
\copy s_pgroups FROM '__DIR__/plot_groups.csv' WITH (FORMAT csv, HEADER true)
\copy s_sgroups FROM '__DIR__/stratum_groups.csv' WITH (FORMAT csv, HEADER true)
\copy s_findings FROM '__DIR__/findings.csv' WITH (FORMAT csv, HEADER true)
\copy s_declared FROM '__DIR__/declared.csv' WITH (FORMAT csv, HEADER true)
\copy s_dvalues FROM '__DIR__/declared_values.csv' WITH (FORMAT csv, HEADER true)

CREATE TEMP TABLE s_ctx ON COMMIT DROP AS
  SELECT p.id AS property_id, p.organization_id,
         (SELECT a.id FROM core.attachment a WHERE a.storage_key = :'psg_storage_key') AS psg_attachment_id
    FROM core.property p WHERE p.name = :'property_name' AND p.archived_at IS NULL;
DO $$
BEGIN
  IF (SELECT count(*) FROM s_ctx) <> 1 THEN RAISE EXCEPTION 'Propriété introuvable ou ambiguë' USING ERRCODE = '22023'; END IF;
  IF (SELECT psg_attachment_id FROM s_ctx) IS NULL THEN RAISE EXCEPTION 'Pièce PSG introuvable' USING ERRCODE = '22023'; END IF;
END $$;

-- Pièce source, campagne, lot ------------------------------------------------------------------
INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity, caption)
SELECT organization_id, 'document', 'import/' || :'xlsx_name', :'xlsx_sha', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', :'xlsx_size'::bigint, 'confidential',
       'Classeur d''inventaire terrain (source de l''étape 4B)' FROM s_ctx;
ALTER TABLE s_ctx ADD COLUMN xlsx_attachment_id uuid, ADD COLUMN campaign_id uuid, ADD COLUMN batch_id uuid;
UPDATE s_ctx SET xlsx_attachment_id = (SELECT id FROM core.attachment WHERE storage_key = 'import/' || :'xlsx_name' AND sha256 = :'xlsx_sha');

INSERT INTO inv.inventory_campaign (organization_id, property_id, code, label, primary_protocol_version_id, source_attachment_id, observed_from, observed_to)
SELECT organization_id, property_id, :'campaign_code', :'campaign_label', NULL, xlsx_attachment_id,
       (SELECT min(nullif(observed_on, '')::date) FROM s_plots), (SELECT max(nullif(observed_on, '')::date) FROM s_plots) FROM s_ctx;
UPDATE s_ctx SET campaign_id = (SELECT id FROM inv.inventory_campaign WHERE code = :'campaign_code' AND property_id = s_ctx.property_id);

INSERT INTO inv.import_batch (organization_id, property_id, campaign_id, source_attachment_id, source_sha256, source_description, parser_name, parser_version)
SELECT organization_id, property_id, campaign_id, xlsx_attachment_id, :'xlsx_sha', 'Classeur « ' || :'xlsx_name' || ' » : toutes les cellules non vides classées (manifest.csv)',
       'tooling/inventory/extract_combes_inventory.py', :'parser_version' FROM s_ctx;
UPDATE s_ctx SET batch_id = (SELECT id FROM inv.import_batch WHERE campaign_id = s_ctx.campaign_id);

-- Strates (une par feuille) --------------------------------------------------------------------
INSERT INTO inv.stratum (organization_id, property_id, campaign_id, label_as_written, protocol_version_id, source_locator, import_batch_id)
SELECT c.organization_id, c.property_id, c.campaign_id, s.label, NULL, s.source_locator, c.batch_id FROM s_strata s, s_ctx c;

-- Libellés d'essence (tels qu'écrits) et interprétations candidates -------------------------------
INSERT INTO inv.species_label (organization_id, label_as_written)
SELECT c.organization_id, l.label FROM s_labels l, s_ctx c
 WHERE NOT EXISTS (SELECT 1 FROM inv.species_label x WHERE x.organization_id = c.organization_id AND x.label_as_written = l.label);
INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, stem_state, status, basis, evidence)
SELECT c.organization_id, sl.id, i.aspect, CASE WHEN i.aspect = 'species' THEN i.value END, CASE WHEN i.aspect = 'stem_state' THEN i.value END, 'candidate', 'deduced', i.evidence
  FROM s_interp i CROSS JOIN s_ctx c JOIN inv.species_label sl ON sl.organization_id = c.organization_id AND sl.label_as_written = i.label
 WHERE NOT EXISTS (SELECT 1 FROM inv.species_label_interpretation x WHERE x.species_label_id = sl.id AND x.aspect = i.aspect
                     AND x.species_code IS NOT DISTINCT FROM CASE WHEN i.aspect = 'species' THEN i.value END
                     AND x.stem_state IS NOT DISTINCT FROM CASE WHEN i.aspect = 'stem_state' THEN i.value END AND x.superseded_at IS NULL);

-- Placettes et révisions --------------------------------------------------------------------------
CREATE TEMP TABLE s_pk (plot_key text PRIMARY KEY, plot_id uuid NOT NULL DEFAULT gen_random_uuid(), revision_id uuid NOT NULL DEFAULT gen_random_uuid(),
                        protocol_version_id uuid, scheme_id uuid, stratum_id uuid) ON COMMIT DROP;
INSERT INTO s_pk (plot_key, protocol_version_id, scheme_id, stratum_id)
SELECT p.plot_key, v.id, v.dbh_class_scheme_id, st.id
  FROM s_plots p CROSS JOIN s_ctx c
  JOIN ref.inventory_protocol_version v ON v.code = :'protocol_code' AND v.organization_id = c.organization_id AND v.status = 'ACTIVE'
   AND v.dbh_class_scheme_id = (SELECT sc.id FROM ref.dbh_class_scheme sc JOIN ref.dbh_class dc ON dc.scheme_id = sc.id
                                 WHERE sc.organization_id = c.organization_id AND sc.code LIKE 'COMBES_GRID_%' AND dc.sort_order = 1 AND dc.label_as_written = p.first_class_label)
  JOIN inv.stratum st ON st.campaign_id = c.campaign_id AND st.label_as_written = p.stratum;
DO $$ BEGIN
  IF (SELECT count(*) FROM s_pk) <> (SELECT count(*) FROM s_plots) THEN RAISE EXCEPTION 'Protocole non résolu pour certaines placettes' USING ERRCODE = '22023'; END IF;
END $$;

INSERT INTO inv.plot (id, organization_id, property_id, campaign_id)
SELECT k.plot_id, c.organization_id, c.property_id, c.campaign_id FROM s_pk k, s_ctx c;

INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, stratum_id, protocol_version_id, protocol_basis, protocol_basis_evidence,
                               field_sheet_number_as_written, observed_on, date_as_written, commune_as_written, cadastral_ref_as_written, remark_as_written,
                               area_entered_ha, radius_m_entered, slope_pct_entered, area_fraction_entered, source_attachment_id, source_locator)
SELECT k.revision_id, c.organization_id, c.property_id, c.campaign_id, k.plot_id, 1, c.batch_id, k.stratum_id, k.protocol_version_id, 'plot_sheet',
       jsonb_build_object('rule', 'première classe imprimée sur la fiche', 'first_class_label', p.first_class_label, 'cell', p.stratum || '!' || p.first_class_cell),
       nullif(p.field_sheet_number_as_written, ''), nullif(p.observed_on, '')::date, nullif(p.date_as_written, ''), nullif(p.commune_as_written, ''),
       nullif(p.cadastral_ref_as_written, ''), nullif(p.remark_as_written, ''),
       nullif(p.area_entered_ha, '')::numeric, nullif(p.radius_m_entered, '')::numeric, nullif(p.slope_pct_entered, '')::numeric, nullif(p.area_fraction_entered, '')::numeric,
       c.xlsx_attachment_id, p.source_locator
  FROM s_plots p JOIN s_pk k USING (plot_key) CROSS JOIN s_ctx c;

INSERT INTO inv.plot_column (organization_id, property_id, plot_revision_id, species_label_id, source_locator)
SELECT c.organization_id, c.property_id, k.revision_id, sl.id, x.source_locator
  FROM s_columns x JOIN s_pk k USING (plot_key) CROSS JOIN s_ctx c
  JOIN inv.species_label sl ON sl.organization_id = c.organization_id AND sl.label_as_written = x.species_label;

INSERT INTO inv.tally (organization_id, property_id, plot_revision_id, species_label_id, dbh_class_id, stem_count, source_locator)
SELECT c.organization_id, c.property_id, k.revision_id, sl.id, dc.id, t.stem_count, t.source_locator
  FROM s_tallies t JOIN s_pk k USING (plot_key) CROSS JOIN s_ctx c
  JOIN inv.species_label sl ON sl.organization_id = c.organization_id AND sl.label_as_written = t.species_label
  JOIN ref.dbh_class dc ON dc.scheme_id = k.scheme_id AND dc.label_as_written = t.dbh_class_label;

-- Valeurs historiques du classeur (couche 2) --------------------------------------------------------
-- Schéma de classes d'une valeur de strate : celui de ses placettes si elles en ont un seul, sinon la grille 10.
CREATE TEMP TABLE s_stratum_scheme ON COMMIT DROP AS
  SELECT stratum_id, CASE WHEN count(DISTINCT scheme_id) = 1 THEN min(scheme_id::text)::uuid END AS scheme_id FROM s_pk GROUP BY stratum_id;
INSERT INTO inv.historical_value (organization_id, property_id, campaign_id, plot_id, stratum_id, metric_code, species_label_id, dbh_class_id, value, value_as_cached, formula, flags, source_locator, import_batch_id)
SELECT c.organization_id, c.property_id, c.campaign_id, k.plot_id, CASE WHEN k.plot_id IS NULL THEN st.id END, h.metric_code,
       CASE WHEN h.species_label <> 'Totale' THEN sl.id END,
       dc.id, nullif(h.value, '')::numeric, CASE WHEN coalesce(h.value_as_cached, '') = '' AND coalesce(h.formula, '') <> '' THEN '' ELSE nullif(h.value_as_cached, '') END, nullif(h.formula, ''),
       h.flags::text[] || CASE WHEN h.species_label = 'Totale' THEN ARRAY['column_totale'] ELSE ARRAY[]::text[] END
                      || CASE WHEN nullif(h.dbh_class_label, '') IS NOT NULL AND dc.id IS NULL THEN ARRAY['class_label:' || h.dbh_class_label] ELSE ARRAY[]::text[] END,
       h.source_locator, c.batch_id
  FROM s_hist h CROSS JOIN s_ctx c
  LEFT JOIN s_pk k ON k.plot_key = nullif(h.plot_key, '')
  LEFT JOIN inv.stratum st ON st.campaign_id = c.campaign_id AND st.label_as_written = nullif(h.stratum, '')
  LEFT JOIN inv.species_label sl ON sl.organization_id = c.organization_id AND sl.label_as_written = nullif(h.species_label, '')
  LEFT JOIN s_stratum_scheme ss ON ss.stratum_id = st.id
  LEFT JOIN ref.dbh_class dc ON dc.label_as_written = nullif(h.dbh_class_label, '')
       AND dc.scheme_id = coalesce(k.scheme_id, ss.scheme_id,
                                   (SELECT id FROM ref.dbh_class_scheme WHERE code = 'COMBES_GRID_10' AND organization_id = c.organization_id));

-- Descriptions déclarées du PSG (13 types) — jamais lues par le moteur ----------------------------
INSERT INTO core.declared_stand_description (organization_id, property_id, source_attachment_id, type_code_as_written, label_as_written, declared_area_ha, description_text, page, locator)
SELECT c.organization_id, c.property_id, c.psg_attachment_id, d.type_code, d.label, d.area, d.description, d.page, d.locator FROM s_declared d, s_ctx c
 WHERE NOT EXISTS (SELECT 1 FROM core.declared_stand_description x WHERE x.property_id = c.property_id AND x.source_attachment_id = c.psg_attachment_id AND x.type_code_as_written = d.type_code);
INSERT INTO core.declared_stand_value (organization_id, property_id, description_id, quantity_as_written, value, unit_as_written, qualifier, subject_as_written, page, locator, excerpt)
SELECT c.organization_id, c.property_id, d.id, v.quantity, v.value, v.unit, v.qualifier, nullif(v.subject, ''), v.page, v.locator, v.excerpt
  FROM s_dvalues v CROSS JOIN s_ctx c
  JOIN core.declared_stand_description d ON d.property_id = c.property_id AND d.source_attachment_id = c.psg_attachment_id AND d.type_code_as_written = v.type_code
 WHERE NOT EXISTS (SELECT 1 FROM core.declared_stand_value x WHERE x.description_id = d.id);

-- Groupes d'affectation (candidate / ambiguous / unknown uniquement) ------------------------------
CREATE TEMP TABLE s_gk (n bigserial, gid uuid NOT NULL DEFAULT gen_random_uuid(), plot_id uuid, stratum_id uuid, level text, status text, basis text, rule_code text, evidence jsonb, targets text) ON COMMIT DROP;
INSERT INTO s_gk (plot_id, level, status, basis, rule_code, evidence, targets)
SELECT k.plot_id, g.level, g.status, g.basis, g.rule_code, g.evidence, nullif(g.targets, '') FROM s_pgroups g JOIN s_pk k USING (plot_key);
INSERT INTO s_gk (stratum_id, level, status, basis, rule_code, evidence, targets)
SELECT st.id, g.level, g.status, g.basis, g.rule_code, g.evidence, nullif(g.targets, '') FROM s_sgroups g CROSS JOIN s_ctx c
  JOIN inv.stratum st ON st.campaign_id = c.campaign_id AND st.label_as_written = g.stratum;
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM s_gk WHERE status NOT IN ('candidate', 'ambiguous', 'unknown')) THEN
    RAISE EXCEPTION 'Un import ne crée que des hypothèses candidate / ambiguous / unknown' USING ERRCODE = '23514';
  END IF;
END $$;
INSERT INTO inv.assignment_group (id, organization_id, property_id, plot_id, stratum_id, level, status, basis, rule_code, evidence, import_batch_id)
SELECT g.gid, c.organization_id, c.property_id, g.plot_id, g.stratum_id, g.level, g.status, g.basis, g.rule_code, g.evidence, c.batch_id FROM s_gk g, s_ctx c;

CREATE TEMP TABLE s_targets ON COMMIT DROP AS
  SELECT g.gid, g.level, t AS target_key FROM s_gk g, unnest(string_to_array(g.targets, ';')) t WHERE g.targets IS NOT NULL;
INSERT INTO inv.assignment_target (organization_id, property_id, group_id, cadastral_parcel_id, forest_parcel_id, management_unit_id, declared_stand_description_id)
SELECT c.organization_id, c.property_id, t.gid,
       CASE WHEN t.level = 'cadastral_parcel' THEN (SELECT cp.id FROM core.cadastral_parcel cp WHERE cp.property_id = c.property_id
                                                     AND cp.commune_name || '|' || cp.section || '|' || cp.number = t.target_key) END,
       CASE WHEN t.level = 'forest_parcel' THEN (SELECT fp.id FROM core.forest_parcel fp WHERE fp.property_id = c.property_id AND fp.code = t.target_key) END,
       CASE WHEN t.level = 'management_unit' THEN (SELECT mu.id FROM core.management_unit mu WHERE mu.property_id = c.property_id AND mu.code = t.target_key) END,
       CASE WHEN t.level = 'declared_stand' THEN (SELECT d.id FROM core.declared_stand_description d WHERE d.property_id = c.property_id AND d.source_attachment_id = c.psg_attachment_id AND d.type_code_as_written = t.target_key) END
  FROM s_targets t, s_ctx c;
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM inv.assignment_target WHERE num_nonnulls(cadastral_parcel_id, forest_parcel_id, management_unit_id, declared_stand_description_id) = 0) THEN
    RAISE EXCEPTION 'Cible d''affectation non résolue' USING ERRCODE = '22023';
  END IF;
END $$;

-- Constats ----------------------------------------------------------------------------------------
INSERT INTO inv.import_finding (organization_id, property_id, campaign_id, plot_id, stratum_id, import_batch_id, code, severity, message, evidence, source_locator)
SELECT c.organization_id, c.property_id, c.campaign_id, k.plot_id, CASE WHEN k.plot_id IS NULL THEN st.id END, c.batch_id, f.code, f.severity, f.message, f.evidence, nullif(f.source_locator, '')
  FROM s_findings f CROSS JOIN s_ctx c
  LEFT JOIN s_pk k ON k.plot_key = nullif(f.plot_key, '')
  LEFT JOIN inv.stratum st ON st.campaign_id = c.campaign_id AND st.label_as_written = nullif(f.stratum, '');

-- Contrôles de complétude avant validation du lot ---------------------------------------------------
DO $$
DECLARE r record;
BEGIN
  SELECT (SELECT count(*) FROM s_plots) AS e_plots, (SELECT count(*) FROM inv.plot_revision pr JOIN s_ctx c ON pr.import_batch_id = c.batch_id) AS d_plots,
         (SELECT count(*) FROM s_tallies) AS e_tallies, (SELECT count(*) FROM inv.tally t JOIN s_pk k ON k.revision_id = t.plot_revision_id) AS d_tallies,
         (SELECT sum(stem_count) FROM s_tallies) AS e_stems, (SELECT sum(t.stem_count) FROM inv.tally t JOIN s_pk k ON k.revision_id = t.plot_revision_id) AS d_stems,
         (SELECT count(*) FROM s_columns) AS e_cols, (SELECT count(*) FROM inv.plot_column x JOIN s_pk k ON k.revision_id = x.plot_revision_id) AS d_cols,
         (SELECT count(*) FROM s_hist) AS e_hist, (SELECT count(*) FROM inv.historical_value h JOIN s_ctx c ON h.import_batch_id = c.batch_id) AS d_hist,
         (SELECT count(*) FROM s_findings) AS e_find, (SELECT count(*) FROM inv.import_finding f JOIN s_ctx c ON f.import_batch_id = c.batch_id) AS d_find
    INTO r;
  IF r.e_plots <> r.d_plots OR r.e_tallies <> r.d_tallies OR r.e_stems <> r.d_stems OR r.e_cols <> r.d_cols OR r.e_hist <> r.d_hist OR r.e_find <> r.d_find THEN
    RAISE EXCEPTION 'Import incomplet : %', row_to_json(r) USING ERRCODE = '22023';
  END IF;
END $$;

UPDATE inv.import_batch b SET status = 'committed', committed_at = now(),
       counts = jsonb_build_object('plots', (SELECT count(*) FROM s_plots), 'plot_columns', (SELECT count(*) FROM s_columns), 'tallies', (SELECT count(*) FROM s_tallies),
                                   'stems', (SELECT sum(stem_count) FROM s_tallies), 'historical_values', (SELECT count(*) FROM s_hist), 'findings', (SELECT count(*) FROM s_findings))
  FROM s_ctx c WHERE b.id = c.batch_id;
UPDATE inv.inventory_campaign SET status = 'imported' WHERE id = (SELECT campaign_id FROM s_ctx);

SELECT b.counts FROM inv.import_batch b JOIN s_ctx c ON b.id = c.batch_id;
COMMIT;
