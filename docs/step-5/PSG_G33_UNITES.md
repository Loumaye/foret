# PSG-G33 — Écran « Unités » : découper une forêt créée dans l'appli (2026-12-12, matin)

Suite du lot G32. François le 12/12 à 9 h 18 : « améliore l'appli, continue, je te fais confiance » ; priorité n° 1
proposée à 8 h 32 : découper la forêt en unités et types de peuplement. Exécution **locale**, PAS Docker.

## Changements

- **Écran « Unités »** (forêts créées par « Nouveau PSG » seulement ; bouton dans l'écran Peuplements) : photo
  aérienne, cadastre ou plan IGN ; « Tracer une limite » (points cliqués d'un bord à l'autre, une limite peut traverser
  plusieurs parcelles), « Fusionner avec… », annulation des dernières actions ; types de peuplement **nommés par
  l'utilisateur** (T1, T2… ; aucun type proposé par l'appli) ; parcelle forestière modifiable ; code d'unité
  « parcelle-type » (lettre ajoutée pour deux unités du même type dans une parcelle).
- **Enregistrement** (`nouveau.save_units`, route `/api/unites`) : contrôle que les unités couvrent exactement la
  surface cartographique des parcelles (à 0,1 % près, sinon rien n'est écrit) ; reconstruction, contours des unités,
  hauteurs LiDAR par unité (si les dalles sont déjà sur le PC) ; versions précédentes gardées (`.1.json`…) ; nouveau
  brouillon ; **nouvelle version de la fiche** avec les réponses déjà écrites reprises ; la forêt est rouverte.
- Surfaces des unités : surfaces des contours dessinés (constat `UNITS_DRAWN_IN_APP` dans la reconstruction).

## Limites connues

- Une coupe à travers un morceau qui a une enclave n'est pas prise en charge (message clair).
- Si une surface boisée inférieure à la contenance a été déclarée, les unités couvrent quand même toute la parcelle :
  la différence apparaît dans les écarts de surface ; le tracé des zones non boisées n'existe pas encore.
- Les forêts reconstruites hors de l'appli (Combes) gardent leur découpage : l'écran ne s'y ouvre pas.

## Vérifications (locales)

- Tests `tooling/psg` : 148/148 ([preuves](evidence/local-psg-g33-2026-12-12/README.md)), dont 3 nouveaux.
- Essai à l'écran sur la forêt d'essai du lot G32 (3 parcelles) : une limite à travers deux parcelles, deux types,
  enregistrement en 5 s avec hauteurs LiDAR recalculées, fiche v2, écran Peuplements avec les deux types.
