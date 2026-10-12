-- 0008 — Données confirmées par un utilisateur (hors document source) et résolution des constats.
-- Cas d'origine : codes INSEE absents du PSG, fournis et déclarés vérifiés par l'utilisateur.
-- Règles :
--   * une valeur déclarée par un utilisateur a sa provenance « user_statement » : sans pièce jointe,
--     avec la déclaration (excerpt) et son auteur (recorded_by) obligatoires ;
--   * toute autre provenance garde une pièce source obligatoire ;
--   * un constat ne quitte l'état « open » qu'avec une note de résolution, une date et un auteur.

SET ROLE foret_owner;

ALTER TABLE core.data_provenance ALTER COLUMN source_attachment_id DROP NOT NULL;
ALTER TABLE core.data_provenance DROP CONSTRAINT IF EXISTS data_provenance_method_check;
ALTER TABLE core.data_provenance ADD CONSTRAINT data_provenance_method_check
  CHECK (method IN ('manual_transcription', 'pdf_text_extraction', 'visual_reading', 'deduction', 'user_statement'));
ALTER TABLE core.data_provenance ADD CONSTRAINT data_provenance_source_required
  CHECK (method = 'user_statement' OR source_attachment_id IS NOT NULL);
ALTER TABLE core.data_provenance ADD CONSTRAINT data_provenance_user_statement_complete
  CHECK (method <> 'user_statement' OR (source_attachment_id IS NULL AND excerpt IS NOT NULL AND length(btrim(excerpt)) > 0 AND recorded_by IS NOT NULL));

ALTER TABLE core.reconstruction_finding
  ADD COLUMN resolution_note text,
  ADD COLUMN resolved_at timestamptz,
  ADD COLUMN resolved_by uuid REFERENCES core.app_user(id);
ALTER TABLE core.reconstruction_finding ADD CONSTRAINT reconstruction_finding_resolution_complete
  CHECK (status = 'open' OR (resolution_note IS NOT NULL AND length(btrim(resolution_note)) > 0 AND resolved_at IS NOT NULL AND resolved_by IS NOT NULL));

-- Renseigne le code INSEE des parcelles d'une commune nommée d'une propriété, sur déclaration d'un utilisateur.
-- S'exécute avec les droits de l'appelant (RLS appliquée). Refuse : format invalide, code hors du département
-- de la propriété, code différent déjà présent, commune sans parcelle, déclaration vide.
-- Résout le constat INSEE_CODE_MISSING quand plus aucune parcelle de la propriété n'est sans INSEE.
CREATE FUNCTION core.confirm_commune_insee(p_property_id uuid, p_commune_name text, p_insee text, p_statement text)
  RETURNS integer LANGUAGE plpgsql AS $$
DECLARE
  v_dept text;
  v_user uuid := app.current_user_id();
  v_n integer;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'Contexte utilisateur absent' USING ERRCODE = '42501'; END IF;
  IF p_insee IS NULL OR p_insee !~ '^([0-9]{5}|2[AB][0-9]{3})$' THEN
    RAISE EXCEPTION 'Code INSEE invalide : %', p_insee USING ERRCODE = '22023';
  END IF;
  IF p_statement IS NULL OR length(btrim(p_statement)) = 0 THEN
    RAISE EXCEPTION 'Déclaration de l''utilisateur requise' USING ERRCODE = '22023';
  END IF;
  SELECT department_code INTO v_dept FROM core.property WHERE id = p_property_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Propriété inaccessible' USING ERRCODE = '42501'; END IF;
  IF v_dept IS NOT NULL AND left(p_insee, length(v_dept)) <> v_dept THEN
    RAISE EXCEPTION 'Code INSEE % hors du département % de la propriété', p_insee, v_dept USING ERRCODE = '22023';
  END IF;
  IF EXISTS (SELECT 1 FROM core.cadastral_parcel WHERE property_id = p_property_id AND lower(commune_name) = lower(p_commune_name)
              AND insee_code IS NOT NULL AND insee_code <> p_insee) THEN
    RAISE EXCEPTION 'Un code INSEE différent est déjà renseigné pour %', p_commune_name USING ERRCODE = '23514';
  END IF;

  WITH upd AS (
    UPDATE core.cadastral_parcel SET insee_code = p_insee
     WHERE property_id = p_property_id AND lower(commune_name) = lower(p_commune_name) AND insee_code IS NULL
    RETURNING id, organization_id
  ), prov AS (
    INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, value_text, source_attachment_id, page, locator, excerpt, method, status, recorded_by)
    SELECT organization_id, p_property_id, 'cadastral_parcel', id, 'insee_code', p_insee, NULL, NULL,
           'Déclaration utilisateur (commune « ' || p_commune_name || ' »)', p_statement, 'user_statement', 'validated', v_user
      FROM upd
    RETURNING 1
  )
  SELECT count(*) INTO v_n FROM prov;

  IF v_n = 0 AND NOT EXISTS (SELECT 1 FROM core.cadastral_parcel WHERE property_id = p_property_id AND lower(commune_name) = lower(p_commune_name)) THEN
    RAISE EXCEPTION 'Aucune parcelle de la commune % dans la propriété', p_commune_name USING ERRCODE = 'P0002';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM core.cadastral_parcel WHERE property_id = p_property_id AND insee_code IS NULL) THEN
    UPDATE core.reconstruction_finding
       SET status = 'resolved', resolution_note = 'Codes INSEE renseignés sur déclaration de l''utilisateur (provenance user_statement)',
           resolved_at = now(), resolved_by = v_user
     WHERE property_id = p_property_id AND code = 'INSEE_CODE_MISSING' AND status = 'open';
  END IF;
  RETURN v_n;
END $$;
REVOKE ALL ON FUNCTION core.confirm_commune_insee(uuid, text, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION core.confirm_commune_insee(uuid, text, text, text) TO foret_app;

RESET ROLE;
