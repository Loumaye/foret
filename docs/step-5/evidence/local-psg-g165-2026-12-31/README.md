# Lot G165 : forme des phrases qui partent dans le PSG Word (31/12/2026), essai LOCAL, PAS Docker

Seule la forme change ; aucun chiffre, aucune règle, aucun fond.

- Dates des sources en jour/mois/année (relief, enjeux, risques, cartes, accès et eau) au lieu de 2026-12-14.
- Tirets longs remplacés par « : » ou « · » (propriétaire, unité stationnelle et son titre, OLD, « NON ÉVALUABLE », pied de page).
- Accords : « parcelle » ou « parcelles », « point » ou « points », au lieu de « (s) ». Les titres du formulaire du CNPF (« Propriétaire(s) », « Gérant(s) », « Parcelle(s) forestière(s) ») restent tels quels.
- Description des peuplements : une case qui finit par un point ne donne plus deux points de suite, dans le brouillon comme dans l'aperçu de l'écran.
- Source du plan d'inventaire : le chemin de fichier technique est retiré.
- Questions 4.4 : « ci-dessus » devient « de la rubrique 4.4 ».

Contrôles : brouillon Word produit avant et après sur les données d'essai, textes comparés ligne à ligne : seules des lignes de ce genre changent (tirets du tableau 5.5 et du pied de page, question 4.4). Une ligne de la rubrique 2.4 diffère aussi, mais elle diffère déjà entre deux productions du même code (ordre des espèces citées non stable, défaut ancien, non corrigé ici). Les données d'essai n'ont pas de point doublé ni de parcelle en servitude : ces cas sont couverts par les tests seulement. 437 tests locaux OK, dont 2 nouveaux (`test_g165.py`) ; quatre textes attendus de `test_build_psg_docx.py` suivent la nouvelle écriture. Tous les fichiers Python de `tooling/psg` relus sans erreur de syntaxe par le Python 3.11 du conteneur (analyse seule, pas une validation Docker).

## Reste

- Libellés non touchés car ils changeraient le sens : question 2.2-1 (« l'application ne choisit pas »), 2.3 (« bloqués par les droits »), 4.3 (« non encore construit », « non enregistrée »), unité absente de la proposition 5.1-2, reste à faire de 2.1 et 5.2.
- Ordre des espèces de la rubrique 2.4 à rendre stable.
