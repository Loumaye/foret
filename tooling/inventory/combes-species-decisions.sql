-- Lot 4C-D6 : décision D5 de l'utilisateur (2026-12-10) sur les libellés d'essence des fiches Combes, transcrite comme
-- interprétations CONFIRMÉES (basis human_decision) par le compte humain pilote (local|pilot-manager), chemin applicatif
-- (foret_app, RLS, auteur et date posés par la base). Les interprétations candidates de l'import restent intactes.
-- Réponses de l'utilisateur (fil du projet, 13:23 et 13:26 UTC) :
--   Doulgas = Douglas, BOULOT = Bouleau, Meurisier = Merisier, Chataigner = Châtaignier : « oui » ;
--   Douglas sec = douglas morts : « oui mais laisse à part » (le moteur ne les attribue à aucune essence) ;
--   Merisier BE / BO = Merisier (BE = bois énergie, BO = bois d'œuvre : indication de qualité, non utilisée ici) : « oui » ;
--   Chêne : « on précise quand c'est connu » (non connu ici : genre Quercus) ; Feuillus divers : groupe à part ;
--   « bouleau verruqueux, aulne glutineux et frêne commun ».
-- Charme, Hêtre, Robinier : nom courant, une seule essence de ce nom dans le référentiel ; pris tels quels (liste soumise à
-- l'utilisateur le 2026-12-10 sans objection).
-- Garde : chaque libellé imprimé sur les fiches de la campagne doit figurer dans la table ci-dessous, sinon arrêt.
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null

CREATE TEMP TABLE d5 (label text NOT NULL, aspect text NOT NULL, value text NOT NULL, note text NOT NULL) ON COMMIT DROP;
INSERT INTO d5 VALUES
  ('Aulne', 'species', 'alnus_glutinosa', 'aulne glutineux (utilisateur)'),
  ('Bouleau', 'species', 'betula_pendula', 'bouleau verruqueux (utilisateur)'),
  ('BOULOT', 'species', 'betula_pendula', 'BOULOT = Bouleau ; bouleau verruqueux (utilisateur)'),
  ('Charme', 'species', 'carpinus_betulus', 'nom courant, pris tel quel (liste soumise sans objection)'),
  ('Chataigner', 'species', 'castanea_sativa', 'Chataigner = Châtaignier (utilisateur)'),
  ('Chêne', 'species', 'quercus_spp', 'espèce non connue : chêne sans préciser, genre Quercus (utilisateur : « on précise quand c''est connu »)'),
  ('Douglas', 'species', 'pseudotsuga_menziesii', 'Douglas (utilisateur)'),
  ('Doulgas', 'species', 'pseudotsuga_menziesii', 'Doulgas = Douglas (utilisateur)'),
  ('Douglas sec', 'species', 'pseudotsuga_menziesii', 'douglas morts (utilisateur), laissés à part dans la composition'),
  ('Douglas sec', 'stem_state', 'dead_standing', 'douglas morts sur pied (utilisateur : « oui mais laisse à part »)'),
  ('Feuillus divers', 'species', 'broadleaf_misc', 'groupe à part (utilisateur : « tremble, bouleau, aulne etc. »)'),
  ('Frêne', 'species', 'fraxinus_excelsior', 'frêne commun (utilisateur)'),
  ('Hêtre', 'species', 'fagus_sylvatica', 'nom courant, pris tel quel (liste soumise sans objection)'),
  ('Merisier', 'species', 'prunus_avium', 'Merisier (utilisateur)'),
  ('Merisier BE', 'species', 'prunus_avium', 'Merisier ; BE = bois énergie, indication de qualité (utilisateur)'),
  ('Merisier BO', 'species', 'prunus_avium', 'Merisier ; BO = bois d''œuvre, indication de qualité (utilisateur)'),
  ('Meurisier', 'species', 'prunus_avium', 'Meurisier = Merisier (utilisateur)'),
  ('Robinier', 'species', 'robinia_pseudoacacia', 'nom courant, pris tel quel (liste soumise sans objection)');

DO $$
DECLARE missing text;
BEGIN
  SELECT string_agg(DISTINCT l.label_as_written, ', ') INTO missing
    FROM inv.plot_column c JOIN inv.species_label l ON l.id = c.species_label_id
    JOIN inv.plot_revision r ON r.id = c.plot_revision_id JOIN inv.plot p ON p.id = r.plot_id
    JOIN inv.inventory_campaign k ON k.id = p.campaign_id
   WHERE k.code = 'COMBES_INV_2024' AND NOT EXISTS (SELECT 1 FROM d5 WHERE d5.label = l.label_as_written);
  IF missing IS NOT NULL THEN
    RAISE EXCEPTION 'Libellés imprimés sans décision de l''utilisateur : %', missing USING ERRCODE = '23514';
  END IF;
END $$;

INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, stem_state, status, basis, evidence, decision_note)
SELECT l.organization_id, l.id, d.aspect, CASE WHEN d.aspect = 'species' THEN d.value END, CASE WHEN d.aspect = 'stem_state' THEN d.value END,
       'confirmed', 'human_decision', jsonb_build_object('decision', 'D5', 'date', '2026-12-10'),
       'Décision D5 de l''utilisateur (2026-12-10) : ' || d.note
  FROM d5 d JOIN inv.species_label l ON l.label_as_written = d.label AND l.organization_id = app.current_org_id();

SELECT count(*) AS confirmees FROM inv.species_label_interpretation WHERE status = 'confirmed' AND superseded_at IS NULL;
COMMIT;
