# Campagne Docker de l'utilisateur — lots 5D-D2c C et D — 2026-12-07

**EXÉCUTÉE par François** depuis PowerShell, à la racine du dépôt, une commande à la fois, sur la branche
`feat/d2c-mesures-supplementaires` (commit `bf9b9e5` = lot D au-dessus du lot C `89456f2`), le 2026-12-07 entre 15 h 05 et
17 h 00 (heure de Paris). Les journaux console n'ont pas été conservés : les lignes ci-dessous sont celles que François a
recopiées dans la conversation. Les quatre rapports d'auto-contrôle par mutations ont été copiés depuis `docs/phase-a/results`
tels que son passage `run-4d` les a écrits (horodatage 2026-12-07 16:25:40, heure locale du PC).

| Commande | Fin de sortie rapportée par François |
|---|---|
| `docker compose run --rm runner run-4d` | « Contrôles de bout en bout Combes : 26/26 PASS » ; « Auto-contrôle du harnais : 4/4 PASS » ; rapports joints : lot C base 32/32, moteurs 28/28 ; lot D base 22/22, moteurs 18/18 |
| `docker compose run --rm runner run-5b` | « Contrôles 5B : 290/290 PASS ; BLOCKED 2 ; INFO 20 » ; « Auto-contrôle de la chaîne 5B : 13/13 PASS » |
| `docker compose run --rm runner run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; « Empreintes figées : 12/12 PASS » ; « Statut 5C : PASS » |
| `docker compose run --rm runner run-5da` | « Contrôles 5D-A1 : 10/10 PASS » ; « Statut 5D-A : PASS — … Inventaire 5D-A : 12/12 PASS ; … 23/23 altérations détectées ; après chargement Empreintes figées : 12/12 PASS » |

Codes de sortie : non recopiés (les sorties affichées se terminent par le statut PASS de chaque chaîne). Validation pour le
**périmètre technique testé** ; aucune validation scientifique, juridique ni réglementaire.