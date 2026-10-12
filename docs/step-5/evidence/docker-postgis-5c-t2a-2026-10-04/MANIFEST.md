# Preuve Docker PostGIS — étape 5C, lot T2a (validation technique, 2026-10-04)

**Nature.** Ce dossier contient les sorties **brutes** des quatre commandes Docker exécutées par l'utilisateur sur son
poste (Windows, PowerShell, `Tee-Object`), sur le dépôt `foret-5C_T2a_4.zip` (commit `63b494d`, dernier commit T2a :
note de R0316 ; sources de l'archive identiques à ce commit, seuls les fichiers de résultats diffèrent). Elles sont conservées telles quelles.

- **Encodage.** Les fichiers sont en UTF-16 LE avec fins de ligne CRLF : c'est le `Tee-Object` de Windows
  PowerShell 5.1.
- **Mojibake.** Les accents apparaissent altérés (« Contr├┤les ») : la sortie UTF-8 de Docker a été décodée par la
  page de code de la console avant d'être écrite. Ce défaut d'affichage ne touche pas les résultats.
- **`NativeCommandError`.** Les blocs PowerShell `NativeCommandError` (par exemple en tête de `00-build-runner.txt`)
  signalent seulement que Docker a écrit sur stderr. Ce ne sont pas des échecs : les trois chaînes vont jusqu'à leur
  statut PASS final.
- **Intégrité.** Rien n'a été supprimé ni réencodé. Le dépôt marque ce dossier `-text` (`.gitattributes`) pour que git
  ne normalise ni les fins de ligne ni l'encodage.

## Fichiers bruts (empreintes vérifiées)

`SHA256SUMS.txt` est fourni par l'utilisateur. Le 2026-10-04, `sha256sum -c` donne OK pour les 4 fichiers, et chaque
empreinte est égale à celle transmise dans la conversation.

| Fichier | SHA-256 |
| --- | --- |
| `00-build-runner.txt` | `32770481f8871c0c399aa9ba9550186060aa3dc475465924ed3e87c25dd8f39d` |
| `01-run-4d.txt` | `b9179b6c844f040b6983dab94da4f07e12fb0e87877bbce7c95cae34783d7e12` |
| `02-run-5b.txt` | `5b372ce5a9eb617707032e04cf32a074a04914f9df5f8eb17e748d4183c3e339` |
| `03-run-5c.txt` | `27cb68ee8edb82cb84fe0ebfd25513300c2a914e88055c405031e3a03e750384` |

## Résultats lus dans les sorties brutes

| Commande | Ligne de résultat (fichier brut) | Résultat |
| --- | --- | --- |
| `docker compose build runner` | `naming to docker.io/library/foret-runner:latest done` | image construite |
| `run-4d` | `Contrôles base : 502 — PASS 502 — FAIL 0` | **502/502** |
| `run-4d` | `Tests spatiaux : 21/21 PASS` ; `Non-régression search_path PostGIS : 18/18 PASS` ; `Tests spatiaux étape 4 (positions de placettes) : 7/7 PASS` | 21/21, 18/18, 7/7 |
| `run-4d` | `Contrôles de bout en bout Combes : 26/26 PASS` ; `Auto-contrôle du harnais : 4/4 PASS` | 26/26, 4/4 |
| `run-5b` | `Contrôles 5B : 287/287 PASS ; BLOCKED 2 ; INFO 23` ; `Auto-contrôle de la chaîne 5B : 13/13 PASS` | 287/287 ; 2 BLOCKED attendus (communes ↔ SER, dont B34) ; 23 INFO ; 13/13 |
| `run-5c` | inventaire `{"PASS": 836, "FAIL": 0, "BLOCKED": 0, "INFO": 28}` ; auto-contrôles `14/0`, `25/0`, `19/0` | 836/0/28 ; 14/14, 25/25, 19/19 |
| `run-5c` | `19/19 fichiers VERIFIED` ; `prepare T1 : 9 règles, 22 paramètres, 14 citations, 13 variables…` ; `prepare T2a : 12 règles, 51 paramètres, 22 citations, 17 variables…` | conforme |
| `run-5c` | sémantique `{"PASS":169,"FAIL":0}` | **169/169** |
| `run-5c` | `Statut 5C : PASS — T1 Contrôles 5C : 38/38 PASS ; BLOCKED 0 ; INFO 0 ; T2a Contrôles 5C : 44/44 PASS ; BLOCKED 0 ; INFO 0` | **T1 38/38, T2a 44/44** |

## Fichiers de résultats recopiés par Docker (`results/`)

- **Origine.** Les commandes Docker ont écrit les dossiers `docs/phase-a/results`, `docs/step-4/results/e2e`,
  `docs/step-5/results/5b` et `docs/step-5/results/5c` dans le dépôt monté. Ils se trouvent dans l'archive renvoyée par
  l'utilisateur.
- **Archivage ici.** Ils sont copiés sans modification dans `results/`, avec `results/SHA256SUMS-results.txt` (empreintes
  calculées à l'archivage).
- **Copie de travail.** Les mêmes fichiers remplacent ceux du dépôt, qui provenaient du dernier passage local.
- Horodatages : `results/5c/status.json` à 2026-10-04T18:35:24Z ; `results/e2e/status.json` à 2026-10-04T18:19:22Z
  (PostGIS 3.4.3).

## État du corpus et portée de la validation

- 5C / T2a est **VALIDÉ pour le périmètre technique testé sous Docker le 4 octobre 2026** (verdict de l'utilisateur).
- Ce n'est **pas** une validation juridique.
- T1 (9 règles) et T2a (12 règles) restent **DRAFT / candidate**. Aucune n'est ACTIVE, aucune vérification ni
  validation humaine n'est simulée, et aucune règle n'est validée juridiquement.
