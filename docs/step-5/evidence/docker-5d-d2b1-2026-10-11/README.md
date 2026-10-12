# Preuves DOCKER 5D-D2b.1 — journaux de la campagne `run-4d`, `run-5b`, `run-5c`, `run-5da`

Journaux produits par **François (exécution Docker sur son poste)** et déposés dans ce dossier ; lus et vérifiés par
l'assistant le 2026-10-12 **sans relance** de Docker ni des tests. Les quatre fichiers `.log` sont conservés
**strictement inchangés** (aucune conversion, aucune réécriture) ; seuls `README.md` et `SHA256SUMS.txt` ont été ajoutés.

## Dates

- Nom du dossier : `2026-10-11` (date d'ouverture du lot, **pas** une preuve de la date d'exécution).
- Horodatages de modification des fichiers lus par l'environnement de l'assistant : 2026-10-12, 07:47 (`run-4d.log`),
  07:54 (`run-5b.log`), 08:02 (`run-5c.log`), 08:11 (`run-5da.log`). Ils indiquent la dernière écriture des fichiers,
  pas une date d'exécution certifiée ; les journaux eux-mêmes ne contiennent aucun horodatage d'exécution.
- Vérification et documentation : 2026-10-12.

## Format des fichiers

- UTF-16LE avec BOM (`FF FE`) et fins de ligne CRLF : sortie de PowerShell `Tee-Object`. Pour la lecture, une copie
  convertie en UTF-8 a été faite **hors du dépôt** ; les originaux n'ont pas été touchés.
- Accents affichés en mojibake (`é` → `├®`) : encodage de la console, sans incidence sur les résultats.
- Chaque journal commence par un en-tête PowerShell `NativeCommandError` (`docker :  Container foret-db-1 Running`) :
  c'est l'habillage par PowerShell d'une ligne écrite par Docker sur stderr, **pas** un échec de test.

## Codes de sortie

Les journaux contiennent **uniquement** la sortie de Docker ; ils ne contiennent **pas** de ligne `CODE_SORTIE_DOCKER`.
Les codes de sortie `0` des quatre commandes sont **rapportés par l'utilisateur**, non vérifiables dans ces fichiers.

## Résultats lus dans les journaux

| Journal | Lignes (UTF-8) | Résultat lu |
|---|---|---|
| `run-4d.log` | 717 | PostgreSQL 16.4 + PostGIS ; 46 migrations appliquées dans l'ordre (dont `0034_inventory_measurement_reference.sql` et `0035_inventory_measurement_field.sql` APPLIED) puis seconde passe idempotente (46 « déjà appliquée ») ; « Contrôles base : 1730 — PASS 1730 — FAIL 0 » ; spatial 21/21, search_path 18/18, positions 7/7, D1b 26/26, C1 15/15 ; auto-contrôles historiques PASS (D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b 16/16, pedo-engine 14/14, pedo-restitution 12/12, slope-entry 14/14, 0027 8/8, 0028 12/12 + concurrence 6/6, 0029 10/10 + 3/3, 5D-S1 25/25 + 5/5, 0033 14/14) ; 5D-C2c 20/20, C2d 21/21, C2e 24/24 (PE21 PASS) ; **préalable CA-24 PASS** ; **AUTO-CONTRÔLE D2b.1 : PASS (témoin 100 % PASS, 32/32 mutations détectées)** ; **bout en bout mesure ME-00 → ME-11 : 12 — PASS 12 — FAIL 0** ; **AUTO-CONTRÔLE @foret/measurement-engine : PASS (témoin 100 % PASS, 18/18)** ; concordance 23/23 et 4C 33/33 (×2) ; **Combes 26/26** ; harnais 4/4 |
| `run-5b.log` | 368 | « Statut 5B : PASS — Contrôles 5B : 290/290 PASS ; BLOCKED 2 ; INFO 20 » ; B16 et B34 BLOCKED (relations SER ↔ communes non établies / appartenance à la SER G23 non vérifiable : blocages historiques connus) ; auto-contrôle 13/13 ; documents DRAFT / candidate, empreintes de référence « observées, NON validées humainement » |
| `run-5c.log` | 238 | « Statut 5C : PASS — T1 38/38 ; T2a 44/44 ; T2b 44/44 ; T2c 52/52 ; BLOCKED 0 ; INFO 0 ; Empreintes figées : 12/12 PASS » (total 178/178) ; F1–F3 PASS pour T1 (9), T2a (12), T2b (8), T2c (12) ; C39 PASS après chaque lot ; C30 PASS (activation d'une version candidate refusée) ; les 7 lignes contenant « FAIL » sont des résumés `"FAIL": 0` |
| `run-5da.log` | 36 | lots CNPF Douglas 2020 et Chênes blancs 2020 VERIFIED (fournis par l'utilisateur, `downloaded: false`) ; « Inventaire 5D-A : 12/12 PASS » (632 entrées, 0 BLOCKED) ; « Auto-contrôle inventaire 5D-A : 23/23 altérations détectées » ; run-5c enchaîné PASS ; A01–A10 PASS (A10 : aucune règle technique créée, aucune règle hors DRAFT) ; « Contrôles 5D-A1 : 10/10 PASS » ; empreintes figées 12/12 après chargement |

Les échecs mentionnés dans les sections d'auto-contrôle sont ceux **volontairement provoqués** par les mutations
(détectés = PASS) ; aucun test témoin n'est en échec.

## Intégrité

`SHA256SUMS.txt` couvre les **quatre journaux seulement** (manifeste non circulaire : ni lui-même ni ce README).
Vérification : `sha256sum -c SHA256SUMS.txt` depuis ce dossier.

| Fichier | Octets | SHA-256 |
|---|---|---|
| `run-4d.log` | 131268 | `99282facf6091535ca2656ed16752e88217c6b7d10c6bdc13d9ecc67048a3897` |
| `run-5b.log` | 87318 | `345e4b6de21e99addf6c1724d1439378199559181d067aebf4943362c36894f2` |
| `run-5c.log` | 40898 | `b8c6b88bf2c6efdcd35fd16f18f1c2af61484c97422abc8c6be1769d4a2c4d65` |
| `run-5da.log` | 6172 | `401824b9831ffc90019b15ad2f3bdf7c3d1e6588805f18e6acbb0a490fbf6781` |

Clôture : `docs/step-5/5D_D2B1_CLOTURE.md`. Preuves locales antérieures (hors Docker) :
`docs/step-5/evidence/local-5d-d2b1-2026-10-11/`.
