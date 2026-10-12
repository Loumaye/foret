# Preuves Docker communes 5D-C2e et 5D-S1 — 2026-10-09 / 2026-10-10

Exécution : **par l'utilisateur**, sur son poste Windows (Docker Compose, PostgreSQL 16.4 + PostGIS, image
`postgis/postgis:16-3.4`, runner du dépôt). Journaux enregistrés par PowerShell (`Tee-Object`). Concordance vérifiée
par l'assistant le 2026-10-10, en lecture seule, sur des copies converties en UTF-8 **hors du dépôt** ; les journaux ne
sont ni modifiés, ni déplacés, ni dupliqués. Ce dossier sert de preuve Docker commune aux deux lots : 5D-C2e
(`5D_C2E_SLOPE_OBSERVATION_ENTRY.md` § L) et 5D-S1 (`5D_S1_SECURITE_TRANSVERSALE.md` § L), car `run-4d` exécute les deux.

| Journal | Octets | SHA-256 | Code de sortie | Résultats lus dans le journal |
|---|---|---|---|---|
| `run-4d.log` (1er essai, **conservé**) | 12 676 | `3905ce0e18a710f23c76896d5393f0585eb09654a0d9834596ed62daf56c6b82` | **1** (ligne `ELIFECYCLE Command failed with exit code 1` dans le journal) | ordre des migrations OK (44 fichiers) ; 0030 → 0033 APPLIED ; **base 1553 — PASS 1552 — FAIL 1** : **S1-S02** (« attendu `19/19\|true,true,true\|39`, obtenu `…\|40` ») ; arrêt après les tests de base (aucun auto-contrôle exécuté). Cause et correctif : `5D_S1_SECURITE_TRANSVERSALE.md` § K |
| `run-4d-2.log` (2e essai, après correctif du contrôle S1-S02) | 117 582 | `ba30794ab187b6bb6b003bd6600ca2547a05a893f0d512f70ce461ec1924012b` | 0 rapporté par l'utilisateur ; aucune ligne d'échec `ELIFECYCLE` dans le journal | ordre des migrations OK (**44 fichiers**) ; 0001 → 0033 et spatiales `0004s`, `0005s`, `0006s`, `0011s`, `0020s`, `0022s` APPLIED puis « déjà appliquée » au second passage ; **base 1553 — PASS 1553 — FAIL 0** (enregistrés 1553, FAIL 0) ; spatial 21/21 ; search_path PostGIS 18/18 ; spatial étape 4 7/7 ; D1b 26/26 ; C1 spatial 15/15 ; auto-contrôles D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b (0026) 16/16 ; 5D-C2c 20/20 ; @foret/pedo-engine 14/14 ; 5D-C2d 21/21 ; @foret/pedo-restitution 12/12 ; **Contrôles 5D-C2e : 24/24 PASS** (PE21 : 44 migrations) ; **@foret/slope-entry 14/14** (témoin `# pass 10 # fail 0`) ; **C2e (0027) 8/8** ; **C2e (0028) 12/12, concurrence 6/6** ; **C2e (0029) 10/10, concurrence 3/3** ; **Concurrence 5D-S1 5/5** ; **AUTO-CONTRÔLE 5D-S1 (0030 → 0032) 25/25** (dont Z22 à Z25 ciblant S1-S02) ; **AUTO-CONTRÔLE 5D-S1 RÉFÉRENCES AUX PIÈCES (0033) 14/14**, contre-épreuve Z00 comprise ; Combes 26/26 ; harnais 4/4 |
| `run-5b.log` | 87 316 | `2cff817a427ed42490cb76a4e1dc1f8079e90d8e67ea7a5cc537f31272189248` | 0 rapporté par l'utilisateur ; aucune ligne d'échec | **290/290 PASS** ; BLOCKED 2 = **B16, B34** (relations SER ↔ communes, historiques) ; INFO 20 ; documents B07 « DRAFT / candidate (aucune relecture simulée) » ; auto-contrôle de la chaîne 5B **13/13** |
| `run-5c.log` | 40 898 | `771cb184b8deb9073f355d7d195eb6aa845fdbd3fc755f1296244e5b1593b9d8` | 0 rapporté par l'utilisateur ; aucune ligne d'échec | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 (BLOCKED 0, INFO 0) ; **empreintes figées 12/12** ; auto-contrôle T2c `{"PASS": 30, "FAIL": 0}` (dont TC14h, TC14i, TC14j, exception nominative 0030) ; C51 PASS (aucune migration ultérieure ne touche le périmètre figé 5C, exception 0030 comprise) ; statut 5C PASS |
| `run-5da.log` | 6 172 | `b09e2be0ea921d80e2c974c494b1ad3dfeb1e7b1a5370f865c03a53c9b6c3e7b` | 0 rapporté par l'utilisateur ; aucune ligne d'échec | lint 0 erreur sur 2 lots ; inventaire 5D-A **12/12** (**632 entrées**, BLOCKED 0) ; auto-contrôle **23/23** altérations détectées ; non-régression 5C PASS ; empreintes figées 12/12 ; **5D-A1 10/10** ; A10 « aucune règle hors DRAFT » ; statut 5D-A PASS |

`SHA256SUMS.txt` : mêmes empreintes, au format `sha256sum` (vérifiable par `sha256sum -c SHA256SUMS.txt`).

## Périmètre démontré

Validation **technique** sous Docker (PostgreSQL 16.4 + PostGIS), pour le seul périmètre exercé par les tests :

- **5D-C2e** : saisie et correction historisée des observations brutes de pente par la commande applicative, RLS et
  habilitations, conservation de la donnée brute, correction par nouvelle version, calcul 5D-C2c lancé séparément,
  restitution 5D-C2d en lecture seule, correctifs 0027, 0028, 0029 (avec leurs mutations et contrôles de concurrence).
- **5D-S1** : migrations 0030 → 0033, contrôle S1-S02 corrigé (inventaire des fonctions SECURITY DEFINER applicatives),
  mutations 25/25 et 14/14, concurrence 5/5, garde-fou 5C avec l'exception nominative épinglée de 0030.
- Non-régression des chaînes 4D, 5B, 5C (empreintes figées 12/12) et 5D-A.

## Limites (ce que ces journaux ne démontrent pas)

- Aucune validation scientifique, pédologique, juridique ou réglementaire ; aucune approbation humaine simulée.
- Corpus SRGS 5C toujours DRAFT / candidate ; B16 et B34 (correspondance officielle SER ↔ communes) toujours BLOCKED.
- Aucune méthode pédologique nouvelle rendue exécutable ; paramètres Bruand non acquis ; D-19, Bruand 2004, RP 2008
  bloqués.
- Pas un audit de sécurité complet ; pas une mise en production ; risques résiduels : § L des deux documents.
- Le total des tests unitaires (277/277, résultat **local**) n'apparaît pas dans `run-4d-2.log` (seule la ligne
  `# duration_ms` du lanceur y figure) ; les tests C2EU sont visibles par le témoin `# pass 10 # fail 0`.
- Codes de sortie 0 : rapportés par l'utilisateur, non inscrits dans les journaux ; seul le code 1 du premier essai
  y est écrit.

## Observations de forme (sans effet sur les résultats)

Journaux en UTF-16 LE / CRLF ; accents mal décodés par la console Windows ; bloc `NativeCommandError` de PowerShell
autour de `Container foret-db-1 Starting / Running` en tête de chaque journal (sortie d'erreur de Docker, pas un échec).
