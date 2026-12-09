# Campagne Docker de l'utilisateur — lot 5D-A2 ter, lot 3 (inventaires des guides CNPF peuplier, épicéa de Sitka, pin maritime, noyers, pin d'Alep, sapins, mélèzes, épicéa commun, robinier) — 2026-12-09

**EXÉCUTÉE par François** depuis PowerShell, à la racine du dépôt, une commande à la fois, sur la branche
`feat/5da-a2ter-lot3` (commit `3493bca`, qui contient l'inventaire `569a57d`), le 2026-12-09 entre 21 h 05 et 21 h 35
environ (heure de Paris).

Journaux intégraux **non conservés** : seules les dernières lignes, collées par François dans la conversation, sont
recopiées telles quelles (entités HTML décodées) dans `run-5da-fin.txt` et `run-5b-fin.txt`.

| Commande | Fin de sortie (source) |
|---|---|
| `run-5da` | « Statut 5D-A : PASS — run-5c PASS ; Contrôles 5D-A1 : 10/10 PASS ; Inventaire 5D-A : 12/12 PASS ; Auto-contrôle inventaire 5D-A : 26/26 altérations détectées ; Inventaire 5D-A2 ter (CE, CA, CR, EC, ES, FP, M, N, PE, PA, PM, PS, PN, R, SP) et 5D-A2 bis (HE) : 12/12 PASS ; après chargement Empreintes figées : 12/12 PASS » |
| `run-5b` | « Contrôles 5B : 290/290 PASS ; BLOCKED 2 ; INFO 20 » ; « Auto-contrôle de la chaîne 5B : 13/13 PASS » |

`run-4d` (Combes 26/26) n'a pas été relancé par François : le lot ne touche ni le moteur ni le schéma (seul l'outil
d'inventaire `tooling/corpus/inventory_5da.py`, contrôle D11, est modifié, et il est exercé par `run-5da`) ; 26/26 est
attesté localement (`../local-5da-a2ter-lot3-2026-12-09/run-4d.log`). Les 2 BLOCKED de 5B sont préexistants.
Validation pour le **périmètre technique testé** (relevés conformes au texte des guides, contrôles D01–D12) ; aucune
validation sylvicole, scientifique, juridique ni réglementaire ; ambiguïtés DA-43 à DA-56 ouvertes. Les 16 guides CNPF
sont désormais tous inventoriés.
