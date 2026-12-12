# PSG-G39 — Plan d'inventaire : repères des bases fournies (2026-12-12)

Demande de François (12 h 52, heure de Paris) : « Utilise toutes les bases de données que je t'ai données, justement,
pour les inventaires. » Exécution **locale**, PAS Docker.

## Ce qui est utilisé

1. **Inventaires déjà calculés de ses forêts** (liste des PSG du PC) : pour une forêt sans inventaire, l'écran montre le
   CV mesuré des autres forêts (toutes placettes, et par strate d'inventaire). Aujourd'hui : Domaine des Combes, 53
   placettes de 2024, CV G 45,9 %, CV N 68,5 %. Un bouton le reprend dans la case CV : choix de l'utilisateur.
2. **Documents du corpus** (`sources/corpus/inventory/*.statements.json`, relevés de la nuit du 11/12, UNREVIEWED,
   activation NONE) : 16 énoncés sur l'échantillonnage cités tels quels avec leur page et leurs ambiguïtés ouvertes :
   eforOwn 2019 (t = 2 à 95 %, exemples d'erreur tolérée selon la surface, exemple CV 20 % / ± 15 %), Forêt.Nature
   n° 144 (formule n = 4 CV² / E², CV d'environ 40 à 50 % en futaie feuillue ardennaise, maille d'un point par hectare
   à un point tous les 16 ha), protocole EFG (30 placettes par parcelle de 3 ha et plus), PSDRF (60 m entre centres),
   brochure CNPF feuillus irréguliers 2017 (erreur relative de 5 à 10 %). **Aucun n'est appliqué d'office** ; aucun
   n'est présenté comme une norme (lecture IA, non vérifiée, non validée par un humain).
3. Densité du plan affichée (placettes par hectare, un point tous les … ha), à comparer aux repères cités.

## Ce qui n'est pas fait

- Aucune valeur par défaut de CV ou de précision tirée des documents (règle : l'utilisateur donne ces valeurs).
- Pas de transposition des repères wallons ou catalans à la Bourgogne.

## Vérifications (locales)

- Tests `tooling/psg` : 162/162 ([preuves](evidence/local-psg-g39-2026-12-12/README.md)), dont 2 nouveaux.
- Bois d'entraînement V2 (2,34 ha), sans rien enregistrer : repères des Combes et 5 documents affichés ; CV 45,9 %
  repris, ± 20 % → 13 placettes, 55 % de la surface : sur une très petite forêt, la précision statistique coûte cher.
