# Campagne Docker de l'utilisateur — lot 5D-D2c M3 — 2026-12-08

**EXÉCUTÉE par François** depuis PowerShell, à la racine du dépôt, une commande à la fois, sur la branche
`feat/d2c-martelage-pratique` (commit `e5b4531` = M3 au-dessus de `0b7f76e`), le 2026-12-08 entre 19 h 30 et 20 h 45
environ (heure de Paris).

| Commande | Fin de sortie (source) |
|---|---|
| `run-4d` | « Contrôles de bout en bout Combes : 26/26 PASS » ; « Auto-contrôle du harnais : 4/4 PASS » (lignes recopiées par François dans la conversation) ; rapports de son passage copiés depuis `docs/phase-a/results` (horodatages internes 2026-12-08 18:57 à 19:03 UTC) : M3 auto-contrôle 16/16 mutations détectées, martelage pratique de bout en bout 12/12, M2 base 14/14, fiche de martelage en base 9/9 et sans base 8/8, orchestrateur de cubage 18/18, garde dendro sans violation |
| `run-5b` | « Contrôles 5B : 290/290 PASS ; BLOCKED 2 ; INFO 20 » ; « Auto-contrôle de la chaîne 5B : 13/13 PASS » (`run-5b.log`, journal intégral, UTF-16LE) |
| `run-5c` | 38/38, 44/44, 44/44, 52/52 ; « Empreintes figées : 12/12 PASS » (`run-5c.log`) |
| `run-5da` | « Contrôles 5D-A1 : 10/10 PASS » ; « Statut 5D-A : PASS — … 12/12 … 23/23 … Empreintes figées : 12/12 PASS » (`run-5da.log`) |

Le journal intégral de `run-4d` n'a pas été conservé (commande lancée sans copie dans un fichier) et son décompte des
contrôles de base n'a pas été recopié : il n'est pas repris ici. Les 2 BLOCKED de 5B (B16, B34) sont préexistants.
Validation pour le **périmètre technique testé** ; aucune validation scientifique, juridique ni réglementaire.
