# 5D-N41 — PSG concerté ; bois mort et libre évolution dans les documents de gestion : verrou et relevé (nuit du 11/12/2026)

## Lots (règles de 5D-N1b)

| Lot | Fichier | Citations |
|---|---|---|
| `fr-web-other-maa-instruction-psg-concerte-2016` | instruction technique DGPE/SDFCB/2016-492 du 15/06/2016 « Plan simple de gestion concerté » (NOR AGRT1615933J), avec en annexe le décret du JORF du 4 juin 2016 qui crée l'article R. 312-4-1 (contenu du PSG concerté : éléments de l'article R. 312-4 pour le périmètre et pour chaque propriété, programmes de coupes et travaux cohérents entre propriétaires, liste des parcelles cadastrales) | 3 |
| `fr-web-cnpf-copy-bfc-bois-mort-libre-evolution-dgd` | diaporama du CNPF Bourgogne-Franche-Comté « Inscrire le bois mort et la libre évolution dans les documents de gestion », diffusé par le PNR du Morvan (novembre 2023) : SRGS BFC, itinéraires de moindre intervention, documents de gestion durable, IBP | 3 |

Le diaporama n'a pas de code : un `document_code` descriptif a été ajouté après une première erreur de lint (consignée
dans les contrôles). Les auteurs et photographes nommés en dernière page ne sont pas repris. Non verrouillés : la
synthèse des consultations du SRGS (déjà au verrou en 5D-N38, octet pour octet) et un compte rendu de commission
régionale (noms de personnes, pas de contenu technique chiffré).

## Relevé `fr-web-cnpf-bfc-bois-mort-libre-evolution-dgd`

| Énoncé | Contenu |
|---|---|
| BMLE-01 | « Le PSG est le document principalement utilisé (40% de la forêt privée régionale) » (page 2 ; année et source non écrites) |
| BMLE-02 | IBP : 10 facteurs décrits après une visite de 15-20 minutes par point de 1 ha (page 14) |
| BMLE-03 | IBP : cote de 0, 1, 2 ou 5 par facteur (page 14) |

BMLE-02 et BMLE-03 concordent avec les relevés IBP déjà au corpus. L'instruction 2016-492 n'a pas d'énoncé chiffré
forestier : pas de relevé. Ambiguïté AMB-D (diaporama). Lecture IA, `UNREVIEWED`, `activation NONE`.

## Contrôles

[`evidence/local-5d-n41-2026-12-11/controles.txt`](evidence/local-5d-n41-2026-12-11/controles.txt) : citations
retrouvées par l'outil local et par le vrai `corpus_lot.py prepare` dans le conteneur (rc=0) ; lint local 0 erreur
après ajout du code ; relevé 7/7 PASS et 18/18 au vrai outil dans le conteneur (contrôles de l'assistant, **pas** une
validation Docker).
