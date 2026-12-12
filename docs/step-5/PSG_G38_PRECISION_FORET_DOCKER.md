# PSG-G38 — Plan d'inventaire : précision sur toute la forêt, et tests de l'appli sous Docker (2026-12-12)

Remarque de François (12 h 48, heure de Paris) : « ça fait beaucoup, beaucoup de points par parcelle, c'est beaucoup
trop. Il y a un problème quelque part. De plus, pourquoi on fait plus du tout de test Docker ? » Exécution **locale**,
PAS Docker (la commande Docker est fournie, à lancer par l'utilisateur).

## Le problème

Le lot G36 visait la précision **dans chaque strate** : n = (t × CV / E)², au moins 2, pour chacune des 13 strates des
Combes. Le total s'additionne : 147 placettes de 10 ares sur 25,9 ha (57 % de la surface) avec CV 40 % et ± 15 %.
Le calcul était juste, l'objectif était trop exigeant pour une forêt découpée en beaucoup de strates.

## La correction

- Nouveau mode, **par défaut** : précision sur la moyenne de **toute la forêt**. Même formule, calculée une fois pour
  la forêt ; une seule grille régulière sur toutes les unités, donc des placettes réparties entre strates à proportion
  de leur surface (répartition proportionnelle, Cochran 1977, § 5.5). Une strate plus petite que la maille peut n'en
  recevoir aucune : c'est affiché, rien n'est ajouté d'office.
- Le mode « par strate » du G36 reste au choix, avec son explication (le total grimpe avec le nombre de strates).
- CV mesuré « toutes strates confondues » (toutes les placettes de la forêt) pour le mode forêt, repris au choix.
- Taux de sondage affiché (part de la surface couverte par les placettes).

Combes, même essai (lecture seule) : CV 40 % et ± 15 % → 31 placettes au lieu de 147 ; CV mesuré G 45,9 % (53
placettes de 2024) et ± 15 % → 35 placettes, écart 85 m, 13,5 % de la surface.

## Docker

Les campagnes Docker (`run-4d`, `run-5c`, `run-5da`) testent la base, le corpus et le moteur d'inventaire ; aucune ne
lançait les tests Python de l'appli PSG (`tooling/psg`). Depuis G1, ces lots n'ont donc été vérifiés qu'en local, ce que
STATUS dit à chaque ligne. Ajout de `docker/runner/run-psg.sh` (tests de `tooling/psg` dans le conteneur, sans réseau ni
base) et de la commande dans `DOCKER_PREUVES.md`.

## Vérifications (locales)

- Tests `tooling/psg` : 160/160 ([preuves](evidence/local-psg-g38-2026-12-12/README.md)).
