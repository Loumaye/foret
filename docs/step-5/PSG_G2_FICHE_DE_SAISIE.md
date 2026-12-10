# PSG-G2 — Fiche de saisie Excel des textes et choix du propriétaire — 2026-12-10

**Statut : LOCAL UNIQUEMENT (non intégré à une campagne Docker), brouillon NON VALIDÉ.**

Étape 2 de l'ordre validé par François le 2026-12-10 (« vasy », 16 h 39 UTC) ; suite de `PSG_G1_GENERATEUR_BROUILLON.md`.

## 1. Principe

- Chaque élément « À COMPLÉTER » du brouillon devient une **question** à clé stable (`<rubrique>-<n>`, ex. `4.2-1`) ;
  le manifeste du brouillon les liste (`questions`).
- `tooling/psg/psg_form.py` écrit la fiche `Fiche_saisie_*.xlsx` (feuille « Saisie » : Clé | Rubrique | Question |
  Réponse ; seule la colonne Réponse est à remplir ; `--prefill` reprend les réponses d'une fiche précédente).
- `build_psg_docx.py --answers FICHE.xlsx` imprime chaque réponse sous sa question, avec la mention
  « déclaration du propriétaire ou du gestionnaire (fiche …, sha256 …), non vérifiée par l'application » ; une question
  sans réponse reste dans l'encadré « À COMPLÉTER ».
- Statut d'une rubrique : `rempli` si toutes ses questions ont une réponse ; `partiel` si elle a des données de
  l'application ou une partie des réponses ; sinon `a_completer`.
- Refus : clé inconnue (fiche d'une autre version), clé en double, feuille ou en-tête absents.
- Les réponses sont des déclarations : l'application ne les vérifie pas et ne les transforme pas en règles.

## 2. Résultat sur les Combes

43 questions. Sans réponse : 8 rubriques partielles, 17 à compléter (2.3 et 3.1 reçoivent désormais les pentes
d'inventaire et les essences principales). Cellules « À COMPLÉTER » retirées des tableaux (canton, engagements
fiscaux) : ces éléments sont des questions.

## 3. Contrôles

`tooling/psg/test_build_psg_docx.py` : PG01–PG12 (PG09 aller-retour fiche → brouillon, caractères spéciaux ;
PG10 toutes réponses ⇒ 25 rubriques remplies et aucun encadré ; PG11 clé inconnue signalée ; PG12 clé en double
refusée) : 12/12 en local. Aller-retour réel par Microsoft Excel : `evidence/local-psg-g2-2026-12-10/excel-aller-retour.txt`.

## 4. Suite

Étape 3 : programme de coupes et travaux structuré (une ligne par intervention, contrôles : unités existantes, années
dans la période, surfaces).
