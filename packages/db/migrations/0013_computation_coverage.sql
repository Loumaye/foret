-- 0013 — Couverture des résultats agrégés (étape 4C) ; fondement des décisions de version de protocole.
-- Un résultat agrégé (strate, campagne) indique toujours : politique de couverture, statut, nombre de
-- placettes attendues, utilisées, non utilisables, exclues par décision humaine, et le détail des raisons.
-- Une placette inutilisable ne disparaît jamais silencieusement : en politique « strict » (défaut), le
-- résultat est NOT_COMPUTABLE ; « usable_plots_only » doit être demandé explicitement (exécution).

SET ROLE foret_owner;

ALTER TABLE inv.computation_run
  ADD COLUMN coverage_policy text NOT NULL DEFAULT 'strict' CHECK (coverage_policy IN ('strict', 'usable_plots_only'));

ALTER TABLE inv.computation_result
  ADD COLUMN coverage_policy  text CHECK (coverage_policy IN ('strict', 'usable_plots_only')),
  ADD COLUMN coverage_status  text CHECK (coverage_status IN ('complete', 'partial', 'insufficient')),
  ADD COLUMN plots_expected   integer CHECK (plots_expected >= 0),
  ADD COLUMN plots_used       integer CHECK (plots_used >= 0),
  ADD COLUMN plots_unusable   integer CHECK (plots_unusable >= 0),
  ADD COLUMN plots_excluded   integer CHECK (plots_excluded >= 0),
  ADD COLUMN coverage_details jsonb CHECK (coverage_details IS NULL OR jsonb_typeof(coverage_details) = 'array'),
  -- Résultat de placette : pas de couverture ; résultat agrégé : couverture complète obligatoire.
  ADD CONSTRAINT computation_result_coverage_present CHECK (
    (plot_revision_id IS NOT NULL AND coverage_status IS NULL AND plots_expected IS NULL)
    OR (plot_revision_id IS NULL AND coverage_policy IS NOT NULL AND coverage_status IS NOT NULL AND plots_expected IS NOT NULL
        AND plots_used IS NOT NULL AND plots_unusable IS NOT NULL AND plots_excluded IS NOT NULL AND coverage_details IS NOT NULL)),
  ADD CONSTRAINT computation_result_coverage_sum CHECK (plots_expected IS NULL OR plots_used + plots_unusable + plots_excluded = plots_expected),
  ADD CONSTRAINT computation_result_coverage_status CHECK (
    coverage_status IS NULL
    OR (coverage_status = 'complete' AND plots_unusable = 0 AND plots_used > 0)
    OR (coverage_status = 'partial' AND plots_unusable > 0 AND plots_used > 0 AND coverage_policy = 'usable_plots_only')
    OR (coverage_status = 'insufficient' AND status = 'NOT_COMPUTABLE')),
  -- En politique stricte, un résultat agrégé calculé a forcément une couverture complète.
  ADD CONSTRAINT computation_result_strict_complete CHECK (coverage_policy IS DISTINCT FROM 'strict' OR status = 'NOT_COMPUTABLE' OR coverage_status = 'complete'),
  -- Un détail par placette non utilisée (inutilisable ou exclue), avec sa raison.
  ADD CONSTRAINT computation_result_coverage_details CHECK (coverage_details IS NULL OR jsonb_array_length(coverage_details) = plots_unusable + plots_excluded);

-- La politique du résultat est celle de son exécution.
CREATE FUNCTION inv.check_result_policy() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.coverage_policy IS NOT NULL AND NEW.coverage_policy <> (SELECT coverage_policy FROM inv.computation_run WHERE id = NEW.run_id) THEN
    RAISE EXCEPTION 'Politique de couverture du résultat différente de celle de son exécution' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER computation_result_policy BEFORE INSERT ON inv.computation_result FOR EACH ROW EXECUTE FUNCTION inv.check_result_policy();

-- Décisions de version de protocole : fondement explicite. Une règle peut être « inférée de la source »
-- (preuve obligatoire, concordance totale) au lieu d'être une décision humaine ; seule la règle
-- « total de fiche = Σ des colonnes imprimées » (plot_total_semantics) peut l'être : D1/D2 restent humaines.
ALTER TABLE ref.protocol_version_decision
  ADD COLUMN basis    text NOT NULL DEFAULT 'human_decision' CHECK (basis IN ('human_decision', 'inferred_from_source')),
  ADD COLUMN evidence jsonb CHECK (evidence IS NULL OR jsonb_typeof(evidence) = 'object'),
  DROP CONSTRAINT protocol_version_decision_aspect_check,
  ADD CONSTRAINT protocol_version_decision_aspect_check
    CHECK (aspect IN ('empty_cell_semantics', 'slope_correction', 'area_fraction_semantics', 'plot_total_semantics', 'other')),
  ADD CONSTRAINT protocol_version_decision_plot_total_value
    CHECK (aspect <> 'plot_total_semantics' OR value IN ('sum_of_printed_columns', 'unknown')),
  ADD CONSTRAINT protocol_version_decision_evidence_iff_inferred CHECK ((basis = 'inferred_from_source') = (evidence IS NOT NULL)),
  ADD CONSTRAINT protocol_version_decision_inferred_aspect CHECK (basis <> 'inferred_from_source' OR aspect = 'plot_total_semantics'),
  ADD CONSTRAINT protocol_version_decision_inferred_evidence CHECK (
    basis <> 'inferred_from_source'
    OR (evidence ? 'source_sha256' AND evidence ? 'matches' AND evidence ? 'mismatches'
        AND jsonb_typeof(evidence -> 'matches') = 'number' AND jsonb_typeof(evidence -> 'mismatches') = 'number'
        AND (evidence ->> 'matches')::numeric > 0 AND (evidence ->> 'mismatches')::numeric = 0));

RESET ROLE;
