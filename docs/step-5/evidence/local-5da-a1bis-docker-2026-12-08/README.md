# Preuves LOCALES 5D-A1 bis (verrouillage des 16 guides CNPF) — 2026-12-08 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/5da-cadrage-16-guides-cnpf` au-dessus de `22b6fd0` (= `main`). Aucune migration. Journaux bruts de
`docker compose run --rm -T runner <commande>`.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-5da-1-echec-a01.log` | `run-5da` (premier passage, conservé) | code 1 : A01 FAIL, A02–A10 PASS. Cause : la liste attendue est triée par Python, la liste obtenue par `ORDER BY document_code` de la base (collation : « CHENE-ROUGE » / « CHENES-BLANCS ») ; mêmes 18 éléments, ordre différent. Correctif : `check_5da.py` trie aussi la liste obtenue avant comparaison (le contenu comparé est inchangé). |
| `run-5b.log` | `run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants B16, B34 ; INFO 20), 13/13 |
| `run-4d.log` | `run-4d` | code 0 : base **2037/2037** ; **Combes 26/26** ; harnais 4/4 |
| `run-5da-2.log` | `run-5da` (après correctif) | code 0 : run-5c PASS (T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes figées 12/12) ; 5D-A1 **10/10** (18 documents, 98 citations) ; inventaire 5D-A2 12/12 ; auto-contrôle 23/23 ; empreintes figées après chargement 12/12 |

Fichiers de résultats suivis par Git réécrits par ces passages : jamais ajoutés au commit.
