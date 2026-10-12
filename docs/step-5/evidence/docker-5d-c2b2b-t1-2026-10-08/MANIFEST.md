# Preuves Docker 5D-C2b2b-T1 (0026), 2026-10-08

Exécution : **par l'utilisateur**, sur son poste Windows (Docker Compose, PostgreSQL 16 + PostGIS, runner du dépôt),
le 2026-10-08. Journaux enregistrés par PowerShell (`Tee-Object`). Concordance vérifiée par l'assistant le 2026-10-08,
en lecture seule ; les journaux ne sont pas modifiés.

| Journal | Octets | SHA-256 | Code de sortie | Résultats lus dans le journal |
|---|---|---|---|---|
| `run-4d.log` | 58 324 | `19bb4c6ce17eacdee0f81984bf5afcbef87335eda1835bf96adea83d87f31ae5` | `exit=0` | ordre des migrations OK (37 fichiers) ; `0026_pedo_calculation_parameters.sql` APPLIED puis « déjà appliquée » ; **base 1350/1350 PASS, FAIL 0** (dont les 45 contrôles C2b2b-T1) ; spatial 21/21 ; search_path 18/18 ; positions 7/7 ; D1b spatial 26/26 ; C1 spatial 15/15 ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22 (précontrôle et concurrence conformes) ; **C2b2b (0026) : témoin 45 contrôles FAIL 0, 16/16 mutations DÉTECTÉE, aucune NON_DÉTECTÉE, PASS** ; Combes 26/26 ; harnais 4/4 |
| `run-5b.log` | 87 342 | `2ee254b6927e63b263c291a378bab1d5a7d66b83ec9def9f62c82dc435b15d5f` | `exit=0` | 290/290 PASS ; BLOCKED 2 = **B16, B34 historiques** (couche SER officielle absente) ; INFO 20 ; auto-contrôle de la chaîne 5B 13/13 |
| `run-5c.log` | 40 924 | `b11e3cc54ae99ba0be1daab01ca3c1a3f234fdc7156a70b9e9995ff9e1275727` | `exit=0` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12 ; C51 PASS |
| `run-5da.log` | 6 198 | `e5843e471aa9e2f118f3d0129054c228d015c4124b6b287cf8bbe7870129bb94` | `exit=0` | statut 5D-A PASS ; inventaire 12/12 (632 entrées) ; auto-contrôle 23/23 ; 5D-A1 10/10 ; empreintes 12/12 après chargement |

`SHA256SUMS.txt` : mêmes empreintes, au format `sha256sum`.

Observations de forme (sans effet sur les résultats) : journaux en UTF-16 LE / CRLF, accents mal décodés par la console
Windows, bloc `NativeCommandError` de PowerShell autour de `Container foret-db-1 Running` en tête de journal (sortie
d'erreur de Docker, pas un échec).
