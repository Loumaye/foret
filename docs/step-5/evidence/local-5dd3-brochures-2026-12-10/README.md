# Preuves LOCALES — verrouillage des 25 brochures chênes et Douglas (2026-12-10) (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/5dc3a-lot-ign`, au-dessus de `cfaecf1` (lot IGN), arbre de travail avant commit. Aucune migration.
Journal brut de `docker compose run --rm -T runner run-5da`, copié sans modification.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-5da-1.log` | `run-5da` | code 0 : run-5c PASS (empreintes figées **12/12**) ; prepare **80 documents, 178 citations** ; 5D-A1 **10/10** (A01 : 80 documents, dont 25 brochures `cnpf_technical` / `guide_sylvicole`, vérification `unknown`, sans URL ni date ; A02 : 178 citations sur leur page) ; inventaires inchangés ; empreintes figées après chargement **12/12** |

Le test négatif A01 du lot IGN (`evidence/local-5dc3a-ign-2026-12-10/`) couvre le même contrôle ; non répété ici.
run-5b et run-4d non relancés : aucun fichier qu'ils couvrent n'est modifié.
Fichiers de résultats suivis par Git réécrits par ce passage : restaurés, jamais ajoutés au commit.
