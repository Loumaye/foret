# Passage Docker : conserver les sorties brutes comme preuve

Objectif : archiver telles quelles les sorties de `run-4d`, `run-5b` et `run-5c` dans `docs/step-5/evidence/`, sans
retouche ni reconstitution.

**Preuve T1.** Le dossier `docker-postgis-5c-t1-2026-10-04/` reste une **attestation** des résultats que tu as transmis.
Ses sorties brutes n'ont pas été archivées, et aucune ne sera recréée après coup.

## Commandes PowerShell (à lancer à la racine du dépôt)

PowerShell 7 est recommandé : `Tee-Object` y écrit en UTF-8. Avec Windows PowerShell 5.1, `Tee-Object` écrit en
UTF-16 ; les fichiers restent lisibles, mais leur encodage diffère.

```powershell
$ErrorActionPreference = 'Continue'
$d = "docs/step-5/evidence/docker-postgis-5c-t2a-$(Get-Date -Format yyyy-MM-dd)"
New-Item -ItemType Directory -Force $d | Out-Null
git rev-parse HEAD | Tee-Object -FilePath "$d/commit.txt"
docker --version | Tee-Object -FilePath "$d/docker-version.txt"

docker compose build runner 2>&1 | Tee-Object -FilePath "$d/build.log"
"exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/build.log" -Append

docker compose run --rm runner run-4d 2>&1 | Tee-Object -FilePath "$d/run-4d.log"
"exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-4d.log" -Append

docker compose run --rm runner run-5b 2>&1 | Tee-Object -FilePath "$d/run-5b.log"
"exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-5b.log" -Append

docker compose run --rm runner run-5c 2>&1 | Tee-Object -FilePath "$d/run-5c.log"
"exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-5c.log" -Append

# Fichiers de résultats recopiés par les commandes Docker dans le dépôt monté
Copy-Item -Recurse -Force docs/phase-a/results     "$d/phase-a-results"
Copy-Item -Recurse -Force docs/step-4/results/e2e  "$d/e2e"
Copy-Item -Recurse -Force docs/step-5/results/5b   "$d/results-5b"
Copy-Item -Recurse -Force docs/step-5/results/5c   "$d/results-5c"

# Empreintes de tout ce qui a été archivé
Get-ChildItem -Recurse -File $d | Where-Object Name -ne 'SHA256SUMS.txt' |
  Get-FileHash -Algorithm SHA256 |
  ForEach-Object { "$($_.Hash.ToLower())  $([IO.Path]::GetRelativePath((Resolve-Path $d), $_.Path))" } |
  Out-File -Encoding utf8 "$d/SHA256SUMS.txt"
```

`[IO.Path]::GetRelativePath` exige PowerShell 7. Sous 5.1, remplace la dernière commande par
`Get-ChildItem -Recurse -File $d | Get-FileHash -Algorithm SHA256 | Out-File "$d/SHA256SUMS.txt"`.

## Ce qu'il faut renvoyer

- Le dossier `$d` complet (journaux, résultats, `SHA256SUMS.txt`), par exemple compressé.
- Il sera archivé tel quel, avec un `MANIFEST.md` qui renvoie aux fichiers.
- Le manifeste ne dira « exécuté sous Docker » que pour ce que ces fichiers montrent.

## Résultats attendus (lot T2a) — historique, 2026-10-04

Voir `5C_RAPPORT_T2A.md` § 7. Les lignes finales à retrouver sont les suivantes :

- `run-4d` : `Contrôles base : 502 — PASS 502 — FAIL 0` ;
- `run-5b` : `287/287` ;
- `run-5c` : `Statut 5C : PASS — T1 Contrôles 5C : 38/38 PASS … ; T2a Contrôles 5C : 44/44 PASS …`.

## Résultats attendus (lot T2b) — historique, 2026-10-04

Voir `5C_RAPPORT_T2B.md` § 5 :

- `run-4d` : 502/502 ;
- `run-5b` : 287/287 ;
- `run-5c` : `Statut 5C : PASS — T1 Contrôles 5C : 38/38 PASS … ; T2a Contrôles 5C : 44/44 PASS … ; T2b Contrôles 5C : 44/44 PASS …`.

## Résultats attendus (clôture 5C, après rattachements AMB)

Dossier suggéré : `docs/step-5/evidence/docker-postgis-5c-cloture-<date>/`. Seul `run-5c` est indispensable (aucun
code applicatif ni migration modifiés) ; `run-4d` et `run-5b` peuvent être rejoués par prudence.

