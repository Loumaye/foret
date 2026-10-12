# Preuves Docker 5D-C2d (restitution métier pédologique en lecture seule), 2026-10-08

Exécution : **par l'utilisateur**, sur son poste Windows (Docker Compose, PostgreSQL 16 + PostGIS, runner du dépôt),
le 2026-10-08. Journaux enregistrés par PowerShell (`Tee-Object`). Concordance vérifiée par l'assistant le 2026-10-08,
en lecture seule, sur une copie convertie en UTF-8 hors du dépôt ; les journaux ne sont pas modifiés.

| Journal | Octets | SHA-256 | Code de sortie | Résultats lus dans le journal |
|---|---|---|---|---|
| `run-4d.log` | 76 610 | `a7cff9e914b961464fb02b9564160beb191f7283c83c0bc2a5f75900f28296d2` | `exit=0` | ordre des migrations OK (**37 fichiers, aucune nouvelle**) ; `0026` APPLIED puis « déjà appliquée » ; **base 1350/1350 PASS, FAIL 0** ; spatial 21/21 ; search_path 18/18 ; positions 7/7 ; D1b 26/26 ; C1 spatial 15/15 ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b (0026) 16/16 ; **5D-C2c 20/20 PASS** ; **@foret/pedo-engine 14/14** (témoin `# pass 10 # fail 0`) ; **Contrôles 5D-C2d : 21/21 PASS** (PR01 à PR21) ; **AUTO-CONTRÔLE @foret/pedo-restitution : PASS** (témoin `# pass 12 # fail 0`, **12/12 mutations détectées**, R01 à R12, aucune NON_DÉTECTÉE) ; Combes 26/26 ; harnais 4/4 |
| `run-5b.log` | 87 330 | `5d231ef63e4898a4be2ff6eeb240e781e142b02ce29680ca6d6efd14c1a69f6e` | `exit=0` | 290/290 PASS ; BLOCKED 2 = **B16, B34 historiques** ; INFO 20 ; auto-contrôle de la chaîne 5B 13/13 |
| `run-5c.log` | 40 912 | `b192e03eac5cb747ce410c3ce7d1a199a3324d4fdae348c552330718e0d77546` | `exit=0` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12 ; C51 PASS |
| `run-5da.log` | 6 186 | `65b37dab1de215642d9e5d619cb31d65ed8c48398a314186b19c20e0aa3a08c9` | `exit=0` | lint 0 erreur sur 2 lots ; inventaire 5D-A 12/12 (632 entrées, BLOCKED 0) ; auto-contrôle 23/23 altérations détectées ; non-régression 5C PASS ; empreintes figées 12/12 ; 5D-A1 10/10 ; statut 5D-A PASS |

`SHA256SUMS.txt` : mêmes empreintes, au format `sha256sum`.

## Périmètre validé

Validation **technique** sous Docker de la restitution en lecture seule (`tooling/pedo/export-restitution.sql`,
`tooling/pedo/show-pedo-restitution.ts`, module pur `@foret/pedo-restitution`) : consultation, fidélité des valeurs et
unités, `NON_EVALUABLE` avec motif réel, actifs et historiques, absence d'écriture, isolation et habilitations, absence
de fuite, méthodes bloquées inchangées, absence de diagnostic, non-régression de 5D-C2c ; et non-régression des chaînes
4D, 5B, 5C et 5D-A.

## Limites

- Aucune validation pédologique, scientifique ni juridique. La restitution affiche des données existantes ; elle n'est
  ni un diagnostic pédologique, ni une interprétation de station, ni une recommandation d'essence ou de sylviculture.
- Aucune méthode n'est devenue exécutable. 5D-C2b2b reste EN COURS ; D-19, Bruand 2004 et RP 2008 restent bloqués.
- Le total des tests unitaires (267/267, résultat **local**) n'apparaît pas dans `run-4d.log` : seules les 4 dernières
  lignes du lanceur y figurent (`# cancelled 0`, `# skipped 0`, `# todo 0`, `# duration_ms …`). Les 12 tests C2DU sont
  visibles sous Docker par le témoin de l'auto-contrôle (`# pass 12 # fail 0`).

## Observations de forme (sans effet sur les résultats)

Journaux en UTF-16 LE (BOM `FF FE`) / CRLF ; accents mal décodés par la console Windows ; bloc `NativeCommandError` de
PowerShell autour de `Container foret-db-1 Running` en tête de chaque journal (sortie d'erreur de Docker, pas un échec).
