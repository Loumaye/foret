# PSG-G57 — Programme enregistré, brouillon allégé, écran « À vous » (2026-12-13, nuit)

- Vérifié sur V2 (fiche d'essai) : le bouton « Ajouter les N coupes proposées » puis Enregistrer écrit bien les 9 coupes
  (fiche v19) ; la rubrique 5.2 passe à « remplie ». Les fiches v18 et v19 restent intactes.
- Correction : la surface de coupe ajoutée reprenait la surface arrondie de l'unité (0,63) et déclenchait le contrôle
  « surface de coupe supérieure à celle de l'unité » (0,6266). Elle reprend maintenant la surface exacte.
- Nouveau bouton « Ajouter les N visites prévues par les fiches au programme des travaux » : visites après chaque coupe
  et à mi-rotation, telles que la fiche SRGS les demande (règle et page en observation). V2 : 9 visites, fiche v20,
  alerte « aucune visite diagnostic » levée.
- Brouillon allégé : quand tous les passages proposés sont déjà au programme, une phrase remplace le tableau ; idem
  pour les visites ; sources par case de la rubrique 4.3 regroupées (source majoritaire, puis exceptions) ; liste des
  lignes vides du tableau de la page 10 retirée. V2 : 745 → 671 paragraphes.
- Écran « À vous » (menu Rubriques) : signature, rédacteur, surface pour agrément, objectifs, DEFI, engagements
  fiscaux, avec deux réponses rapides « aucun ». L'application ne remplit jamais ces réponses.

218 tests unitaires OK, en local (pas Docker) : [evidence/local-psg-g57-2026-12-13/](evidence/local-psg-g57-2026-12-13/README.md).
