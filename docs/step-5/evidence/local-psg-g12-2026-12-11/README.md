# Preuves locales PSG-G12 (2026-12-11) — exécution locale, PAS une validation Docker

Visite de terrain par unité pour les rubriques 2.4 et 5.5 (`docs/step-5/PSG_G12_VISITE_TERRAIN.md`). Outils locaux hors
base : aucune validation Docker n'est possible ni revendiquée pour ce périmètre, comme pour les lots G1 à G11.

- `tests-unitaires.txt` : 72/72 en local (générateur 49, dont PG44 à PG49 nouveaux ; écrans de saisie 11, dont
  `test_field_observations` nouveau ; hauteurs LiDAR 12). Avant le lot : 65 (43 + 10 + 12), tous toujours PASS.
- `combes-v15-avant-apres.txt` : la fiche v15 reconstruite avec le code G12 donne les mêmes rubriques et les mêmes
  compteurs (21 remplies, 4 partielles, 2 à compléter) ; seuls changent la ligne « À COMPLÉTER » de la rubrique 5.5 (qui
  désigne désormais la feuille « Vérification guide »), la version du générateur en pied de page et trois clés ajoutées
  au manifeste.
- `combes-v16-fiche.txt` : fiche de saisie v16 des Combes (hors git), reprise de la v15 avec les feuilles « Flore »,
  « Sol » et « Vérification guide » (13 unités stationnelles du relevé, empreinte du relevé dans l'en-tête) ; relancée
  dans un dossier temporaire : octets identiques.
- `combes-v16-build.txt`, `combes-v16-check.txt`, `combes-v16-manifest.json` : brouillon v16 (hors git), conforme au
  contrôle PSG-G1, 21 / 4 / 2 ; relancé dans un dossier temporaire : octets identiques.
- `combes-terrain-run.txt` : fiche de terrain des Combes (hors git), 27 unités, 35 noms à cocher (2 listes sourcées),
  27 hauteurs LiDAR, carte des peuplements ; relancée : octets identiques ; 29 pages à l'export PDF par Word.
- `ecrans-saisie.txt` : contrôle à l'écran des onglets « Flore » et « Sol » sur la fiche v16 (rien enregistré).
- `empreintes.sha256` : fichiers produits, relevés et sources (les fichiers `data/` restent hors git ; la liste d'espèces
  n'est pas recopiée ici, régime Q5 : usage personnel du guide).
