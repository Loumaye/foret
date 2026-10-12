-- Empreintes du contenu des tables 4B (données terrain, référentiels, historique) : contrôle qu'aucun
-- calcul 4C ne les modifie. Une ligne « table|lignes|md5 » par table, contenu trié.
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned
SELECT t, n, h FROM (
  SELECT 'inv.inventory_campaign' t, count(*) n, md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) h FROM inv.inventory_campaign x UNION ALL
  SELECT 'inv.stratum', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.stratum x UNION ALL
  SELECT 'inv.plot', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot x UNION ALL
  SELECT 'inv.plot_revision', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot_revision x UNION ALL
  SELECT 'inv.plot_column', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot_column x UNION ALL
  SELECT 'inv.tally', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tally x UNION ALL
  SELECT 'inv.tree_measurement', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tree_measurement x UNION ALL
  SELECT 'inv.species_label', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.species_label x UNION ALL
  SELECT 'inv.species_label_interpretation', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.species_label_interpretation x UNION ALL
  SELECT 'inv.assignment_group', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.assignment_group x UNION ALL
  SELECT 'inv.assignment_target', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.assignment_target x UNION ALL
  SELECT 'inv.plot_calculation_decision', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot_calculation_decision x UNION ALL
  SELECT 'inv.historical_value', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.historical_value x UNION ALL
  SELECT 'inv.import_batch', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.import_batch x UNION ALL
  SELECT 'inv.import_finding', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.import_finding x UNION ALL
  SELECT 'ref.inventory_protocol_version', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.inventory_protocol_version x UNION ALL
  SELECT 'ref.protocol_version_decision', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.protocol_version_decision x UNION ALL
  SELECT 'ref.dbh_class', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.dbh_class x UNION ALL
  SELECT 'ref.dbh_class_convention', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.dbh_class_convention x UNION ALL
  SELECT 'core.declared_stand_description', count(*), md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM core.declared_stand_description x
) s ORDER BY t;
