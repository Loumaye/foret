-- Étape 5D-D2c, lot G1 — référentiel des unités de volume EMPILÉ (stère). Non spatial.
-- Décisions : D2C-D10 (m³ de bois plein ≠ stère de bois empilé ; conversion seulement avec un coefficient choisi, sourcé,
-- justifié et conservé) ; R-10 validée par François le 2026-12-07, précisée le même jour (option A) : le stère est une
-- grandeur PROPRE, dans un référentiel distinct de ref.unit.
-- Documentation : docs/step-5/5D_D2C_LOT_G1_RESTITUTION.md. Moteur pur : @foret/cubage (restitution.ts, STACKED_VOLUME_UNITS).
-- Principes :
--   * ref.unit n'est pas modifié (22 unités ; tests R56, C1, C2a, C2b2a — empreinte comprise —, D2b.1, D2C-00f, LDS-00e
--     inchangés) ; aucune migration existante n'est modifiée ;
--   * aucun facteur de conversion : le référentiel ne contient ni facteur vers le m³ ni coefficient d'empilage ; toute
--     conversion relève d'un coefficient choisi par le gestionnaire (moteur, conservé avec le résultat) ;
--   * référentiel de plateforme en lecture seule pour l'application, immuable (correction = nouvelle migration), audité ;
--   * aucune fonction nouvelle ; aucune fonction SECURITY DEFINER.
SET ROLE foret_owner;

CREATE TABLE ref.stacked_volume_unit (
  code       text PRIMARY KEY CHECK (code ~ '^[a-z][a-z0-9_]*$'),
  label      text NOT NULL CHECK (length(btrim(label)) > 0),
  symbol     text NOT NULL CHECK (length(btrim(symbol)) > 0),
  quantity   text NOT NULL CHECK (quantity = 'STACKED_VOLUME'),
  note       text NOT NULL CHECK (length(btrim(note)) > 0),
  created_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ref.stacked_volume_unit IS '5D-D2c lot G1 (D2C-D10, R-10 option A) : unités de volume apparent de bois EMPILÉ, grandeur distincte du m³ de bois plein (ref.unit). Aucun facteur de conversion : une conversion exige un coefficient choisi, sourcé, justifié et conservé avec le résultat. Référentiel de plateforme, lecture seule, immuable.';

INSERT INTO ref.stacked_volume_unit (code, label, symbol, quantity, note) VALUES
  ('stere', 'stère', 'st', 'STACKED_VOLUME',
   'Volume apparent de bois empilé (bois rangé). Jamais équivalent au m³ de bois plein ; aucune conversion sans coefficient choisi par le gestionnaire, sourcé, justifié et conservé (D2C-D10).');

ALTER TABLE ref.stacked_volume_unit ENABLE ROW LEVEL SECURITY;
ALTER TABLE ref.stacked_volume_unit FORCE ROW LEVEL SECURITY;
CREATE POLICY read_all ON ref.stacked_volume_unit FOR SELECT TO foret_app USING (true);
CREATE POLICY owner_all ON ref.stacked_volume_unit FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT ON ref.stacked_volume_unit TO foret_app;
CREATE TRIGGER stacked_volume_unit_immutable BEFORE UPDATE OR DELETE ON ref.stacked_volume_unit
  FOR EACH ROW EXECUTE FUNCTION ref.forbid_mutation();
CREATE TRIGGER stacked_volume_unit_audit AFTER INSERT OR UPDATE OR DELETE ON ref.stacked_volume_unit
  FOR EACH ROW EXECUTE FUNCTION audit.capture();

RESET ROLE;
