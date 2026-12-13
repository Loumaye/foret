# PSG-G56 — Sylvoécorégion officielle, guide et choix des essences par l'application (2026-12-13, nuit)

- `region_forestiere.locate()` et option `--localiser` : la SER de chaque parcelle est demandée au service WFS public
  de la couche des sylvoécorégions de l'IGN `ser_l93` (diffusée par INRAE GeoData) au centre de la parcelle ; lecture
  mécanique, qui remplace la lecture visuelle des tuiles. Étape « region » de la création : localisation automatique
  si le fichier n'existe pas. Aucune couche publique des régions forestières nationales (IFN) n'a été trouvée : le
  point reste « à compléter » et la rubrique 2.1 est comptée « partielle ».
- `auto_texte.guide_absent()` : 2.1-2 « aucun guide de stations n'est retenu », avec le document présent non exploité.
- `auto_texte.essences()` : 5.5 sans guide chargé, règle écrite : essence objectif = essence principale en surface
  terrière des placettes, accompagnement = autres essences d'au moins 5 % (seuil d'affichage déjà utilisé en 4.3),
  renouvellement selon la fiche SRGS choisie ; la station n'est pas déterminée. Imprimé « à valider ».

Essai V2 : SER C51 confirmée par le service public (3 parcelles) ; brouillon d'essai rempli 24, partiel 1, à
compléter 2 (restent : flore 2.4, programme 5.2 à enregistrer, engagements de l'annexe 1). Fichiers V2 sauvegardés
avant remplacement : `localisation_ser.1.json`, `region_forestiere.1.json`.

217 tests unitaires OK, en local (pas Docker) : [evidence/local-psg-g56-2026-12-13/](evidence/local-psg-g56-2026-12-13/README.md).
