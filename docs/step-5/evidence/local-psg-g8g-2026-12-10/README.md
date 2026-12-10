# Preuves locales PSG-G8g (2026-12-10) — exécution locale, PAS une validation Docker

Corrections du relevé des règles du SRGS BFC 2023 (`tooling/psg/regles_srgs_bfc_2023.json`), proposées au propriétaire à
20 h 57 (points 2 et 3) et à 21 h 38 (« hors éclaircies »), heure de Paris.

Accord : à la question « Je corrige aussi le relevé des règles sur les points en attente : les « moins de », le taillis
simple, et la mention « hors éclaircies » pour les diamètres ? » (21 h 38), le propriétaire a répondu « Ok, maintenant on fait
quoi? » (21 h 48). L'assistant a lu ce « Ok » comme l'accord demandé et l'a annoncé à 21 h 49. Question, réponse et lecture
sont consignées telles quelles dans le relevé (`corrections`). Les règles corrigées restent `validated`.

Corrections, chacune revérifiée dans le PDF avant écriture :
1. « Moins de » (limite exclue) au lieu de « au plus » : G04 « inférieurs à 10 % » (p. 74) ; F41 « < 25 % » (p. 86) ; F42
   futaie « < 25 % » et taillis « les suivantes moins de 25 % » (p. 86) ; F51 « < 30 % » et « < 50 % avec cloisonnements »
   (p. 89) ; F53 « les suivantes moins de 25 % » (p. 90) ; F551 « < 50 % » (p. 91). Les valeurs ne changent pas ; un marqueur
   `…_strict` est ajouté. Restent « au plus » : F12a et F12b (« ≤ », p. 77), F13 (« prélèvement maximal de 25 % », p. 78),
   premières interventions (« jusqu'à 50 % », p. 86 et 90).
2. F12r (400 tiges viables, 300 tiges d'avenir) : fiche 5.5.2 retirée du champ ; elle rend la reconstitution obligatoire
   (p. 92) sans donner ces densités. Tableau par densité de plantation : p. 77.
3. Diamètres d'exploitabilité (SRGS-D) : note complétée, « ne concerne pas les éclaircies, ni les coupes intermédiaires, ni
   les coupes d'urgence » (p. 104) ; « hors éclaircies » (figure 24, p. 105).

Moteur (`propositions.py`) : un taux saisi ÉGAL à une limite « moins de » devient une alerte ; le tableau des passages
proposés écrit « moins de 25 % » ; pour la fiche 4.2 la base est précisée (« de V ou G de la futaie », p. 86).

Non corrigé, car hors de la question posée au propriétaire (à lui soumettre) : note de G02 (« sauf cas particulier argumenté »,
p. 74 ; déjà dans le message du moteur) ; avis « à argumenter » de la moindre intervention (ajouté en G8e, à confirmer) ;
F431, couvert « voisin de 30 % après coupe et inférieur à 70 % avant coupe » (p. 87) relevé sous des clés `…_max_pct`
(valeurs non utilisées par le moteur).

- `unit-tests.txt` : 32/32 (PG32 nouveau : limites strictes, champ de F12r, note des diamètres).
- `combes-build.txt`, `combes-check.txt` : fiche v7, 18 rubriques remplies, 6 partielles, 3 à compléter ; brouillon conforme.
- `combes-diff.txt` : seules 4 cellules du brouillon changent (7-T3, fiche 4.2 : « 25 % » devient « moins de 25 % de V ou G de
  la futaie »). `combes-manifest.json` : identique au précédent (8 passages, 1 alerte, 30 NON_EVALUABLE, 3 itinéraires à
  choisir) ; aucune des 47 coupes du programme n'est à une valeur limite.
