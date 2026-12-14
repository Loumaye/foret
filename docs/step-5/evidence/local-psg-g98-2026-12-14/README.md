# Lot G98 — PSG encore amélioré (exécution LOCALE, PAS Docker)

Demande de François (14/12/2026) : « qu'est-ce qu'on pourrait encore améliorer dans le PSG ».

- Correcteur (`correcteur.auto_fix`) : locutions figées que Grammalecte ne signale pas (« de part la » → « de par la »,
  « quand t'a elle » → « quant à elle », « toute fois » → « toutefois », « ainsi qu'a » → « ainsi qu'à », « en foret »,
  « bois d'œuvres », « de chauffages », « résistant a la ») appliquées même sans Grammalecte ; première lettre accent
  près (« erable » → « érable », « Erable » en tête d'élément → « Érable ») ; première suggestion grammaticale
  acceptable au lieu de la seule première (« faunes » → « faune ») ; participe → infinitif seulement après « afin de »,
  « pour », « sans », « falloir »… (« par troué » reste tel quel) ; second passage limité au mot qui suit un mot
  corrigé (« aucun enjeux sociaux » → « aucun enjeu social ») ; mots du métier jamais touchés (« torminal », « relevé »…).
  Les souhaits sont corrigés aussi, puisqu'ils servent à rédiger 5.1 et 5.5 ; toutes les corrections restent listées
  dans les notes.
- 5.3 : les souhaits de travaux ne sont plus imprimés (règle de François du 13/12) ; ceux qui ne sont pas au programme
  vont dans les notes du rédacteur ; le rappel des travaux des fiches n'est donné que pour les unités sans travaux datés.
- 5.2 : taux écrits pareil (« 50% » → « 50 % »).
- 2.3 : variantes d'une même texture comptées ensemble (« Grumeleuses », « Grumeleux » → « grumeleux »).
- Donnée : à la demande de François (« on prend la donnée du programme, la 50 % »), sa réponse 4.2 a été corrigée de
  60 % à 50 % dans l'appli ; la fiche enregistrée est la v45 (la v44 reste intacte, hors git).

Tests : `tests-unitaires.txt` = 288 tests, 1 échec (le titre de la note contenait le mot « souhaits », interdit dans le
document par le test G65) ; titre changé ; `tests-unitaires-2.txt` = 288 OK ; correctif « Erable » ;
`tests-unitaires-3.txt` = 288 OK. Une première exécution, interrompue avant la fin, avait commencé à écrire
`tests-unitaires.txt` : le fichier gardé est celle de l'exécution complète suivante.
