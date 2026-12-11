# 5D-N38 — Cadre type du PSG, garantie de gestion durable, consultations du SRGS de BFC : verrou et relevés (nuit du 11/12/2026)

Recherches complémentaires demandées par l'utilisateur (nuit du 11/12, heure de Paris) : textes qui encadrent
directement le plan simple de gestion, objet de l'application.

## Lots (règles de 5D-N1b)

| Lot | Fichiers | Citations |
|---|---|---|
| `fr-web-other-maa-psg-cadre-type-garantie-gestion` | circulaire DGPAAT/SDFB/C2012-3076 du 17 septembre 2012 « Cadre type national de Plan Simple de Gestion » (NOR AGRT1234380C) ; instruction technique DGPE/SDFCB/2020-567 du 16/09/2020 sur la perte de la garantie de gestion durable en l'absence de mise en œuvre effective du PSG (NOR AGRT2022754J) | 5 |
| `fr-web-other-draaf-bfc-srgs-consultations-2022` | « Synthèse des consultations sur le projet de SRGS Bourgogne-Franche-Comté » (consultations de décembre 2020 à mai 2022) ; DRAAF BFC, « Synthèse de la participation du public au projet de SRGS » (ouverte le 04 avril 2022) | 4 |

L'en-tête de la circulaire nomme un agent avec ses coordonnées : non repris. Non verrouillé : un mémento régional
sur le PSG concerté (montant d'aide, pas de contenu technique).

## Relevés

| Relevé | Énoncés | Contenu |
|---|---|---|
| `fr-web-maa-circulaire-c2012-3076-psg-cadre-type` | 1 (PSGT-01) | durée d'application du PSG comprise entre 10 et 20 ans |
| `fr-web-maa-instruction-2020-567-garantie-psg` | 3 (GAR-01..03) | coupes prévues réalisées à plus ou moins 4 ans de la date fixée ; engagement de 15 ans (DEFI acquisition) ; au plus 3 ans de régime d'exploitation normale sans document agréé |
| `fr-web-srgs-bfc-synthese-consultations` | 3 (SRGSC-01..03) | seuil de coupe rase du projet abaissé de 4 ha à 2 ha en forte pente ; seuils de 10, 4 et 2 ha selon la topographie ; diversification de 30 % de la surface dès 4 ha |

Ambiguïtés : AMB-N (texte national de 2012, mise à jour non vérifiée), AMB-G (obligations citées, rédaction en
vigueur du code non vérifiée), AMB-J (étapes du projet de SRGS : le SRGS approuvé par l'arrêté du 14 décembre 2023
fait foi et n'est pas comparé ici). Le délai de reconstitution « dans les cinq ans » (en lettres) n'est pas relevé.
Lecture IA, `UNREVIEWED`, `activation NONE`.

## Contrôles

[`evidence/local-5d-n38-2026-12-11/`](evidence/local-5d-n38-2026-12-11/) : 9 citations retrouvées, lint local 0
erreur ; relevés passés au vrai `inventory_brochures.py` dans le conteneur `runner` (contrôle de l'assistant, **pas**
une validation Docker de l'utilisateur). Premier passage : PSGT-02 (ligne d'un tableau d'exemple) non retrouvé par
l'outil du conteneur ([`controles-1-avant-correctif-PSGT-02.txt`](evidence/local-5d-n38-2026-12-11/controles-1-avant-correctif-PSGT-02.txt)) ;
énoncé retiré, puis 7/7 PASS et 18/18 pour les trois relevés
([`controles-2-apres-correctif.txt`](evidence/local-5d-n38-2026-12-11/controles-2-apres-correctif.txt)).
