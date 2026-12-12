# PSG-G48 — Bouton « Mettre à jour » du pré-diagnostic des stations (2026-12-12, soir)

Suite de l'inventaire G47 : le pré-diagnostic (`prediag.py`, lot G13) n'avait pas d'interface. Décision prise seul
(règle permanente de François, rappelée par la coordination) : un bouton, propositions de l'IA clairement « à relire ».

- Écran Relevé de terrain, carte « Pré-diagnostic des stations » (pastille « lecture IA, à relire »), visible seulement
  si la forêt a un pré-diagnostic avec ses propositions (`propositions.json` à côté de `prediag.json`) : aujourd'hui les
  Combes. Bouton « Mettre à jour avec la fiche actuelle », grisé tant que la fiche n'est pas enregistrée.
- `POST /api/prediag` (`saisie.prediag_refresh`) relance `prediag.py` avec la fiche enregistrée la plus récente
  (feuilles Sol et Flore), les mêmes propositions de l'assistant et les fichiers de la configuration (manifeste, contours,
  relief et sa grille, guide des stations, hauteurs LiDAR ; couche géologique retrouvée dans `data/reference` d'après le
  nom noté dans les sources du pré-diagnostic). Faits recalculés, propositions recontrôlées : une exclusion contredite
  par une nouvelle observation fait refuser la mise à jour, motif affiché tel quel.
- Rien n'est écrasé : `prediag_vN.json` et `Prediagnostic_stations_vN.docx` nouveaux ; la configuration pointe vers la
  nouvelle version (ancienne gardée en `saisie.N.json`).
- Limite : les propositions elles-mêmes (unités du guide possibles, questions) restent écrites par l'assistant, hors de
  l'appli ; une forêt sans propositions n'a pas de pré-diagnostic. L'appli ne détermine pas la station ; rien n'est
  vérifié par un humain habilité.

Preuves (locales, PAS Docker) : tests `tooling/psg` 184/184 (3 nouveaux) ; essai sur une **copie** du pré-diagnostic des
Combes (dossier temporaire) avec la fiche v49 : `prediag_v2.json` et `Prediagnostic_stations_v2.docx` produits en 8 s,
27 unités, 55 exclusions par critère chiffré, aucune ligne rejetée ; carte affichée sur les Combes (bouton non cliqué
sur les vraies données).
