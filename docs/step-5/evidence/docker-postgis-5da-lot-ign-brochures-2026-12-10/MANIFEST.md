# Preuve Docker PostGIS — lot IGN, 25 brochures CNPF et inventaires de brochures (2026-12-10)

Exécution faite par l'utilisateur sur son poste (Docker, PostgreSQL + PostGIS), dans le dépôt `foret-5DA_A1A2/foret`,
branche `feat/5dc3a-lot-ign` au commit `a9b1ff1`, commande `docker compose run --rm -T runner run-5da`
(fin à 2026-12-10T10:04:50Z). Les fichiers de résultats écrits par cette commande dans `docs/step-5/results/5c/` et
`docs/step-5/results/5da/` sont recopiés ici **sans modification**. Le journal de console complet n'a pas été
transmis : seule la fin de la sortie a été collée dans la conversation (ligne de statut 5D-A), elle concorde avec
`5da/status.json`. Rien n'est reconstitué.

| Contrôle | Résultat | Fichier |
| --- | --- | --- |
| lots du corpus | lint 0 erreur sur 75 lots ; 80 fichiers VERIFIED | `5da/lint.txt`, `5da/files.jsonl` |
| run-5c (non-régression) | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; 0 BLOCKED ; empreintes figées 12/12 (2026-12-10T10:03:42Z) | `5c/status.json`, `5da/run-5c.log` |
| préparation | 80 documents, 178 citations, aucun territoire | `5da/prepare.txt`, `5da/load-5da.sha256` |
| chargement deux fois ; A01–A10 | 10/10 PASS (A01 étendu aux lots `fr-ign-stations-*`) | `5da/checks-5da.txt` |
| inventaires 5D-A, 5D-A2 bis et ter | 12/12 × 17 ; auto-contrôle 26/26 | `5da/inventory-*.jsonl` |
| inventaires stations | Morvan 2015 9/9 (auto-contrôle 17/17) ; Autunois-Uchon 8/9 + 1 NON_EVALUABLE (auto-contrôle 15/15) | `5da/inventory-stations-*` |
| inventaires de brochures | 7/7 PASS × 13 ; auto-contrôles 18/18 × 11 et 15/15 × 2 | `5da/inventory-brochure-*` |
| empreintes figées après chargement | 12/12 PASS | `5da/frozen-after-5da.txt` |
| statut | PASS (2026-12-10T10:04:50Z) | `5da/status.json`, `5da/summary.txt` |

- Validation **technique** du périmètre testé : verrouillage et chargement des guides IGN et des 25 brochures,
  contrôles des inventaires. **Aucune validation humaine** des énoncés relevés (tous UNREVIEWED, `activation: NONE`),
  aucune ambiguïté tranchée (AMB-1 à AMB-16 ouvertes), aucune validation juridique (droits : question Q5 ouverte).
- Les transcriptions des fiches du Morvan (scans) sont déclarées VISUAL : ce passage ne vérifie pas leurs extraits.
- Le NON_EVALUABLE de l'inventaire Autunois-Uchon est connu et inchangé.
- `run-5b` relancé ensuite par l'utilisateur sur la même branche et le même commit (`a9b1ff1` ; fin à
  2026-12-10T10:41:23Z) : **Contrôles 5B 290/290 PASS ; BLOCKED 2 (B16, B34, connus et inchangés) ; INFO 20** ;
  auto-contrôle de la chaîne **13/13 PASS**. Fichiers recopiés sans modification dans `5b/`, empreintes dans
  `SHA256SUMS-5b.txt` (créé le 2026-12-10 ; `SHA256SUMS.txt`, créé avant, n'est pas modifié). Le verrou du dépôt
  n'est pas modifié : l'observation éventuelle du téléchargement ne figure que dans `5b/sources.lock.after-fetch.json`.

`SHA256SUMS.txt` est créé le 2026-12-10 sur les fichiers reçus : il atteste leur intégrité à partir de cette date.
