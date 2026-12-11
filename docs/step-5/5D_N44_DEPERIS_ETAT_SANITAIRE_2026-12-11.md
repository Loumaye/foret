# 5D-N44 — Méthode DEPERIS du Département de la santé des forêts : verrou et relevés (nuit du 11/12/2026)

But : disposer, pour l'inventaire des peuplements, de la méthode nationale de notation de l'état sanitaire des
houppiers (déjà citée par la méthode label bas-carbone « reconstitution », 5D-N35, et par les bilans DSF de BFC).

## Lot `fr-web-other-dsf-deperis-notation-houppiers` (règles de 5D-N1b)

| Fichier | Contenu | Citations |
|---|---|---|
| `dgal_note_service_2018-433_surveillance_deperissements.pdf` | note de service DGAL/SDQSPV/2018-433 du 04/07/2018 « Surveillance des dépérissements en forêts » (protocole de quantification à l'échelle du massif, guide de notation, road sampling) | 3 |
| `dsf_deperis_methode_simplifiee_2018-07.pdf` | DSF, « Quantifier l'état de santé de la forêt, méthode simplifiée d'évaluation », juillet 2018 (formule DEPERIS = [((5 - MB)/5) × MR ou MA] + MB) | 3 |
| `dsf_deperis_fiche_hetre_hiver.pdf` | fiche de notation DEPERIS du hêtre en hiver (non datée) | 2 |
| `dsf_deperis_memento_2025-01.pdf` | mémento DEPERIS de janvier 2025 (une page : classes 0 à 5, abaque A à F, peuplement « dégradé » si plus de 20 % d'arbres D, E, F et « très dégradé » si plus de 20 % d'arbres E, F) ; non relevable (une seule page) | 3 |

Rédacteurs nommés non repris.

## Relevés

| Relevé | Énoncés | Contenu |
|---|---|---|
| `fr-web-dgal-note-service-2018-433-deperissements` | 2 (DEPNS-01..02) | placette de 20 arbres (entre 10 et 30) ; environ 10 placettes par jour à 100 m d'écart pour une équipe de deux |
| `fr-web-dsf-deperis-methode-simplifiee-2018` | 3 (DEPMS-01..03) | peuplement dépérissant s'il a plus de 20 % d'arbres « très dépérissants » ; 20 à 50 arbres répartis en placettes ; placettes de 20 arbres |
| `fr-web-dsf-deperis-fiche-hetre-hiver` | 2 (DEPHE-01..02) | peuplement dépérissant = plus de 20 % d'arbres « dépérissants » ; déficit foliaire en classes de 5 % |

Divergence de formulation entre documents (AMB-P), **non tranchée** : arbres « dépérissants » (fiche hêtre),
« très dépérissants » (présentation 2018), « dégradés D, E, F » et « très dégradés E, F » (mémento 2025) ; effectif de
20 arbres par placette (10 à 30) dans la note de service, « entre 20 et 50 » arbres dans la présentation. Ajoutée à la
synthèse 5D-N24 (section 8). Lecture IA, `UNREVIEWED`, `activation NONE`.

## Contrôles

[`evidence/local-5d-n44-2026-12-11/controles.txt`](evidence/local-5d-n44-2026-12-11/controles.txt) : 11 citations
retrouvées par l'outil local ; au vrai `corpus_lot.py prepare` dans le conteneur, premier passage rc=1 (titre du
mémento lu dans un autre ordre par poppler), citation remplacée, puis rc=0 ; lint local 0 erreur ; relevés 7/7 PASS et
18/18 chacun au vrai outil dans le conteneur (contrôles de l'assistant, **pas** une validation Docker).
