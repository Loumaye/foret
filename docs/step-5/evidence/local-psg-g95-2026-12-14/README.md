# PSG-G95 — plusieurs unités sur une même ligne de travaux (local, PAS Docker)

Demande de François du 14/12/2026 20h14 : « dans travaux, pouvoir sur une même ligne ajouter plusieurs parcelles pour les mêmes travaux ».

Exécution locale : pas une validation Docker. 281 tests OK (`tests-unitaires.txt`, lancé avant une retouche CSS de saisie.html, sans effet sur les tests Python).

- Fiche : l unité d une ligne de travaux peut être « 2-T2, 3-T3 » (séparateurs virgule, point-virgule, + ou « et »).
- Contrôle (`split_units`, appelé par `validate_programme`) : une ligne par unité, chacune sur toute la surface de son unité ; surface écrite vide ou égale à la somme, sinon erreur claire (aucune répartition supposée) ; coupes : toujours une unité par ligne.
- Word 5.2 : la ligne reste une seule ligne « 2-T2, 3-T3 », surface = somme.
- Écrans Travaux et Programme : choix des unités par cases à cocher, surface mise seule ; la ligne apparaît sur chaque unité du calendrier ; filtres et doublons tiennent compte des lignes à plusieurs unités (une telle ligne n est jamais proposée au retrait).
- Vérifié dans l appli (sans enregistrer) : 2-T2 + 3-T3 → 1,9498 ha, aucune erreur, puce sur les deux unités du calendrier.
