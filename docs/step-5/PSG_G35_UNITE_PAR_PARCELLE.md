# PSG-G35 — Une unité par parcelle ; écran Unités plus visible (2026-12-12, midi)

Signalé par François le 12/12 à 12 h 11 (heure de Paris) : avec plusieurs parcelles, tout est mis dans la même unité
de gestion, sans choix. Exécution **locale**, PAS Docker.

## Changements

- Écran Unités : bouton « Une unité par parcelle » (une unité par parcelle du dossier, parcelle forestière 1, 2, 3…,
  type à choisir ; « Annuler la dernière action » rétablit le découpage précédent). Les parcelles découpées ou tracées à
  la main (lot G34) comptent chacune pour une parcelle.
- Accès : bouton « Découper en unités » sur l'accueil (mis en avant tant que la forêt n'a qu'une unité) et sur le
  panneau de la carte, pour les forêts créées dans l'appli.
- `nouveau.parcel_polys` : parcelles une à une (nom, contour Lambert-93) ; renvoyées par `/api/unites`.

## Hors de ce lot

- Inventaire statistique (nombre de placettes proposé par l'appli) : méthode soumise à François, en attente de son
  accord ; rien d'implémenté.

## Vérifications (locales)

- Tests `tooling/psg` : 150/150 ([preuves](evidence/local-psg-g35-2026-12-12/README.md)).
- Dans l'appli du PC, forêt « Bois d'entraînement V2 » (3 parcelles, dont une tracée) : trois unités proposées
  (0,39 ; 0,63 ; 1,32 ha), **non enregistrées** (essai sans écriture).
