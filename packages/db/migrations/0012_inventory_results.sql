-- 0012 — Exécutions de calcul et résultats (couche 3), validations humaines (couche 4),
-- comparaison avec les valeurs Excel historiques (sans verdict).
--
-- inputs_hash = SHA-256(inputs_canonical) : uniquement les dépendances mathématiques, désignées par
-- leur contenu (aucun UUID, auteur ni horodatage). L'audit (UUID, auteurs, dates, motifs) est dans
-- provenance_snapshot. Spécification : docs/step-4/4A_SCHEMA_PROPOSE.md, § 3bis et § 7.3.

SET ROLE foret_owner;

CREATE TABLE inv.computation_run (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id        uuid NOT NULL,
  property_id            uuid NOT NULL,
  campaign_id            uuid NOT NULL,
  engine_version         text NOT NULL CHECK (length(btrim(engine_version)) > 0),
  hash_spec_version      text NOT NULL CHECK (hash_spec_version = 'inputs-v1'),
  inputs_canonical       text NOT NULL,
  inputs_hash            char(64) NOT NULL,
  provenance_snapshot    jsonb NOT NULL CHECK (jsonb_typeof(provenance_snapshot) = 'object'),
  requested              jsonb NOT NULL CHECK (jsonb_typeof(requested) = 'object'),
  dbh_class_convention_id uuid REFERENCES ref.dbh_class_convention(id),
  hdom_definition_id     uuid REFERENCES ref.hdom_definition(id),
  tariff_version_ids     uuid[] NOT NULL DEFAULT '{}',
  created_by             uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  created_at             timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  UNIQUE (id, campaign_id),
  CHECK (inputs_hash = encode(sha256(convert_to(inputs_canonical, 'UTF8')), 'hex')),
  CHECK (inputs_canonical::jsonb ? 'spec')
);

-- Référentiels utilisés par une exécution : ACTIVE, visibles, plateforme ou même organisation.
CREATE FUNCTION inv.check_run_refs() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE t uuid;
BEGIN
  IF current_user = 'foret_app' THEN NEW.created_by := app.current_user_id(); END IF;
  PERFORM ref.check_same_scope('dbh_class_convention', NEW.dbh_class_convention_id, NEW.organization_id);
  PERFORM ref.check_active('dbh_class_convention', NEW.dbh_class_convention_id);
  PERFORM ref.check_same_scope('hdom_definition', NEW.hdom_definition_id, NEW.organization_id);
  PERFORM ref.check_active('hdom_definition', NEW.hdom_definition_id);
  FOREACH t IN ARRAY NEW.tariff_version_ids LOOP
    PERFORM ref.check_same_scope('volume_tariff_version', t, NEW.organization_id);
    PERFORM ref.check_active('volume_tariff_version', t);
  END LOOP;
  RETURN NEW;
END $$;
CREATE TRIGGER computation_run_refs BEFORE INSERT ON inv.computation_run FOR EACH ROW EXECUTE FUNCTION inv.check_run_refs();

CREATE TABLE inv.computation_result (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id        uuid NOT NULL,
  property_id            uuid NOT NULL,
  campaign_id            uuid NOT NULL,
  run_id                 uuid NOT NULL,
  plot_revision_id       uuid,
  stratum_id             uuid,
  metric_code            text NOT NULL REFERENCES ref.metric(code),
  estimator_id           uuid REFERENCES ref.estimator_definition(id),
  species_label_id       uuid,
  species_code           text REFERENCES ref.species(stable_code),
  stem_state             text CHECK (stem_state IN ('live', 'dead_standing')),
  dbh_class_id           uuid REFERENCES ref.dbh_class(id),
  status                 text NOT NULL CHECK (status IN ('COMPUTED', 'NOT_COMPUTABLE')),
  value                  numeric,
  unit                   text REFERENCES ref.unit(code),
  reason_code            text CHECK (reason_code ~ '^[A-Z][A-Z0-9_]*$'),
  method_code            text NOT NULL CHECK (method_code ~ '^[a-z][a-z0-9_]*$'),
  input_provenance       jsonb NOT NULL CHECK (jsonb_typeof(input_provenance) IN ('object', 'array')),
  -- Incertitude produite par le moteur
  uncertainty_status     text NOT NULL DEFAULT 'not_computed' CHECK (uncertainty_status IN ('computed', 'not_computed', 'not_applicable')),
  standard_error         numeric CHECK (standard_error >= 0),
  ci_lower               numeric,
  ci_upper               numeric,
  ci_level               numeric CHECK (ci_level > 0 AND ci_level < 1),
  uncertainty_method     text,
  uncertainty_parameters jsonb CHECK (uncertainty_parameters IS NULL OR jsonb_typeof(uncertainty_parameters) = 'object'),
  n_plots                integer CHECK (n_plots >= 0),
  created_at             timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (run_id, campaign_id) REFERENCES inv.computation_run (id, campaign_id),
  FOREIGN KEY (plot_revision_id, campaign_id) REFERENCES inv.plot_revision (id, campaign_id),
  FOREIGN KEY (stratum_id, campaign_id) REFERENCES inv.stratum (id, campaign_id),
  FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label (id, organization_id),
  CHECK (num_nonnulls(plot_revision_id, stratum_id) <= 1),
  CHECK ((status = 'COMPUTED') = (value IS NOT NULL AND unit IS NOT NULL)),
  CHECK ((status = 'NOT_COMPUTABLE') = (reason_code IS NOT NULL)),
  CHECK ((ci_lower IS NULL) = (ci_upper IS NULL) AND (ci_lower IS NULL) = (ci_level IS NULL)),
  CHECK (ci_lower IS NULL OR ci_lower <= ci_upper),
  CHECK (uncertainty_status = 'computed' OR (standard_error IS NULL AND ci_lower IS NULL AND uncertainty_method IS NULL AND uncertainty_parameters IS NULL)),
  CHECK (uncertainty_status <> 'computed' OR (status = 'COMPUTED' AND coalesce(length(btrim(uncertainty_method)), 0) > 0 AND (standard_error IS NOT NULL OR ci_lower IS NOT NULL)))
);

