# 5D-N35 — Reconstitution de peuplements forestiers dégradés (méthode du label Bas-Carbone) : verrou et relevé (nuit du 11/12/2026)

Recherches complémentaires demandées par l'utilisateur (nuit du 11/12, heure de Paris), volet peuplement :
reconstitution après dépérissement, scolytes ou tempête (voir 5D-N30 pour le Morvan).

## Lots (règles de 5D-N1b)

| Lot | Fichier | Citations |
|---|---|---|
| `fr-web-cnpf-copy-label-bas-carbone-reconstitution-2025` | « Méthode reconstitution de peuplements forestiers dégradés », version 3 du 14/02/2025, rédigée par le CNPF (copie AIDA/INERIS) ; le fichier écrit une entrée en vigueur le 1er avril 2025 | 3 |
| `fr-web-other-decision-lbc-reconstitution-2025` | Décision du 4 septembre 2025 approuvant une **nouvelle version** de la méthode (NOR TECR2520976S), sans la méthode jointe | 3 |

**Question ouverte, non tranchée** : la version approuvée le 4 septembre 2025 n'est pas disponible ici ; la version 3
relevée peut donc avoir été remplacée.

## Relevé `fr-web-cnpf-lbc-methode-reconstitution-2025`

8 énoncés (REC-01..08) : surface minimale 0,5 ha ; classes de diamètre écrites (gaulis 2,5 à 7,5 cm, perchis 7,5 à
17,5 cm, petits bois 17,5 à 27,5 cm, bois moyens à partir de 27,5 cm pour le protocole DEPERIS) ; placeaux de
16 plants (au moins 75 placeaux/ha) ou de 9 plants (au moins 128 placeaux/ha) ; mélange d'essences selon la taille
du tènement (moins de 4 ha : essence majoritaire au plus 90 % ; 4 à 25 ha : au plus 70 % ; au-delà de 25 ha, au
moins trois essences) ; catastrophe de moins de 5 ans. Ambiguïtés AMB-L (conditions du label, pas des règles de
PSG), AMB-V (version peut-être remplacée), AMB-C (classes de diamètre propres au document, non comparées à celles de
l'application). Aucun coût ni volume de carbone relevé. Lecture IA, `UNREVIEWED`, `activation NONE`.

## Contrôles

[`evidence/local-5d-n35-2026-12-11/controles.txt`](evidence/local-5d-n35-2026-12-11/controles.txt) : 6 citations
retrouvées, lint local 0 erreur ; relevé passé au vrai `inventory_brochures.py` dans le conteneur `runner`
(contrôle de l'assistant, **pas** une validation Docker de l'utilisateur) : 7/7 PASS, autotest 18/18.
