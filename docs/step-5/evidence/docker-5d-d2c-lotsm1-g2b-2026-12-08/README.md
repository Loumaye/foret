# Campagne Docker de l'utilisateur — lots 5D-D2c M1 et G2b — 2026-12-08

**EXÉCUTÉE par Loumaye** depuis PowerShell, à la racine du dépôt, une commande à la fois, sur la branche
`feat/d2c-martelage-steres` (commit `5e5ea0b` = M1 `2df3ce4`, G2b `57ac1b2`, documentation `9697e9e` et runner
`5e5ea0b` au-dessus de `5bbc544`), avec l'image du runner reconstruite (pnpm 10.28.0 préparé dans l'image), le 2026-12-08
entre 14 h 55 et 15 h 29 (heure de Paris). Lignes recopiées par Loumaye dans la conversation ; rapports d'auto-contrôle et
de bout en bout de M1 et G2b copiés depuis `docs/phase-a/results` tels que son passage `run-4d` les a écrits (horodatages
internes 2026-12-08 13:57 à 14:00 UTC).

| Commande | Fin de sortie rapportée par Loumaye |
|---|---|
| `run-4d` | « Contrôles de bout en bout Combes : 26/26 PASS » ; « Auto-contrôle du harnais : 4/4 PASS » ; rapports : M1 module 12/12 mutations détectées, fiche de martelage de bout en bout 8/8, G2b module 8/8 mutations détectées, orchestrateur de cubage de bout en bout 14/14 |
| `run-5b` | « Contrôles 5B : 290/290 PASS ; BLOCKED 2 ; INFO 20 » ; « Auto-contrôle de la chaîne 5B : 13/13 PASS » |
| `run-5c` | 38/38, 44/44, 44/44, 52/52 ; « Empreintes figées : 12/12 PASS » |
| `run-5da` | « Contrôles 5D-A1 : 10/10 PASS » ; « Statut 5D-A : PASS — … 12/12 … 23/23 … Empreintes figées : 12/12 PASS » |

Validation pour le **périmètre technique testé** ; aucune validation scientifique, juridique ni réglementaire.
