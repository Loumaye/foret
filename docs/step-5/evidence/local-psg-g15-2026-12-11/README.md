# Preuves locales PSG-G15 — classeur officiel des tableaux du formulaire CNPF 2026 (2026-12-11)

Exécutions **locales** (PC de François, Python 3 bibliothèque standard ; Excel par COM pour la seule relecture),
**PAS une validation Docker**. Cadrage et résultat : [PSG_G15_CADRAGE_TABLEAUX_CNPF.md](../../PSG_G15_CADRAGE_TABLEAUX_CNPF.md).

| Fichier | Contenu |
|---|---|
| [tests-unitaires.txt](tests-unitaires.txt) | 6 tests PsgG15 (PG60 à PG65) ; suite complète 88/88 |
| [combes-build.txt](combes-build.txt) | chaîne des Combes, totaux, valeurs lues dans Excel, rapprochement avec le programme |
| [combes-repartition-par-libelle.txt](combes-repartition-par-libelle.txt) | répartition proposée par l'assistant (lecture IA, **non validée**) |
| [combes-v2-validation.txt](combes-v2-validation.txt) | validation de François (16 h 54) : OLD « non », répartition validée, classeur v2, brouillon v23 |
| [non-regression.txt](non-regression.txt) | brouillon Word v22 identique à la relance |
| [empreintes.sha256](empreintes.sha256) | empreintes des entrées et sorties (le PDF dépend de l'export Excel, il n'est pas reproductible octet pour octet) |

Le classeur rempli, le fichier de répartition et le PDF restent hors git (`data/combes/tableaux-cnpf-2026-12-11/`).
La répartition des coupes et travaux dans les colonnes du formulaire est une **proposition de l'assistant** : chaque
tableau concerné porte la mention « Proposition de l'assistant (lecture IA, non vérifiée) » tant que François ne l'a
pas validée par écrit.
