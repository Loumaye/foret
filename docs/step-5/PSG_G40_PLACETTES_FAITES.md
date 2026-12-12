# PSG-G40 — Placettes prévues faites ou à faire (2026-12-12)

Pendant l'absence de François (12 h 54 : « continue tout seul, prends toutes les décisions tout seul et améliore
l'appli un maximum »). Exécution **locale**, PAS Docker.

- PC, écran « Plan d'inventaire » (plan enregistré) : « Sur le terrain : k placette(s) faite(s) sur n », placettes
  faites en vert sur la carte (infobulle : numéro, date, façon dont elle a été reconnue).
- Reconnaissance d'après les relevés du téléphone importés (`releves-terrain/<id>/releve.json`) : la placette prévue
  désignée par le relevé (champ `plan`), sinon celle dont le cercle (rayon de la fiche, 17,84 m) contient la position
  GPS de la placette. Aucune autre tolérance.
- « Préparer le téléphone » envoie la liste des placettes déjà faites ; téléphone version 5 : elles comptent comme
  faites même après l'effacement des relevés envoyés ; écran Relevés : « Plan d'inventaire : k faite(s) sur n ; à faire : … ».

Vérifications locales : tests `tooling/psg` 163/163 ([preuves](evidence/local-psg-g40-2026-12-12/README.md)) ; essai
sur la forêt d'essai (relevé factice dans le dossier d'essai, hors dépôt) : P1 désignée, P4 par la position GPS,
2 faites sur 22, en vert sur la carte.
