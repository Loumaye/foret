# Campagne Docker de l'utilisateur — 5D-C3a, étape A (verrouillage des 14 guides de stations et de choix des essences fournis) — 2026-12-09

**EXÉCUTÉE par François** depuis PowerShell, à la racine du dépôt, une commande à la fois, sur la branche
`feat/5dc3a-stations` (commit `04ca106`, qui contient le verrouillage `595fce8`), le 2026-12-09 entre 22 h 45 et
23 h 10 environ (heure de Paris).

Journaux intégraux **non conservés** : seules les dernières lignes, collées par François dans la conversation, sont
recopiées telles quelles (entités HTML décodées) dans `run-5da-fin.txt` et `run-5b-fin.txt`.

| Commande | Fin de sortie (source) |
|---|---|
| `run-5da` | « Contrôles 5D-A1 : 10/10 PASS » ; « Statut 5D-A : PASS — run-5c PASS ; … ; Auto-contrôle inventaire 5D-A : 26/26 altérations détectées ; les 16 inventaires de guides CNPF 12/12 PASS ; après chargement Empreintes figées : 12/12 PASS » |
| `run-5b` | « Contrôles 5B : 290/290 PASS ; BLOCKED 2 ; INFO 20 » ; « Auto-contrôle de la chaîne 5B : 13/13 PASS » |

`run-4d` n'a pas été relancé par François : le lot ne touche ni le moteur ni le schéma (manifestes, verrou, `run-5da.sh`
et contrôle A01 de `check_5da.py`, exercés par `run-5da`) ; Combes 26/26 est attesté localement
(`../local-5dc3a-2026-12-09/run-combes-e2e.log`). Le test négatif d'A01 est local
(`../local-5dc3a-2026-12-09/run-5da-neg-a01.log`). Les 2 BLOCKED de 5B sont préexistants.
Validation pour le **périmètre technique testé** (14 documents chargés en `other_technical` / `catalogue_stations`,
empreintes, citations sur page) ; aucune validation stationnelle, pédologique, juridique ni réglementaire ; rien
d'inventorié ; DC3-01 (guide applicable aux Combes) ouvert.
