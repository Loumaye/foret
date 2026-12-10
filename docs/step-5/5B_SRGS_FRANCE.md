# 5B — SRGS de toutes les régions de métropole (2026-12-10)

**Statut : MANIFESTES ÉCRITS, contrôle de cohérence (`lint`) 0 erreur en local. Chargement en base NON fait : il passe par
`run-5b` sous Docker, lancé par François. Aucune règle n'est transcrite ; empreintes au statut `observed`.**

**Mise à jour du 2026-12-10, 21 h 04 (heure de Paris) : chargement en base FAIT sous Docker par l'utilisateur — `run-5b` PASS, 626/626 ; BLOCKED 2 (B16, B34) ; INFO 49 ; 50 documents sources, 38 citations. Premier essai à 20 h 47 : FAIL 624/626 (B17 / B19 comptaient la décision DC3-01 de la chaîne Combes ; contrôles corrigés au commit e6dd8c1). Preuves : `evidence/docker-srgs-france-2026-12-10/` et `evidence/docker-srgs-france-2026-12-10-relance/`. Aucune règle n'est transcrite ni validée par ce chargement.**

Demande de François (2026-12-10, 20:11, heure de Paris) : réunir les SRGS de toutes les régions pour les entrer dans la base en même temps.

## Lots ajoutés (fichiers dans `data/corpus/<lot>/`, hors Git)

| Lot | Région | Fichier(s) | Approbation telle qu'écrite | Statut |
|---|---|---|---|---|
| fr-ara-srgs-2023 | Auvergne-Rhône-Alpes | SRGS (125 p.) | arrêté paru au JORF du 14/12/2023 | en vigueur |
| fr-bre-srgs-2023 | Bretagne | SRGS (200 p.) | arrêté du 04/11/2023 | en vigueur |
| fr-pdl-srgs-2023 | Pays de la Loire | SRGS (186 p.) | arrêté du 04/11/2023 | en vigueur |
| fr-cvl-srgs-2023 | Centre-Val de Loire | SRGS (151 p.) | arrêté du 04/11/2023, JORF n° 0289 du 14/12/2023 | en vigueur |
| fr-idf-srgs-2023 | Île-de-France | SRGS (139 p.) | idem | en vigueur |
| fr-ges-srgs-2024 | Grand Est | SRGS (211 p.) | arrêté du 14/06/2024, JORF n° 0146 du 22/06/2024 | en vigueur |
| fr-hdf-srgs-2023 | Hauts-de-France | SRGS (138 p.) | arrêté du 04/11/2023 ; entrée en vigueur le 15/04/2024 | en vigueur |
| fr-pac-srgs-2023 | Provence-Alpes-Côte d'Azur | SRGS hors annexes (182 p.) | publié au JORF n° 0289 du 14/12/2023 | en vigueur |
| fr-nor-srgs-2023 | Normandie | SRGS (144 p.) + arrêté (copie Légifrance) | arrêté du 04/11/2023, NOR AGRT2326591A | en vigueur |
| fr-occ-srgs-2024 | Occitanie | arrêté (JORF) + 6 parties | arrêté du 14/06/2024, NOR AGRT2326594A | en vigueur |
| fr-naq-srgs-anciens | Nouvelle-Aquitaine | anciens SRGS Aquitaine 2005, Limousin, Poitou-Charentes | — | **inconnu** |
| fr-cor-srgs-2006 | Corse | SRGS 2006 (tête + 7 chapitres) | approbation ministérielle du 06/07/2006 | **inconnu** (en révision selon le CNPF) |

Bourgogne-Franche-Comté : lot existant `fr-bfc-srgs-2023`, inchangé.

## Points ouverts (non tranchés)

- **Nouvelle-Aquitaine** : le nouveau SRGS régional (projet de mai 2022, consultation publique fin 2022) n'a pas d'arrêté
  d'approbation trouvé (DRAAF, CNPF, recherche Légifrance indirecte). Les trois anciens SRGS sont chargés avec
  `legal_status = unknown`. Le projet de 2022 n'a pas pu être téléchargé en entier (fichier tronqué deux fois) : non retenu.
- **Corse** : SRGS de 2006, « en cours de révision » d'après le CNPF Corse : `legal_status = unknown`.
- **Annexes** (annexes vertes, listes de communes, etc.) des autres régions : non téléchargées ; PACA est « hors annexes ».
- Les dates d'entrée en vigueur ne sont inscrites que là où le fichier les écrit (Hauts-de-France) ; aucune n'est calculée.
- Outre-mer : non couvert.

## Contrôles

- Chaque mention d'approbation est une citation vérifiée sur sa page (lecture du texte PDF par PyMuPDF, en local) ;
  `prepare` (pdftotext) n'a pas pu tourner en local (pdfinfo absent) : il tourne dans `run-5b` sous Docker.
- Verrou `sources/corpus/sources.lock.json` : 28 entrées AJOUTÉES (statut `observed`, observation « curl (assistant) »),
  aucune entrée existante modifiée (vérifié par comparaison avec la version de Git).
- Outil : `tooling/corpus/make_lots_srgs_france.py` (régénère les manifestes ; n'écrit plus le verrou).
