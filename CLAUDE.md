# CLAUDE.md — Appli PSG (dépôt `foret`)

Application française d'aide à l'élaboration d'un Plan Simple de Gestion forestier (PSG), traçable : observations,
données sourcées, calculs explicites, diagnostics et décisions humaines strictement séparés.

## À lire avant toute proposition ou modification

1. [`docs/REPRISE_CHATGPT.md`](docs/REPRISE_CHATGPT.md) — contexte de reprise (10 octobre 2026) : historique des
   lots, dernière campagne Docker, garde-fous, limites, méthode de travail, point de reprise.
2. [`docs/step-5/STATUS.md`](docs/step-5/STATUS.md) — **référence des statuts** ; il prévaut sur tout résumé.
3. Le document du lot concerné dans `docs/step-5/` et ses preuves dans
   [`docs/step-5/evidence/`](docs/step-5/evidence/) (`local-*` = exécutions locales ; `docker-*` = exécutions Docker
   de l'utilisateur, avec `MANIFEST.md` / `SHA256SUMS.txt`).

Lire ces documents **avant de proposer le prochain lot**. Le prochain lot métier n'est pas décidé : proposer, cadrer
(dépendances, critères d'acceptation, preuves), puis attendre l'accord de l'utilisateur avant toute implémentation.

## Garde-fous

- **Statuts factuels** : ne déclarer que ce que les tests et les journaux démontrent ; ne jamais réécrire un statut
  historique sans justification datée.
- **Tests locaux ≠ Docker** : une exécution locale n'est jamais présentée comme une validation Docker. L'utilisateur
  lance lui-même Docker (PowerShell, racine du dépôt) ; donner **une seule commande Docker à la fois** ; ne jamais
  écraser ni modifier un journal, y compris d'échec.
- **Migrations historiques protégées** : ne jamais modifier une migration existante (`packages/db/migrations/`,
  44 fichiers jusqu'à `0033`) ; corriger par une nouvelle migration, testée et documentée.
- **Corpus figé** : 12 empreintes 5C figées ; garde-fou de `tooling/corpus/rules_5c.py` actif ; seules exceptions
  nominatives `0030_corpus_access_scope.sql`, épinglée par SHA-256, et, depuis le 2026-12-11 (décision N1-Q4 de
  l'utilisateur) `0045_species_combes_additions.sql`, épinglée de même — pas une permission générale.
- **`NON_EVALUABLE`** (ou `not_computable`) avec motif quand une donnée obligatoire manque ; jamais de valeur inventée.
- **Aucune validation humaine, scientifique, pédologique, botanique, juridique ou réglementaire simulée** ; règles
  DRAFT / candidate tant qu'aucun humain habilité ne les a relues ; méthodes bloquées (Bruand, D-19, RP 2008) non
  exécutables.
- **Aucune recherche Internet approfondie ni prise de contact externe** sans demande explicite.
- Pas d'interface ni d'API prématurées ; `data/` reste hors git.
- Travailler et répondre **en français** ; privilégier la progression métier ; pas d'audit de sécurité sans fin.
