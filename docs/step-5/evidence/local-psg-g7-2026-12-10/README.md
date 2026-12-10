# Preuves locales PSG-G7 (2026-12-10) — exécution locale sur le PC, PAS une validation Docker

- `sources-enjeux.sha256` : 382 réponses brutes des services publics (IGN API Carto modules nature et GPU, une requête par
  parcelle et par couche ; Géorisques par commune), conservées hors git dans `data/combes/milieu-2026-12-10/enjeux-cache/`.
- `combes-enjeux.json` : résultat. Les Combes : ZNIEFF de type 1 « Boisements, bocage et ruisseaux entre Sainte-Hélène et
  Châtel-Moron » (260030180) et ZNIEFF de type 2 « Axe granitique de Charrecey à Saint-Micaud » (260030471) sur les 27 parcelles ;
  aucun site Natura 2000, parc ou réserve recensé ; aucune servitude d'utilité publique publiée au Géoportail de l'urbanisme ;
  PLUi (zones N et A) ; prescription « zone humide » sur H 51 ; aucun PPRN (Géorisques, filtre commune contrôlé sur une commune
  qui en a un, 01307) ; risque feu de forêt non signalé pour les deux communes.
- Forêt de protection, arrêté de biotope, réglementation des boisements : non interrogés, laissés à vérifier.
- `unit-tests.txt` : PG01–PG27 (PG27 lecture du cache synthétique et rendu 3.3 / 3.5) : 27/27.
- `combes-check.txt`, `combes-manifest.json` : brouillon conforme (2 remplies, 12 partielles, 13 à compléter) ; ouvert par Word,
  15 pages, rubrique 3.3 page 7. La fiche de saisie n'a pas été régénérée (ouverte par l'utilisateur ; clés de questions inchangées).
