# Preuves locales PSG-G8m (2026-12-10) — exécution locale, PAS une validation Docker

## Rotations du programme saisi (`check_coverage` dans `tooling/psg/propositions.py`)

Pour chaque unité dont la fiche a une rotation (règles validées), l'application vérifie qu'aucune période sans coupe ne dépasse
la rotation MAXIMALE de la fiche pendant le PSG ; toute coupe saisie sur l'unité ou sur sa parcelle forestière compte comme un
passage (la rotation minimale entre coupes de même nature reste contrôlée par `check_cuts`). Trois contrôles :
- début : dernière coupe + rotation maximale (avec une borne « au plus tard », l'échéance l'est aussi ; « jamais » : non
  contrôlé, la 1re intervention dépend du stade) ;
- écart entre deux coupes saisies ;
- fin : dernière coupe saisie + rotation maximale avant la fin du PSG.
Bilan par unité dans le brouillon (« Rotations du programme saisi ») : « à revoir (n écarts) », « aucun écart relevé » (qui
n'est pas une validation), suite d'opérations (fiches de transformation), moindre intervention. Manifeste :
`propositions.coverage`.

## Combes

- `combes-v10-*` (fiche v10) : 27 unités, 5 à revoir (`combes-v10-diff-rotations.txt`) : 1-T11 (coupe due en 2030 au plus
  tard, première saisie en 2037), 6-T10 (2027, saisie en 2029), 7-T2 (2027, saisie en 2028), 7-T3 (dernière coupe en 2000 :
  rotation maximale dépassée depuis 2015, première saisie en 2028), 8-T11 (2030, aucune coupe saisie).
- Fiche v11 (hors git, `data/combes/psg-2026-12-10/fiche_v11.py`, sha256 du fichier produit c0f5cc8920a8…) : seules les
  réponses 4.1-1 et 4.1-2 (PSG précédent) sont remplies, d'après la réponse du propriétaire (PSG achevé vers 2015, non transmis
  lors du changement de propriétaires ; dernière gestion en 2015) et l'historique du PSG 2026-2045 (p. 7), dont les coupes
  rases de 2017 et 2019 signalées « à vérifier ». `combes-v11-*` : rubriques remplies 18 → 19, à compléter 3 → 2.
- `unit-tests.txt` : 40/40 (PG40 nouveau).