-- Garde-fous : G/ha, Dg, part en G exigent une convention de classes ACTIVE (sauf méthode « tree_… ») ; Hdom une définition ;
-- volume au moins une version de tarif ACTIVE ; estimateur visible et ACTIVE.
CREATE FUNCTION inv.check_result() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r inv.computation_run%ROWTYPE;
BEGIN
  SELECT * INTO r FROM inv.computation_run WHERE id = NEW.run_id;
  PERFORM ref.check_same_scope('estimator_definition', NEW.estimator_id, NEW.organization_id);
  PERFORM ref.check_active('estimator_definition', NEW.estimator_id);
  IF NEW.status = 'COMPUTED' THEN
    -- Sur des comptages par classe, G et Dg exigent une convention ACTIVE ; seules les méthodes
    -- fondées sur des diamètres mesurés arbre par arbre (method_code « tree_… ») en sont dispensées.
    IF NEW.metric_code IN ('g_ha', 'dg', 'share_g') AND r.dbh_class_convention_id IS NULL AND NEW.method_code NOT LIKE 'tree\_%' THEN
      RAISE EXCEPTION '% calculé sans convention de classes ACTIVE (DBH_CLASS_CONVENTION_NOT_VALIDATED)', NEW.metric_code USING ERRCODE = '23514';
    END IF;
    IF NEW.metric_code = 'hdom' AND r.hdom_definition_id IS NULL THEN
      RAISE EXCEPTION 'Hdom calculée sans définition de Hdom (NO_HDOM_DEFINITION)' USING ERRCODE = '23514';
    END IF;
    IF NEW.metric_code = 'v_ha' AND cardinality(r.tariff_version_ids) = 0 THEN
      RAISE EXCEPTION 'Volume calculé sans tarif ACTIVE (NO_ACTIVE_TARIFF)' USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER computation_result_check BEFORE INSERT ON inv.computation_result FOR EACH ROW EXECUTE FUNCTION inv.check_result();

CREATE TABLE inv.result_validation (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  result_id       uuid REFERENCES inv.computation_result(id),
  run_id          uuid REFERENCES inv.computation_run(id),
  decision        text NOT NULL CHECK (decision IN ('validated', 'rejected', 'needs_review')),
  note            text NOT NULL CHECK (length(btrim(note)) > 0),
  basis           text NOT NULL DEFAULT 'human_decision' CHECK (basis = 'human_decision'),
  decided_by      uuid NOT NULL REFERENCES core.app_user(id),
  decided_at      timestamptz NOT NULL,
  superseded_at   timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  CHECK (num_nonnulls(result_id, run_id) = 1)
);
CREATE TRIGGER result_validation_stamp BEFORE INSERT ON inv.result_validation FOR EACH ROW EXECUTE FUNCTION inv.stamp_decision();
CREATE TRIGGER result_validation_frozen BEFORE UPDATE OR DELETE ON inv.result_validation FOR EACH ROW EXECUTE FUNCTION inv.allow_only_supersede();

CALL inv.make_immutable('computation_run');
CALL inv.make_immutable('computation_result');

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['computation_run', 'computation_result', 'result_validation'] LOOP
    CALL inv.setup_property_table(t);
  END LOOP;
END $$;

-- Comparaison valeur Excel ↔ valeur recalculée : côte à côte, écart, sans verdict.
-- Correspondances de métriques explicites ; une valeur historique sans correspondance n'apparaît pas.
CREATE VIEW inv.historical_comparison WITH (security_invoker = true) AS
  WITH map(historical_metric, result_metric) AS (VALUES ('plot_area_ha', 'area'), ('n_ha', 'n_ha'))
  SELECT h.campaign_id, h.plot_id, h.stratum_id, h.metric_code AS historical_metric, h.value AS historical_value,
         h.source_locator AS historical_locator, h.flags AS historical_flags,
         r.run_id, r.metric_code AS result_metric, r.status AS result_status, r.value AS result_value,
         r.reason_code, r.method_code,
         CASE WHEN r.status = 'COMPUTED' AND h.value IS NOT NULL THEN r.value - h.value END AS difference
    FROM inv.historical_value h
    JOIN map ON map.historical_metric = h.metric_code
    JOIN inv.computation_result r ON r.metric_code = map.result_metric AND r.campaign_id = h.campaign_id
     AND r.species_label_id IS NOT DISTINCT FROM h.species_label_id
     AND r.dbh_class_id IS NOT DISTINCT FROM h.dbh_class_id
     AND r.stratum_id IS NOT DISTINCT FROM h.stratum_id
     AND ((h.plot_id IS NULL AND r.plot_revision_id IS NULL)
          OR EXISTS (SELECT 1 FROM inv.plot_revision pr WHERE pr.id = r.plot_revision_id AND pr.plot_id = h.plot_id));
GRANT SELECT ON inv.historical_comparison TO foret_app;

RESET ROLE;
