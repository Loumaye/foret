# Campagne Docker de l'utilisateur — lots 5D-D2c F1, F2, H et G2 — 2026-12-08

**EXÉCUTÉE par François** depuis PowerShell, à la racine du dépôt, une commande à la fois, sur la branche
`feat/d2c-fichiers-excel` (commit `ea9ada5` = G2 au-dessus de H `a988afd`, F2 `2b6fa01`, F1 `cef29c0`), le 2026-12-08 entre
8 h 30 et 10 h 19 (heure de Paris). Lignes recopiées par François dans la conversation ; rapports d'auto-contrôle et de bout en
bout de F1, F2, H et G2 copiés depuis `docs/phase-a/results` tels que son passage `run-4d` les a écrits (horodatages internes
2026-12-08 07:58 → 08:04 UTC).

| Commande | Fin de sortie rapportée par François |
|---|---|
| `run-4d` | « Contrôles de bout en bout Combes : 26/26 PASS » ; « Auto-contrôle du harnais : 4/4 PASS » ; rapports : F base 9/9, moteurs 13/13 ; F2 base 8/8, correspondance 11/11, orchestrateur de bout en bout 12/12 ; H base 7/7, module 12/12, saisie de bout en bout 10/10 ; G2 9/9 |
| `run-5b` (1er passage) | **ÉCHEC d'environnement** : corepack n'a pas pu télécharger pnpm (`getaddrinfo EAI_AGAIN registry.npmjs.org`, coupure réseau passagère) ; modules non installés, « Cannot find package '@foret/inventory-engine' », « Statut 5B : FAIL — chaîne Combes interrompue ». Aucun lien avec le code ; résolution DNS vérifiée ensuite depuis le conteneur |
| `run-5b` (relance) | « Contrôles 5B : 290/290 PASS ; BLOCKED 2 ; INFO 20 » ; « Auto-contrôle de la chaîne 5B : 13/13 PASS » |
| `run-5c` | 38/38, 44/44, 44/44, 52/52 ; « Empreintes figées : 12/12 PASS » |
| `run-5da` | « Contrôles 5D-A1 : 10/10 PASS » ; « Statut 5D-A : PASS — … 12/12 … 23/23 … Empreintes figées : 12/12 PASS » |

Validation pour le **périmètre technique testé** ; aucune validation scientifique, juridique ni réglementaire.