- `run-5c` : inventaire `863 PASS / 0 FAIL / 0 BLOCKED / 28 INFO` ; sémantique `360/360` ; puis
  `Statut 5C : PASS — T1 Contrôles 5C : 38/38 PASS … ; T2a … 44/44 … ; T2b … 44/44 … ; T2c … 52/52 … ; Empreintes figées : 12/12 PASS`.
- `run-4d` (facultatif) : 502/502, 21/21, 18/18, 7/7, Combes 26/26, harnais 4/4.
- `run-5b` (facultatif) : 290/290, 2 BLOCKED, 20 INFO, auto-contrôle 13/13.

## Résultats attendus (5D-A1 / 5D-A2 : lots CNPF Douglas et chênes blancs)

Dossier suggéré : `docs/step-5/evidence/docker-postgis-5da-<date>/`. Avant de lancer, les deux PDF doivent être dans
`data/corpus/fr-cnpf-douglas-2020/` et `data/corpus/fr-cnpf-chenes-blancs-2020/` (déjà copiés dans le dossier livré) ;
sinon le statut est `BLOCKED_BY_ENVIRONMENT`, jamais PASS.

```powershell
docker compose run --rm runner bash /src/docker/runner/run-5da.sh 2>&1 | Tee-Object -FilePath "$d/run-5da.log"
"exit=$LASTEXITCODE" | Tee-Object -FilePath "$d/run-5da.log" -Append
docker compose run --rm runner run-5b 2>&1 | Tee-Object -FilePath "$d/run-5b.log"
Copy-Item -Recurse -Force docs/step-5/results/5da "$d/results-5da"
Copy-Item -Recurse -Force docs/step-5/results/5c  "$d/results-5c"
Copy-Item -Recurse -Force docs/step-5/results/5b  "$d/results-5b"
```

(`run-5da` existe aussi comme commande après `docker compose build runner`.) Lignes attendues :

- étape 0 : `lint : 0 erreur(s) sur 2 lot(s)` ; deux lignes `"status": "VERIFIED"`, `"downloaded": false`, `"origin": "user_supplied"` ;
- étape 1 : `Inventaire 5D-A : 12/12 PASS` (632 relevés) ; `Auto-contrôle inventaire 5D-A : 23/23 altérations détectées` ;
- étape 2 (`run-5c`, enchaîné) : comme la clôture 5C, `… T2c Contrôles 5C : 52/52 PASS … ; Empreintes figées : 12/12 PASS` ;
- étape 3 : `prepare : 2 documents, 15 citations, territoires []` ; empreintes figées après chargement `12/12 PASS` ;
- étape 4 : `Contrôles 5D-A1 : 10/10 PASS` ; statut final `Statut 5D-A : PASS — run-5c PASS ; Contrôles 5D-A1 : 10/10 PASS ; …`.
- `run-5b` (facultatif, `corpus_lot.py` a changé) : inchangé, 290/290, 2 BLOCKED, 20 INFO, auto-contrôle 13/13.

Point de vigilance : l'inventaire relit les mots et leurs cadres avec `pdftotext -bbox`. Le passage local utilise
poppler 24.02 ; l'image Docker a poppler 22.02. Une différence de découpage des mots ferait échouer D04 à D06 ou D11 :
ce serait un écart d'outil à analyser, pas un écart du document. Vérification préalable faite avec poppler 22.02 (hors
Docker, sans base) : inventaire 12/12, auto-contrôle 23/23, `load.sql` des lots identique.


## Résultats obtenus (5D-A1 / 5D-A2 et non-régression, 2026-10-05)

Passage fait par l'utilisateur le 2026-10-05. Archive : `docs/step-5/evidence/docker-postgis-5da-2026-10-05/`
(copies non modifiées de `results/5b`, `results/5c`, `results/5da` renvoyées dans `foret-5DA_A1A2.zip` ;
`MANIFEST.md` ; `SHA256SUMS.txt`). Les journaux de console n'ont pas été transmis : ils ne sont ni archivés ni
reconstitués.

- `run-5da` (`docker compose run --rm runner bash /src/docker/runner/run-5da.sh`), terminé à 2026-10-05T15:43:31Z :
  lint 0 erreur sur 2 lots ; fichiers CNPF VERIFIED, `user_supplied`, aucun téléchargement ; inventaire 5D-A 12/12 PASS,
  632 relevés, 0 BLOCKED ; auto-contrôle 23/23 ; `run-5c` enchaîné PASS (T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52,
  0 BLOCKED, 0 INFO, sémantique 360/360, inventaire 5C 863/0/28, empreintes figées 12/12) ; 2 documents, 15 citations,
  aucun territoire ; chargement deux fois, idempotent ; contrôles 5D-A1 10/10 PASS ; empreintes figées après chargement
  12/12. **Aucun BLOCKED en 5D-A.**
