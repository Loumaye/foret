# PSG-G20 — Propositions de description des peuplements d'après l'ancien PSG (2026-12-11, soirée)

Demande : François (« vasy »), sur la proposition de préremplir la description des 11 types de peuplement encore vides
« depuis les données, tu n'auras plus qu'à relire ». Exécution **locale**, PAS une validation Docker.

## 1. Principe

L'écran Peuplements (G17) reste un écran de saisie : la description est celle du rédacteur. L'assistant a lu l'ancien
PSG des Combes (document du propriétaire : description des 13 types p. 7 à 9, « Règle de culture » p. 12 à 16) et écrit,
pour chaque case qu'il renseigne, une proposition courte avec sa page. Elle s'affiche sous la case ; un clic la reprend
(source « ancien PSG »), un autre bouton reprend toutes les cases encore vides du type. Rien n'est repris sans clic ;
une case déjà remplie n'est remplacée que par le bouton « Remplacer » de cette case.

## 2. Données (data/, hors Git)

- `data/combes/psg-2026-12-10/propositions-peuplements.json` : 45 cases pour T3 à T13 (T1 et T2 déjà décrits par
  François d'après le relevé de terrain). Lecture IA de l'ancien PSG, non vérifiée, avec l'empreinte du PDF.
- Chiffres repris tels qu'écrits, jamais calculés ni corrigés. Écart signalé sans choix : T6, « 113 tiges/ha à partir
  de 20 cm et 244 tiges/ha de 10-15 cm » (p. 9) contre « environ 890 tiges/ha dont seulement 230 Douglas » (p. 14) ;
  les deux sont donnés.
- Rien sur la structure en petits / moyens / gros bois quand l'ancien PSG ne la dit pas (aucune classe de diamètre
  inventée) ; la vigueur seulement pour T8 (« très bonnes hauteurs »).

## 3. Code

- `tooling/psg/saisie.py` : `Session(..., pe_props=)`, `stand_proposals()` (refus d'un fichier qui cite un type ou une
  case inconnus, ou un texte vide), `peuplements()["props"]` ; clé facultative de configuration
  `peuplements_propositions`, sinon `propositions-peuplements.json` à côté de la configuration.
- `tooling/psg/saisie.html` : bandeau du type (nombre de cases proposées, bouton « Reprendre les cases vides ») et
  proposition sous chaque case (« Reprendre » / « Remplacer »).
- `tooling/psg/test_saisie.py` : `test_stand_proposals`.

## 4. Vérifications (locales)

- Tests `tooling/psg` : 105/105.
- Essai sur copie : T3, « Reprendre les 5 cases vides » remplit les cinq cases avec la source « ancien PSG », la ligne
  du tableau 4.3 se met à jour, le type passe « décrit » (3/13) ; rien enregistré.

## 5. Reste ouvert

- Relecture et reprise case par case par François ; compléments de terrain (structure, vigueur, état sanitaire).
- Strates d'inventaire « à confirmer » pour T3, T6, T7, T8, T10 à T13 (choix G17, inchangé).

Preuves : [evidence/local-psg-g20-2026-12-11/](evidence/local-psg-g20-2026-12-11/README.md).
