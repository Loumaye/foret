# Préparation 5D-D3 — Verrouillage des 25 brochures chênes et Douglas (10/12/2026)

Statut : **DRAFT / candidate** — verrouillage documentaire seulement. Aucun seuil, aucune règle, aucun itinéraire
transcrit ni activé. Décision de l'utilisateur : « ok » du 09/12 (19 h 11 UTC) à la proposition « verrouiller les 25
brochures puis inventorier d'abord les 4 brochures Développer le chêne en Bourgogne ; aucun seuil activé sans décision ».

## Source et choix

- Dossier de l'utilisateur « CNPF BFC MIX DOC », sous-dossiers « Chenes doc mix » (13 fichiers) et « douglas doc mix »
  (12 fichiers), créés sur son PC le 2026-12-08 (date de réception retenue). Aucun de ces fichiers n'était déjà au verrou.
- Un lot par brochure, préfixe `fr-cnpf-brochure-<slug>` : famille `cnpf_technical`, type `guide_sylvicole` (contrôle
  A01 existant, sans modification). Émetteurs écrits : CRPF de Bourgogne, CRPF Bourgogne-Franche-Comté, CNPF BFC, SFFC
  avec CRPF Franche-Comté (typologie 2003, guide 2017).
- Copies fournies : vérification `unknown`, ni URL ni date de téléchargement (règle des fichiers `user_supplied`).
- Droits : régime Q5 (usage personnel, non diffusable, export bloqué sans autorisation enregistrée).
- 38 citations de métadonnées (intitulé, date, réalisation, ISBN) sur les 19 brochures à couche texte ; les 6 scans
  (fiches chêne rouge et chêne sessile « Guide du sylviculteur en Morvan », futaie irrégulière, élagage, régénération et
  futaie irrégulière du douglas) n'ont aucune citation, métadonnées lues visuellement et signalées.

## Points relevés (non tranchés)

- Typologie des peuplements feuillus irréguliers de Franche-Comté : « ÉDITION 2003 » écrite, « 2012 » dans le nom du fichier.
- Guide 2017 de la sylviculture des feuillus irréguliers : mentions « ÉDITION 2017 » et « édition 1999 » toutes deux présentes.
- Domaine de validité : Franche-Comté pour les deux ouvrages SFFC ; Bourgogne pour la série « Développer le chêne » ;
  Morvan pour les fiches « Guide du sylviculteur en Morvan ». Aucun rattachement des Combes.

## Inventaire des brochures chêne

Inventaire contrôlé par la machine des 6 brochures « Développer le chêne en Bourgogne » du guide du traitement irrégulier et de la fiche travaux 2017 (107 énoncés, lecture IA non relue, aucune activation) :
[5D_D3_INVENTAIRE_BROCHURES_CHENE.md](5D_D3_INVENTAIRE_BROCHURES_CHENE.md) ; 7 ambiguïtés AMB-1 à AMB-8 à trancher.

## Contrôles

`corpus_lot.py lint` : 0 erreur sur 75 lots. Preuves locales (pas une validation Docker de l'utilisateur) :
[evidence/local-5dd3-brochures-2026-12-10/](evidence/local-5dd3-brochures-2026-12-10/).
