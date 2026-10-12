-- 0004b — Seed des référentiels plateforme. FICHIER GÉNÉRÉ par tooling/gen-reference-seed.ts : ne pas éditer.
-- Unités et métriques : @foret/units (source unique). Essences : packages/db/reference/species.json.
-- Aucune valeur sylvicole : uniquement des définitions (unités, variables, noms d’essences).

SET ROLE foret_owner;

INSERT INTO ref.unit (code, kind, factor_to_canonical, is_canonical, label, symbol) VALUES
  ('mm', 'length', 0.0010000000000000000, false, 'millimètre', 'mm'),
  ('cm', 'length', 0.010000000000000000, false, 'centimètre', 'cm'),
  ('m', 'length', 1.0000000000000000, true, 'mètre', 'm'),
  ('km', 'length', 1000.0000000000000, false, 'kilomètre', 'km'),
  ('m2', 'area', 1.0000000000000000, true, 'mètre carré', 'm²'),
  ('are', 'area', 100.00000000000000, false, 'are', 'a'),
  ('ha', 'area', 10000.000000000000, false, 'hectare', 'ha'),
  ('dm3', 'volume', 0.0010000000000000000, false, 'décimètre cube', 'dm³'),
  ('m3', 'volume', 1.0000000000000000, true, 'mètre cube', 'm³'),
  ('stems_ha', 'stem_density', 1.0000000000000000, true, 'tiges par hectare', 'tiges/ha'),
  ('stems_m2', 'stem_density', 10000.000000000000, false, 'tiges par mètre carré', 'tiges/m²'),
  ('m2_ha', 'basal_area_density', 1.0000000000000000, true, 'mètres carrés par hectare', 'm²/ha'),
  ('m3_ha', 'volume_density', 1.0000000000000000, true, 'mètres cubes par hectare', 'm³/ha'),
  ('ratio', 'ratio', 1.0000000000000000, true, 'rapport', ''),
  ('pct', 'ratio', 0.010000000000000000, false, 'pour cent', '%'),
  ('deg', 'angle', 1.0000000000000000, true, 'degré', '°'),
  ('rad', 'angle', 57.295779513082323, false, 'radian', 'rad'),
  ('gon', 'angle', 0.90000000000000002, false, 'grade', 'gon'),
  ('slope_pct', 'slope', 1.0000000000000000, true, 'pente en pour cent', '%'),
  ('year', 'time', 1.0000000000000000, true, 'année', 'an'),
  ('count', 'count', 1.0000000000000000, true, 'nombre', '');

INSERT INTO ref.metric (code, kind, canonical_unit, label) VALUES
  ('n_ha', 'stem_density', 'stems_ha', 'Nombre de tiges à l’hectare'),
  ('g_ha', 'basal_area_density', 'm2_ha', 'Surface terrière à l’hectare'),
  ('v_ha', 'volume_density', 'm3_ha', 'Volume à l’hectare'),
  ('dm', 'length', 'cm', 'Diamètre moyen arithmétique à 1,30 m'),
  ('dg', 'length', 'cm', 'Diamètre quadratique moyen à 1,30 m'),
  ('hdom', 'length', 'm', 'Hauteur dominante (selon définition du protocole)'),
  ('hm', 'length', 'm', 'Hauteur moyenne des arbres mesurés'),
  ('share_n', 'ratio', 'ratio', 'Part en nombre de tiges'),
  ('share_g', 'ratio', 'ratio', 'Part en surface terrière'),
  ('area', 'area', 'ha', 'Surface');

INSERT INTO ref.species (code, latin_name, french_name, species_group, source_note) VALUES
  ('abies_alba', 'Abies alba', 'Sapin pectiné', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('abies_nordmanniana', 'Abies nordmanniana', 'Sapin de Nordmann', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('acer_pseudoplatanus', 'Acer pseudoplatanus', 'Érable sycomore', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('betula_pendula', 'Betula pendula', 'Bouleau verruqueux', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('carpinus_betulus', 'Carpinus betulus', 'Charme', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('castanea_sativa', 'Castanea sativa', 'Châtaignier', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('cedrus_atlantica', 'Cedrus atlantica', 'Cèdre de l''Atlas', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('fagus_sylvatica', 'Fagus sylvatica', 'Hêtre', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('fraxinus_excelsior', 'Fraxinus excelsior', 'Frêne commun', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('juglans_nigra', 'Juglans nigra', 'Noyer noir', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('juglans_regia', 'Juglans regia', 'Noyer commun', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('juglans_x_intermedia', 'Juglans × intermedia', 'Noyer hybride', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('larix_decidua', 'Larix decidua', 'Mélèze d''Europe', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('larix_kaempferi', 'Larix kaempferi', 'Mélèze du Japon', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('larix_x_eurolepis', 'Larix × eurolepis', 'Mélèze hybride', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('picea_abies', 'Picea abies', 'Épicéa commun', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('picea_sitchensis', 'Picea sitchensis', 'Épicéa de Sitka', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('pinus_halepensis', 'Pinus halepensis', 'Pin d''Alep', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('pinus_nigra_laricio', 'Pinus nigra subsp. laricio', 'Pin laricio de Corse', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('pinus_nigra_nigra', 'Pinus nigra subsp. nigra', 'Pin noir d''Autriche', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('pinus_pinaster', 'Pinus pinaster', 'Pin maritime', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('pinus_sylvestris', 'Pinus sylvestris', 'Pin sylvestre', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('populus_spp', 'Populus spp.', 'Peupliers (genre)', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('prunus_avium', 'Prunus avium', 'Merisier', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('pseudotsuga_menziesii', 'Pseudotsuga menziesii', 'Douglas', 'conifer', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('quercus_petraea', 'Quercus petraea', 'Chêne sessile', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('quercus_pubescens', 'Quercus pubescens', 'Chêne pubescent', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('quercus_robur', 'Quercus robur', 'Chêne pédonculé', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('quercus_rubra', 'Quercus rubra', 'Chêne rouge d''Amérique', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('robinia_pseudoacacia', 'Robinia pseudoacacia', 'Robinier faux-acacia', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).'),
  ('sorbus_torminalis', 'Sorbus torminalis', 'Alisier torminal', 'broadleaf', 'Nomenclature botanique usuelle. Liste initiale couvrant les essences des fiches d''itinéraires CNPF citées au cahier des charges + Frêne commun et feuillus précieux courants ; à aligner en Phase B sur le référentiel d''essences retenu (codes nationaux).');

RESET ROLE;
