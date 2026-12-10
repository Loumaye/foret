-- Lot 5D-C3c : décision DC3-01 de l'utilisateur (2026-12-10, 10 h 59 UTC, « ok morvan ») enregistrée sur le
-- Domaine des Combes comme décision du gestionnaire (corpus.record_manager_decision, migration 0017).
-- Chemin applicatif (rôle foret_app, RLS, audit) ; signée par le compte « Gestionnaire pilote (décisions) »
-- (local|pilot-manager), qui porte les décisions humaines transcrites en développement, jamais par le compte d'import.
-- Elle désigne seulement le guide de travail : aucune unité de station, aucune règle, aucun seuil n'est créé ni validé.
-- Remplacement (avis du CRPF, par exemple) : corpus.supersede_manager_decision() puis nouvelle décision datée.
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT user_id FROM app.set_context_for_subject('urn:foret:local-dev', 'local|pilot-manager', '0f0f0f0f-0000-4000-8000-000000000001') \g /dev/null
SELECT id AS pid FROM core.property WHERE name = 'Domaine des Combes' AND archived_at IS NULL \gset
SELECT corpus.record_manager_decision(
  'COMBES_GUIDE_STATIONS',
  :'pid',
  'Guide de stations de référence pour le Domaine des Combes : guide du Morvan 2015 (lot fr-stations-morvan-2015), '
  'utilisé par analogie, hors de son aire de validité écrite (Châtel-Moron 71115 et Sainte-Hélène 71426 ne figurent pas '
  'dans sa liste de communes). Comparaison : guide Autunois – Pays d''Uchon (lot fr-stations-autunois-uchon). '
  'Mention obligatoire sur tout résultat qui en découle : « hors aire de validité du guide (analogie, décision DC3-01 '
  'du 2026-12-10) ». Aucune unité de station, aucune règle ni aucun seuil n''est validé par cette décision.',
  'Décision de l''utilisateur du 2026-12-10 (10 h 59 UTC, « ok morvan »), sur recommandation documentée : parcelles '
  'cadastrales relevées dans une enclave de la sylvoécorégion G23 « Morvan et Autunois » (couche IGN), substrat acide '
  '(paragneiss, leucogranites, d''après le PSG) ; aucun guide ne couvre cette enclave. Sources : '
  'docs/step-5/5D_C3A_CADRAGE_GUIDES_STATIONS_BFC.md § 10 et 5D_C3A_NOTE_DC3-01_COTE_CHALONNAISE.md.',
  DATE '2026-12-10') \g /dev/null
COMMIT;
