# PSG-G54 — Canton de chaque commune écrit par l'application (2026-12-12, soir)

- `auto_texte.canton()` : rubrique 1.3, canton de chaque commune de l'annexe 1 lu dans le Code officiel géographique
  2025 de l'INSEE (`v_commune_2025.csv`, `v_canton_2025.csv`), proposition « à valider » ; commune inconnue → aucune
  proposition.
- Fichiers téléchargés depuis insee.fr dans `data/reference/insee-cog-2025/` (hors Git, `SHA256SUMS.txt`), en vertu de
  la règle de François du 09/12/2026 (chercher directement les informations sur les communes).
- Brouillon et écran Rubriques : même proposition.

Essai V2 : « Granges (71225) : canton de Givry (code 7117) ».

215 tests unitaires OK, en local (pas Docker) : [evidence/local-psg-g54-2026-12-12/](evidence/local-psg-g54-2026-12-12/README.md).
