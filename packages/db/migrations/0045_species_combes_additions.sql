-- Lot 4C-D6 — trois entrées ajoutées au référentiel d'essences provisoire (nomenclature DEV_PROVISIONAL), pour les libellés
-- des fiches d'inventaire des Combes. Non spatial. Documentation : docs/step-5/4C_D6_COMPOSITION_ESSENCES_COMBES.md.
-- Décision de l'utilisateur du 2026-12-10 : « Aulne » = aulne glutineux ; « Chêne » : « on précise quand c'est connu »
-- (ici non connu : chêne sans préciser, au rang du genre) ; « Feuillus divers » = groupe à part (« tremble, bouleau,
-- aulne etc. »). Aucune entrée existante n'est modifiée ; codes stables nouveaux, noms datés et sourcés.
SET ROLE foret_owner;

INSERT INTO ref.species (stable_code, species_group, source_note, nomenclature_id, taxon_rank, taxonomic_parent_code) VALUES
  ('alnus_glutinosa', 'broadleaf', 'Ajout du projet (lot 4C-D6, 2026-12-10) : aulne des fiches Combes, précisé glutineux par l''utilisateur', 'DEV_PROVISIONAL', 'species', NULL),
  ('quercus_spp', 'broadleaf', 'Ajout du projet (lot 4C-D6, 2026-12-10) : chêne dont l''espèce n''est pas connue (rang du genre)', 'DEV_PROVISIONAL', 'genus', NULL),
  ('broadleaf_misc', 'broadleaf', 'Ajout du projet (lot 4C-D6, 2026-12-10) : groupe « Feuillus divers » des fiches Combes (tremble, bouleau, aulne, etc., selon l''utilisateur), non réparti par espèce', 'DEV_PROVISIONAL', 'group', NULL);

INSERT INTO ref.species_name (stable_code, name_kind, name, is_accepted, source) VALUES
  ('alnus_glutinosa', 'scientific', 'Alnus glutinosa', true, 'Nomenclature botanique usuelle ; ajout du projet (lot 4C-D6)'),
  ('alnus_glutinosa', 'vernacular_fr', 'Aulne glutineux', true, 'Nomenclature botanique usuelle ; ajout du projet (lot 4C-D6)'),
  ('quercus_spp', 'scientific', 'Quercus spp.', true, 'Nomenclature botanique usuelle ; ajout du projet (lot 4C-D6)'),
  ('quercus_spp', 'vernacular_fr', 'Chênes (genre)', true, 'Nomenclature botanique usuelle ; ajout du projet (lot 4C-D6)'),
  ('broadleaf_misc', 'scientific', 'Broadleaves, miscellaneous (group)', true, 'Groupe déclaré par l''utilisateur (lot 4C-D6), pas un taxon'),
  ('broadleaf_misc', 'vernacular_fr', 'Feuillus divers', true, 'Groupe déclaré par l''utilisateur (lot 4C-D6), pas un taxon');

RESET ROLE;
