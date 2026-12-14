# Lot G97 — rédaction rapprochée du PSG des Combes (exécution LOCALE, PAS Docker)

Demande de François (14/12/2026) : « Qu'est-ce qui peut être encore amélioré dans le PSG pour qu'il ressemble à celui
que je t'avais envoyé à l'origine […] des Combes ». Le plan reste celui du formulaire CNPF 2026 ; seule la rédaction
se rapproche des Combes.

- 4.3 : chaque type de peuplement est décrit en phrases (`stand_prose`) à partir des cases de la feuille
  « Peuplements » telles qu'écrites et des chiffres des placettes de ses unités (composition et grosseurs en part de
  surface terrière). La proposition séparée « pour chaque type… » n'est plus imprimée quand toutes les unités à
  placettes sont décrites dans leur type.
- 5.1 : l'argumentaire de chaque unité donne les travaux saisis dans l'ordre où ils commencent
  (`argumentaire.works_sentence`), années au format du tableau 5.2.
- 4.4 : phrase de synthèse du parcellaire (nombre, plus petite, plus grande, moyenne) ; tableau « parcelle forestière →
  parcelles cadastrales → surface » imprimé seulement si chaque parcelle forestière a au moins une parcelle cadastrale
  dans l'annexe 1, sinon note au rédacteur.
- V : « Le présent plan est prévu pour N ans, de A à B inclus. » (pas de date au jour près, qui dépend de l'agrément).

Aucune règle, aucun seuil, aucune valeur ajoutés. Tests : `tests-unitaires.txt` (284 tests, OK, local).

- Correctif (même soir) : la note au rédacteur sur les diamètres d'exploitation indiquait l'écran Programme ; la case est dans Rubriques > « À vous » > « Vos souhaits, unité par unité ». Tests : `tests-unitaires-2.txt` (284, OK, local).
