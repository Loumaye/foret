# Preuves Docker 5D-D1-16 (2026-10-08)

Exécution : **par l'utilisateur**, sur son poste Windows (Docker Compose, PostgreSQL 16 + PostGIS, runner du dépôt),
le 2026-10-08. Journaux enregistrés par PowerShell (`Tee-Object`). Vérification de concordance faite par l'assistant le
2026-10-08, en lecture seule ; les journaux ne sont pas modifiés.

| Journal | Octets | SHA-256 | Code de sortie | Résultats lus dans le journal |
|---|---|---|---|---|
| `run-4d.log` | 54 640 | `74491033c465f8b06d6c5ed6f16593f018b7f3786bbc6a447b3c5737bb008f7f` | `exit=0` | ordre des migrations OK (36 fichiers) ; `0025_attachment_fk_hardening.sql` APPLIED puis « déjà appliquée » ; base 1305/1305 PASS, FAIL 0 ; spatial 21/21 ; search_path 18/18 ; positions 7/7 ; D1b spatial 26/26 ; C1 spatial 15/15 ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19 ; **D1-16 : témoin 92 contrôles FAIL 0, 22/22 mutations DÉTECTÉE (aucune NON_DÉTECTÉE), B1 / B2 / C CONFORME, PASS** ; Combes 26/26 ; harnais 4/4 |
| `run-5b.log` | 87 342 | `cf6ef3400b0be328644ecef3c2bd83e004521a6dde4322ed105b535cc82e4b5a` | `exit=0` | 290/290 PASS ; BLOCKED 2 = **B16, B34 historiques** (couche SER officielle absente) ; INFO 20 ; auto-contrôle de la chaîne 5B 13/13 |
| `run-5c.log` | 40 924 | `084c77061535f849b1ddacbc00f162e4cd63eb18620cb082554e5855f587e93b` | `exit=0` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 (BLOCKED 0, INFO 0) ; empreintes figées 12/12 ; C51 PASS |
| `run-5da.log` | 6 198 | `47b5c673647f8221897e7e3627532c84988c2c5f011a36a46b64ed5863204593` | `exit=0` | statut 5D-A PASS ; inventaire 12/12 (632 entrées) ; auto-contrôle 23/23 ; 5D-A1 10/10 ; empreintes 12/12 après chargement |

Fichier `SHA256SUMS.txt` : mêmes empreintes, au format `sha256sum`.

Observations de forme (sans effet sur les résultats) :

- les journaux sont en UTF-16 LE avec fins de ligne CRLF (format de `Tee-Object`) ; les accents y apparaissent mal
  décodés (par exemple « contr├┤le » pour « contrôle ») : sortie UTF-8 du conteneur relue par la console Windows ;
- chaque journal commence par un bloc `NativeCommandError` de PowerShell autour de la ligne
  `Container foret-db-1 Running`, écrite par Docker sur la sortie d'erreur ; ce n'est pas un échec (code de sortie 0).
