# Preuves locales PSG-G8i (2026-12-10) — exécution locale, PAS une validation Docker

Contrôle des taux saisis dans la feuille « Coupes » : limites propres à la première intervention et aux coupes avec
cloisonnements, déjà présentes dans les règles VALIDÉES le 2026-12-10 (aucune règle ni valeur nouvelle).

- SRGS-F12a et F12b (fiches 1.1 et 1.2) : « 1ère intervention ≤ 45 % V ou G » (p. 77), au lieu de 30 % (feuillus) ou 35 %
  (résineux) pour les éclaircies suivantes.
- SRGS-F51 (fiche 5.1) : « < 50 % avec cloisonnements » (p. 89), au lieu de « < 30 % ».
- SRGS-F53 (fiche 5.3) : 1ère intervention « jusqu'à 50 % », « les suivantes moins de 25 % » (p. 90). Jusqu'ici le moteur ne
  contrôlait aucun taux pour cette fiche ; les passages proposés affichent désormais « moins de 25 % ».
- La nature de la coupe est du texte libre : « 1re », « 1ère », « première » désignent la première intervention, et
  « cloisonnement » une coupe avec cloisonnements. Quand un taux dépasse la limite générale mais respecte l'autre, l'alerte le
  dit et indique quoi écrire dans la nature de la coupe.
- Non traité : les limites qui portent sur le seul taillis (fiche 4.1, 1re intervention dans le taillis jusqu'à 50 % ;
  fiche 4.2, taillis), car la feuille « Coupes » n'a qu'un taux par coupe.
- Tableau des passages proposés : sur le premier passage de chaque unité, la cellule « Taux maximal » rappelle entre
  parenthèses la limite de la 1re intervention ou avec cloisonnements.

Résultats :
- `unit-tests.txt` : 35/35 (PG35 nouveau ; PG32 : F53 compte parmi les limites strictes).
- `combes-build.txt`, `combes-check.txt` : fiche de saisie v7, brouillon conforme. Le brouillon, son manifeste et l'essai à
  statuts forcés de G8h sont identiques avant et après (aucune coupe des Combes n'est concernée : taux saisis de 20 et 25 %).
