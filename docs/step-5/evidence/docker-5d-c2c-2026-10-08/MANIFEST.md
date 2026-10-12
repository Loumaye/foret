# Preuves Docker 5D-C2c (moteur de conversion de pente), 2026-10-08

Exécution : **par l'utilisateur**, sur son poste Windows (Docker Compose, PostgreSQL 16 + PostGIS, runner du dépôt),
le 2026-10-08. Journaux enregistrés par PowerShell (`Tee-Object`). Concordance vérifiée par l'assistant le 2026-10-08,
en lecture seule, sur une copie convertie en UTF-8 hors du dépôt ; les journaux ne sont pas modifiés.

| Journal | Octets | SHA-256 | Code de sortie | Résultats lus dans le journal |
|---|---|---|---|---|
| `run-4d.log` | 66 548 | `e5e166d6e138e7ce5721fc2f7fdee0729f1d158f6a4025520f42e57d410d9b54` | `exit=0` | ordre des migrations OK (**37 fichiers, aucune nouvelle**) ; `0026` APPLIED puis « déjà appliquée » ; **base 1350/1350 PASS, FAIL 0** ; spatial 21/21 ; search_path 18/18 ; positions 7/7 ; D1b spatial 26/26 ; C1 spatial 15/15 ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, **D1-16 22/22**, **C2b2b-T1 (0026) 16/16** ; **Contrôles 5D-C2c : 20/20 PASS** (PS01 à PS20) ; **AUTO-CONTRÔLE @foret/pedo-engine : PASS** (témoin `# pass 10 # fail 0`, **14/14 mutations détectées**, aucune NON_DÉTECTÉE) ; Combes 26/26 ; harnais 4/4 |
| `run-5b.log` | 87 342 | `41b8b2a0b96d731b838611094df21d7aee61ef00b281f555e26a42573e644d82` | `exit=0` | 290/290 PASS ; BLOCKED 2 = **B16, B34 historiques** ; INFO 20 ; auto-contrôle de la chaîne 5B 13/13 |
| `run-5c.log` | 40 924 | `5b5d625772b9b84f671110515347801a578e266b1f2ee020892ef6477b6a5427` | `exit=0` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12 ; C51 PASS |
| `run-5da.log` | 6 198 | `a83855a51781f01f7985f926ff04a59be8330552c39cca4f993fedb696af338c` | `exit=0` | lint 0 erreur sur les 2 lots CNPF ; inventaire 5D-A 12/12 (632 entrées, BLOCKED 0) ; auto-contrôle 23/23 ; 5D-A1 10/10 ; empreintes 12/12 ; non-régression 5C PASS ; statut 5D-A PASS |

`SHA256SUMS.txt` : mêmes empreintes, au format `sha256sum`.

## Périmètre validé

Validation **technique** sous Docker du moteur `@foret/pedo-engine` (`c2c.1`) et de l'orchestrateur
`run-slope-conversion.ts` : conversion mathématique de la pente relevée (`slope_pct`, `deg`, `gon`) en `SLOPE_DEGREE`
et `SLOPE_PERCENT` par la méthode existante `slope_unit_conversion@1`, NON_EVALUABLE motivés, écriture par
`foret_app` sous RLS, empreintes 0026 vérifiées, idempotence, correction, et non-régression des chaînes 4D, 5B, 5C
et 5D-A.

## Limites

- Aucune validation pédologique ni juridique. La conversion de pente est une opération mathématique ; elle n'est ni
  un diagnostic pédologique ni une recommandation sylvicole.
- Aucune autre méthode n'est devenue exécutable. 5D-C2b2b reste EN COURS ; D-19, Bruand 2004 et RP 2008 restent
  bloqués. 5D-C2b2b-T1 reste clos et validé (preuves distinctes, non modifiées).
- Le total des tests unitaires n'apparaît pas dans `run-4d.log` : `run-combes-e2e.sh` n'affiche que les 4 dernières
  lignes du lanceur (`# cancelled 0`, `# skipped 0`, `# todo 0`, `# duration_ms …`). Le chiffre local 255/255 n'est
  donc **pas** confirmé par ce journal ; seule la poursuite de la chaîne jusqu'à `exit=0` est observée.

## Observations de forme (sans effet sur les résultats)

Journaux en UTF-16 LE / CRLF ; accents mal décodés par la console Windows ; bloc `NativeCommandError` de PowerShell
autour de `Container foret-db-1 Running` en tête de chaque journal (sortie d'erreur de Docker, pas un échec).
