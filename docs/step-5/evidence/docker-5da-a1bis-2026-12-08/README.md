# Campagne Docker de l'utilisateur — lot 5D-A1 bis (verrouillage des 16 guides CNPF) — 2026-12-08

**EXÉCUTÉE par François** depuis PowerShell, à la racine du dépôt, une commande à la fois, sur la branche
`feat/5da-cadrage-16-guides-cnpf` (commit `2dd5607`), le 2026-12-08 entre 22 h 25 et 22 h 40 environ (heure de Paris).
Journaux intégraux copiés tels quels depuis `C:\Users\franc\Desktop\a1bis-logs\` (UTF-16LE, écrits par `Tee-Object`).

| Commande | Fin de sortie (source) |
|---|---|
| `run-5da` | « lint : 0 erreur(s) sur 18 lot(s) » ; « prepare : 18 documents, 98 citations » ; run-5c 38/38, 44/44, 44/44, 52/52, empreintes figées 12/12 ; « Statut 5D-A : PASS — run-5c PASS ; Contrôles 5D-A1 : 10/10 PASS ; Inventaire 5D-A : 12/12 PASS ; Auto-contrôle inventaire 5D-A : 23/23 altérations détectées ; après chargement Empreintes figées : 12/12 PASS » (`run-5da.log`) |
| `run-5b` | « Contrôles 5B : 290/290 PASS ; BLOCKED 2 ; INFO 20 » ; « Auto-contrôle de la chaîne 5B : 13/13 PASS » (`run-5b.log`) |

`run-4d` (Combes 26/26) n'a pas été relancé par François pour ce lot, qui ne touche ni le moteur ni le schéma : le
contrôle 26/26 de ce commit n'est attesté que localement (`../local-5da-a1bis-docker-2026-12-08/run-4d.log`) et par
sa campagne Docker M3 du même jour sur le commit parent. Les 2 BLOCKED de 5B (B16, B34) sont préexistants.
Validation pour le **périmètre technique testé** (intégrité, provenance déclarée, citations de métadonnées) ; aucune
validation scientifique, sylvicole, juridique ni réglementaire ; les 16 guides ne sont pas inventoriés.
