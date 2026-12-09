# Campagne Docker de l'utilisateur — lot 5D-A2 bis (inventaire du guide CNPF hêtre) — 2026-12-09

**EXÉCUTÉE par François** depuis PowerShell, à la racine du dépôt, une commande à la fois, sur la branche
`feat/5da-a2bis-inventaire-hetre` (commit `56dc586`, qui contient l'inventaire `8b31f54`), le 2026-12-09 entre
12 h 30 et 12 h 55 environ (heure de Paris).

Journaux intégraux **non conservés** : seules les dernières lignes, collées par François dans la conversation, sont
recopiées telles quelles (entités HTML décodées) dans `run-5da-fin.txt` et `run-5b-fin.txt`.

| Commande | Fin de sortie (source) |
|---|---|
| `run-5da` | « Statut 5D-A : PASS — run-5c PASS ; Contrôles 5D-A1 : 10/10 PASS ; Inventaire 5D-A : 12/12 PASS ; Auto-contrôle inventaire 5D-A : 24/24 altérations détectées ; Inventaire 5D-A2 bis (HE) : 12/12 PASS ; après chargement Empreintes figées : 12/12 PASS » |
| `run-5b` | « Contrôles 5B : 290/290 PASS ; BLOCKED 2 ; INFO 20 » ; « Auto-contrôle de la chaîne 5B : 13/13 PASS » |

`run-4d` (Combes 26/26) n'a pas été relancé par François : le lot ne touche ni le moteur ni le schéma ; 26/26 est
attesté localement sur ce commit (`../local-5da-a2bis-2026-12-09/run-4d-2.log`). Les 2 BLOCKED de 5B (B16, B34) sont
préexistants. Validation pour le **périmètre technique testé** (relevés conformes au texte du guide, contrôles D01–D12) ;
aucune validation sylvicole, scientifique, juridique ni réglementaire ; ambiguïtés DA-26 à DA-34 ouvertes.