- `run-5b`, terminé à 2026-10-05T15:31:49Z : **290/290 PASS ; 2 BLOCKED ; 20 INFO** ; auto-contrôle 13/13. Les deux
  BLOCKED sont connus et inchangés : B16 (relations SER ↔ communes non établies, couche géographique officielle non
  disponible) et B34 (appartenance des communes pilotes à la SER G23 non vérifiable, même raison). Les B01 des trois
  fichiers COG passent de INFO à PASS grâce à un vrai retéléchargement concordant (observation indépendante
  `chain_fetch`) ; ce n'est pas une validation humaine, les empreintes restent `observed`. Au moment de ce passage, le
  verrou du dépôt n'était pas modifié ; l'observation y a été reportée ensuite (section « Correction finale »).

Statut : 5D-A1 / 5D-A2 VALIDÉ pour le périmètre technique testé sous Docker le 2026-10-05 ; non validé juridiquement.

## Correction finale (2026-10-05) : report des observations COG dans le verrou canonique

Décision de l'utilisateur : l'observation `chain_fetch` du 2026-10-05 des trois fichiers COG 2026, obtenue par un vrai
retéléchargement concordant, est reportée dans `sources/corpus/sources.lock.json` (entrées `cog-2026-region`,
`cog-2026-departement`, `cog-2026-commune` seulement ; recopiée telle quelle depuis
`evidence/docker-postgis-5da-2026-10-05/5b/sources.lock.after-fetch.json`). SHA-256, tailles, URL et statut `observed`
inchangés ; aucune validation humaine. Les copies de résultats archivées ne sont pas modifiées ; seuls le `MANIFEST.md`
de ce dossier (addendum) et son `SHA256SUMS.txt` sont mis à jour.

**Contrôle local après report** (cloud, PostgreSQL 16 + PostGIS ; CSV du COG conservés, **aucun téléchargement** —
`downloaded: false` pour les trois fichiers) — ce n'est pas un passage Docker :

- `run-5b` : 290/290 PASS ; 2 BLOCKED (B16, B34) ; 20 INFO ; B01 des trois fichiers COG PASS sur la seule base du verrou
  historisé (`chain_fetch`) ; auto-contrôle de la chaîne 13/13 ; la copie du verrou en résultat est identique au verrou
  canonique (aucune nouvelle observation, puisque rien n'a été téléchargé).
- `run-5da` : `run-5c` PASS (T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, 0 BLOCKED, 0 INFO, empreintes figées 12/12) ;
  inventaire 5D-A 12/12 PASS, 632 relevés, 0 BLOCKED ; auto-contrôle 23/23 ; contrôles 5D-A1 10/10 ; empreintes figées
  après chargement 12/12 ; statut 5D-A PASS.

**À faire sous Docker par l'utilisateur** (sans supprimer les CSV du COG) :

```powershell
docker compose run --rm runner bash /src/docker/runner/run-5b.sh    # attendu : 290/290 ; 2 BLOCKED ; 20 INFO ; 13/13
docker compose run --rm runner bash /src/docker/runner/run-5da.sh   # attendu : statut 5D-A PASS (5C PASS, 10/10, 12/12, 23/23)
```

Si `run-5b` ne redonne pas 290/290 et 20 INFO, s'arrêter et analyser : ne pas contourner le contrôle.

## Appli PSG (`tooling/psg`, lots G1 à G38) : `run-psg`

Ajouté le 12/12/2026 (lot G38). Les campagnes `run-4d` / `run-5c` / `run-5da` ne lancent pas les tests Python de l'appli
PSG ; `run-psg` les lance dans le conteneur `runner` (Python de l'image, openpyxl 3.1.5), sans réseau ni base, sur une
copie du dépôt sans `data/` (seul `data/reference` est recopié). Pas besoin de reconstruire l'image. Dossier suggéré :
`docs/step-5/evidence/docker-psg-<date>/`.

```powershell
docker compose run --rm runner bash /src/docker/runner/run-psg.sh 2>&1 | Tee-Object -FilePath "$d/run-psg.log"
```

Ligne attendue en fin de journal : `Statut run-psg : PASS` (sinon `FAIL`, journal gardé tel quel).
