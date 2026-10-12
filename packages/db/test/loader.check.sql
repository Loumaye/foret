-- Vérifications après chargement CSV (exemple valide + exemple cassé).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;
BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('LD01', 'Chargement CSV de l''exemple : 2 parcelles cadastrales, 1 parcelle forestière, 2 UG, 2 liens',
  $q$SELECT (SELECT count(*) FROM core.cadastral_parcel cp WHERE cp.property_id = p.id) || ',' || (SELECT count(*) FROM core.forest_parcel f WHERE f.property_id = p.id) || ',' || (SELECT count(*) FROM core.management_unit m WHERE m.property_id = p.id) || ',' || (SELECT count(*) FROM core.mu_cadastral_link l WHERE l.property_id = p.id) FROM core.property p WHERE p.name = 'Propriété exemple (synthétique)'$q$, '2,1,2,2');
SELECT th.expect_value('LD02', 'Exemple : Σ UG déclarées − surface PSG déclarée = 0 ; Σ cadastre − surface cadastrale déclarée = 0',
  $q$SELECT g.mu_minus_psg_ha || '/' || round(g.cadastral_sum_minus_declared_ha, 4) FROM core.property_declared_area_gap g JOIN core.property p ON p.id = g.property_id WHERE p.name = 'Propriété exemple (synthétique)'$q$, '0.0000/0.0000');
SELECT th.expect_value('LD03', 'Chargement cassé (lien vers une parcelle absente) : rien n''est chargé (tout ou rien)',
  $q$SELECT (SELECT count(*) FROM core.property WHERE name LIKE 'Propriété exemple cassée%') || '/' || (SELECT count(*) FROM core.cadastral_parcel WHERE insee_code = '71998')$q$, '0/0');
SELECT th.expect_value('LD04', 'Chargement audité au nom de l''identité résolue (alice)',
  $q$SELECT count(*)::text FROM audit.audit_event e JOIN core.property p ON e.row_id = p.id::text WHERE p.name = 'Propriété exemple (synthétique)' AND e.table_name = 'property' AND e.actor_user_id = '00000000-0000-0000-0000-0000000000a2'$q$, '1');
ROLLBACK;
