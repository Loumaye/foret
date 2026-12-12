# PSG-G51 — L'application rédige les rubriques à partir des données (2026-12-12, soir)

Demande de François (12/12/2026) : « J'aimerais que l'application elle-même rédige la totalité du PSG à partir de
données que je lui fournis […] Je veux que tout se fasse automatiquement. »

Premier lot de ce recadrage : les rubriques qui ne demandent aucune décision du propriétaire.

## Ce qui change

- `auto_texte.py` (nouveau) : propositions de texte, chiffres repris des données, sources nommées.
  - 2.2-1 : station de référence = la plus proche du centre de la forêt parmi les fiches Météo-France (règle écrite
    dans la source imprimée), écart d'altitude avec la forêt (RGE ALTI), température et pluie sans correction.
  - 2.2-2 : jours de gelée, jours chauds, mois le moins arrosé, mois le plus chaud (fiche Météo-France) ; vents
    violents et gelées tardives non décrits (absents de la fiche).
  - 2.3-1 : formation géologique (BRGM), pente et altitudes (IGN), résumé des sondages tels que notés ; aucune classe
    de sol.
  - 2.4-1 : espèces notées et fréquence par unité, sans interprétation (module flore loin d'être terminé).
  - 2.1-2 : guide de stations chargé, s'il est configuré ; A1-1 : date du brouillon.
- `placettes_synthese.py` (nouveau) : placettes relevées au téléphone par unité de gestion : tiges/ha, surface
  terrière/ha (moyenne, erreur type dès deux placettes), composition en G, répartition en G par catégorie de grosseur
  du SRGS BFC 2023, figure 14 p. 43, cas général (P 10-15, PB 20-25, BM 30-45, GB 50 et plus, TGB 70 et plus).
  Aucun volume, aucune hauteur dominante. Propositions 4.3-1 (strates ↔ unités du plan d'inventaire) et 4.3-2.
- `build_psg_docx.py` : `ask(..., props=)` imprime la proposition quand la question est sans réponse, source
  « proposition rédigée par l'application, à valider (…) » ; manifeste `proposed`. Sans inventaire au compas, tableau
  des placettes du téléphone en 4.3 (`--placettes`).
- `saisie.py` : `Session.proposals()` (mêmes calculs que le brouillon), synthèse des placettes recalculée et passée au
  générateur à chaque brouillon (`inventaire/synthese_placettes.json`, hors Git).
- `saisie.html` : sur une question vide avec proposition, texte proposé, étiquette « proposition de l'application, à
  valider », bouton « Valider cette proposition » (elle devient la réponse) et source ; « Corrigé à la main » part du
  texte proposé.

Une réponse écrite par le rédacteur passe toujours avant la proposition.

## Garde-fous

Aucun seuil, aucune classe ni conclusion qui ne vienne d'une source nommée ; donnée absente → pas de proposition. Les
catégories de grosseur sont celles du SRGS, citées avec la page. Âge, qualité, vigueur et état sanitaire non relevés :
le texte le dit.

## Essai sur Bois d'entraînement V2

Brouillon d'essai (non enregistré comme fiche) : rempli 16, partiel 6, à compléter 5 (avant : 14 / 8 / 5).
Propositions : 2.2-1, 2.2-2, 2.3-1, A1-1 ; à l'écran aussi 4.3-1 et 4.3-2 (4 placettes, 3 unités).

## Tests

209 tests unitaires OK, en local (pas Docker). Preuves : [evidence/local-psg-g51-2026-12-12/](evidence/local-psg-g51-2026-12-12/README.md).

## Reste (lots suivants)

Propositions de traitements, coupes et travaux (5.1 à 5.3), 4.4, 5.5, 1.3, annexe 3 ; écran court des seuls éléments
du propriétaire.
