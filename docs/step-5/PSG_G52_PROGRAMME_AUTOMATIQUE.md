# PSG-G52 — L'application rédige les traitements et propose tout le programme (2026-12-12, soir)

Suite du recadrage du 12/12/2026 (« je veux que tout soit rédigé par l'application, à partir de données que je donne »).

## Ce qui change

- `auto_texte.programme()` :
  - 5.1-1 : par unité, traitement (colonne de la matrice SRGS p. 72-73) et nature des coupes de la fiche choisie
    dans la feuille « Itinéraires ».
  - 5.1-2 : essences en place (surface terrière des placettes du téléphone), rotation et prélèvement maximal des seules
    règles **validées** par le propriétaire (groupe d'essences saisi), surface terrière visée si la règle la donne ;
    fiche 7.0 : limite de 10 % de la surface forestière et part réelle de l'unité, « à revoir » si elle est dépassée.
    La dimension de récolte n'est pas écrite (aucune fiche ne la fixe).
  - 5.3-1 : travaux des règles de travaux validées pour chaque itinéraire, à dater lors des visites.
- `build_psg_docx.py` : 5.1 et 5.3 reçoivent ces propositions (imprimées « à valider »).
- `saisie.py` : mêmes propositions dans l'écran Rubriques.
- `saisie.html` (écran Programme) : bouton « Ajouter les N coupes proposées au programme ». Le taux écrit est le
  plafond de la règle (« au plus N % »), signalé « plafond du SRGS, à ajuster » en observation ; un plafond strict
  (« moins de ») reste à fixer. Rien n'est enregistré sans « Enregistrer ».

## Essai sur Bois d'entraînement V2

Brouillon d'essai (non enregistré comme fiche) : rempli 19, partiel 5, à compléter 3 (avant G51 : 14 / 8 / 5).
Écran Programme : 9 coupes ajoutées d'un clic (éclaircies 2-T2, coupes d'amélioration 3-T3), taux « au plus 30 % » /
« au plus 25 % » ; annulé ensuite, fiche v18 inchangée. La proposition 5.1-2 signale que 1-T1 (moindre intervention)
fait 16,8 % de la forêt, au-delà des 10 % de la fiche 7.0.

## Tests

211 tests unitaires OK, en local (pas Docker). Preuves :
[evidence/local-psg-g52-2026-12-12/](evidence/local-psg-g52-2026-12-12/README.md).
