# Contrôles des relevés dans le conteneur `runner` (nuit du 11/12/2026)

Exécutions **de l'assistant** sur le poste de l'utilisateur, avec le vrai `tooling/corpus/inventory_brochures.py`
(check et selftest) dans le conteneur `runner` : ce ne sont **pas** des validations Docker de l'utilisateur.
Commande : `docker compose run --rm --no-deps -T --entrypoint bash runner /src/data/travail/docker_inv.sh`
(script copié ici : [`docker_inv.sh`](docker_inv.sh)). Journaux copiés tels quels, non modifiés.

| Journal | HEAD au lancement | Résultat |
|---|---|---|
| [`run4-inventaires-HEAD-7fa3563.txt`](run4-inventaires-HEAD-7fa3563.txt) | 7fa3563 | 84 inventaires, 0 avec FAIL |
| [`run5-inventaires-HEAD-11a9d6b.txt`](run5-inventaires-HEAD-11a9d6b.txt) | 11a9d6b | 93 inventaires, **1 avec FAIL** : `fr-web-afi-valorisation-base-2020`, B05 « AFI-03 : extrait absent de la page 31 » |
| [`run6-inventaires-HEAD-42a7afc.txt`](run6-inventaires-HEAD-42a7afc.txt) | 42a7afc | 104 inventaires, 0 avec FAIL (après correctif AFI-03) |

Cause : l'extrait AFI-03 contenait deux mots imprimés avec des ligatures typographiques (« diﬃculté », « diﬀuse ») ;
la couche texte lue dans le conteneur ne les restitue pas comme le contrôle local de l'assistant, qui l'avait
accepté. Correctif : AFI-03 raccourci avant le mot à ligature, seconde phrase relevée à part (AFI-09, « Au delà de
20 m2/ha »), mots omis cités en note. Après correctif ([`correctif-afi-03-apres.txt`](correctif-afi-03-apres.txt)) :
7/7 PASS, autotest 18/18. Leçon : un contrôle local ne remplace pas le vrai outil ; les relevés suivants passent
au conteneur avant le résumé.

Les relevés ajoutés après 42a7afc (5D-N30 et suivants) ont chacun été passés au même outil dans le conteneur au moment
de leur commit ; voir le fichier `controles.txt` du dossier de preuves de chaque lot.
