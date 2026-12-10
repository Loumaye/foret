# PSG-G3 — Programme de coupes et travaux structuré — 2026-12-10

**Statut : LOCAL UNIQUEMENT (non intégré à une campagne Docker), brouillon NON VALIDÉ.**

Étape 3 de l'ordre validé par François le 2026-12-10 ; suite de `PSG_G2_FICHE_DE_SAISIE.md`.

## 1. Saisie

Feuille « Programme » de la fiche de saisie (`psg_form.py`) : une ligne par intervention — année, parcelle forestière ou
unité de gestion, nature et surface de la coupe, taux de prélèvement, travaux et surface, OLD (oui/non) avec
infrastructure et périmètre, observations (colonnes des tableaux de coupes et travaux du formulaire CNPF 2026).
Listes **proposées** pour la nature des coupes et des travaux, tirées du lexique de la notice CNPF (2016, p. 4) et des
tableaux 2026 ; une autre valeur reste acceptée (aucune règle n'est tirée de ces listes). `--prefill` recopie le programme
d'une fiche précédente. La question libre 5.2-1 de PSG-G2 est remplacée par cette feuille.

## 2. Contrôles du générateur (lignes refusées listées dans le PSG, jamais reprises)

Année entière dans la période du PSG ; parcelle ou unité existante (casse ignorée, « 3.0 » d'Excel accepté) ; au moins
une coupe ou des travaux ; surface positive pour chaque nature saisie, au plus égale à la surface déclarée de la parcelle
ou de l'unité ; OLD vide, oui ou non, et infrastructure obligatoire si oui (notice DFCI 2026). Rubrique 5.2 : `rempli`
si au moins une ligne valide et aucune refusée ; `partiel` si des lignes sont refusées ; sinon `a_completer`.
Ces contrôles sont de cohérence ; ils ne valident ni la sylviculture ni la conformité au SRGS.

## 3. Contrôles

PG01–PG15 : 15/15 en local (PG13 reprise et tri ; PG14 cinq motifs de refus ; PG15 aller-retour de la feuille).
Aller-retour réel par Excel : `evidence/local-psg-g3-2026-12-10/excel-aller-retour.txt`.

## Mise à jour PSG-G7b (2026-12-10) : coupes et travaux séparés

À la demande de François (« le tableau de coupe et travaux doit être en 2 parties, c'est 2 choses distinctes ») :
la fiche de saisie a deux feuilles, « Coupes » (année, parcelle, nature, surface, taux de prélèvement, OLD, observations) et
« Travaux » (année, parcelle, nature, surface, observations), et la rubrique 5.2 du PSG présente deux tableaux distincts avec
leurs surfaces cumulées. Une ancienne fiche avec la feuille unique « Programme » reste lue ; `--prefill` répartit ses lignes
mixtes sur les deux feuilles. Contrôles : PG01–PG27, 27/27 en local (PG13 et PG15 adaptés).
