# PSG-G33b — Fond cadastre lent ou absent dans « Nouveau PSG » (2026-12-12, matin)

Signalé par François le 12/12 à 10 h 34 (heure de Paris) : en cliquant « Cadastre », le cadastre n'apparaît pas et
aucune parcelle ne peut être choisie. Exécution **locale**, PAS Docker.

## Cause

- Le service WMS de la Géoplateforme laisse parfois une demande de tuile sans réponse (mesuré : 8 tuiles en moins
  de 1,1 s, la 9e bloquée au-delà de 2 min).
- Le serveur de l'appli attendait jusqu'à 30 s pour chaque tuile, et ne traitait qu'une demande à la fois : toute la
  carte (photo et cadastre) restait vide, sans message.

## Changements

- Tuiles : délai de 8 s puis un second essai ; écriture en cache complète puis renommée.
- Serveur : les demandes de tuiles passent en parallèle ; toutes les autres demandes restent traitées une à la fois
  (verrou), comme avant.
- Page : tuiles demandées par paquets de 16 ; message « Chargement du fond (image, cadastre)… » sur la carte, et
  l'erreur du service si des tuiles manquent (écrans Nouveau PSG et Unités).

## Vérifications (locales)

- Tests `tooling/psg` : 148/148 ([preuves](evidence/local-psg-g33b-2026-12-12/README.md)), dont un essai de tuile
  sans réponse puis réussie.
- Dans l'appli du PC, zone jamais vue : cadastre affiché en 3,5 s, photo en 11 s (un second essai), parcelle ajoutée
  par un clic en 1,5 s.
