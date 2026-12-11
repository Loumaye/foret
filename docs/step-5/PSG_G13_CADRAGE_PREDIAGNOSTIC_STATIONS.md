# PSG-G13 — Pré-diagnostic des stations à distance : CADRAGE (2026-12-11)

**Statut : proposé le 2026-12-11 vers 14 h (Paris) ; accepté par la règle permanente de François (« prends toujours les
meilleures décisions et prends-les tout seul », 2026-12-10, 11 h 07 UTC), comme 5D-C3c. François peut l'arrêter ou le
modifier à tout moment. Réalisé le même jour, en local (PAS une validation Docker) : voir § 6.**

## 1. Point de départ

Le brouillon v18 des Combes compte 21 rubriques remplies, 5 partielles et une à compléter : la 5.5 (choix des essences par
unité de gestion), qui attend l'unité stationnelle de chacune des 27 unités. Elle ne peut venir que d'un relevé de terrain
et du choix de François avec la clé du guide du Morvan 2015, retenu par analogie hors de son aire de validité (DC3-01).
François ne peut pas aller sur le terrain pour l'instant ; il a fourni trois fiches de sol du 30/03/2024 (PSG-G12 § 7).

La clé du guide, pour les forêts de chênes, hêtre et charme sous 700 m (cas des Combes, 401 à 497 m), sépare les unités
surtout par la flore (espèces de milieux acides ou non, quelques espèces repères), par les taches d'hydromorphie à moins de
50 cm et par la profondeur du sol ; les unités de bord de ruisseau se reconnaissent d'abord à leur position. La flore n'a
été relevée nulle part. Un pré-diagnostic à distance ne peut donc pas attribuer une station : il peut seulement écarter
des unités du guide quand une donnée sourcée le permet sans ambiguïté, et dire, unité par unité, quelle observation
départagerait les unités restantes.

## 2. Proposition

Deux côtés, conformément à la vision de François (11/12) :

1. **Côté application, déterministe** — `tooling/psg/prediag.py` (bibliothèque standard) :
   - calcule les faits de chaque unité de gestion à partir de fichiers déjà là : surface et type (manifeste), altitude,
     pente et exposition (grille IGN de 25 m, mêmes calculs que `relief.py`), formations géologiques (BD Charm-50, mêmes
     calculs que `geologie.py`), hauteur dominante LiDAR (G10), observations des feuilles Flore et Sol de la fiche ;
   - vérifie un fichier de propositions écrit par l'assistant (ci-dessous) et le refuse s'il manque une unité, si une
     unité du guide n'est ni « possible » ni « écartée », si une exclusion ne cite pas un critère de la liste fermée
     (critères écrits dans la clé, avec la page) et une preuve, ou si une exclusion chiffrée ne tient pas compte de
     l'incertitude de lecture (valeur à moins de l'incertitude du seuil) ou d'une observation qui n'atteint pas la
     profondeur du seuil ;
   - écrit un document Word « Pré-diagnostic des stations à distance — lecture IA, à vérifier » (tableau de synthèse,
     puis une section par unité : faits et sources, unités possibles, unités écartées et pourquoi, observations à faire) ;
   - la fiche de terrain (`terrain.py --prediag`) reprend, sur la page de chaque unité, les unités possibles et les
     observations à faire en priorité.
2. **Côté agent** — l'assistant lit la clé et les fiches du guide (usage personnel, régime Q5), l'ancien PSG, les faits
   calculés et les relevés de 2024, puis écrit `data/combes/prediag-stations-2026-12-11/propositions.json` : pour chaque
   unité, les unités du guide possibles, celles qu'il écarte (critère, valeur, source), les indices qui orientent sans
   écarter, et les observations qui trancheraient. Marqué « lecture IA, non vérifiée ».

Rien ne change dans la fiche de saisie, les écrans ni le brouillon : la station reste choisie par François dans la
feuille Stations, et la 5.5 reste « à compléter » tant qu'il ne l'a pas fait.

## 3. Garde-fous

- Aucun seuil inventé : seuls servent à écarter les critères chiffrés écrits dans la clé (altitude, profondeur des
  taches, épaisseur du sol) et les critères de position qu'elle énonce. La hauteur LiDAR, la géologie et le climat ne
  servent jamais à écarter une unité (le guide ne donne pas de seuil pour eux) ; ils sont cités comme contexte.
- Une donnée incertaine n'écarte rien : relevé rattaché à « 1-T3 ou 2-T3 », profondeur lue à ± 5 cm près du seuil,
  observation arrêtée avant la profondeur du critère.
- Aucun texte ni tableau du guide recopié : les critères sont nommés en quelques mots avec la page ; propositions et
  document restent hors git (`data/`), les preuves versionnées ne contiennent que des comptes et des empreintes.
- Mention obligatoire « hors aire de validité du guide (analogie, DC3-01) ».
- Le module flore reste très loin d'être terminé ; aucune station n'est déterminée par l'application.

## 4. Critères d'acceptation

1. Faits recalculés à l'identique à chaque relance ; document Word identique à l'octet.
2. Contrôles du fichier de propositions couverts par des tests (unité manquante, numéro inconnu, critère hors liste,
   exclusion sans preuve, exclusion dans l'incertitude, observation trop courte, marque « lecture IA » absente).
3. Fiche de terrain : une ligne de pré-diagnostic par unité quand `--prediag` est donné, rien de changé sinon.
4. Brouillon v18 reconstruit à l'identique (générateur non modifié) ; tous les tests existants passent.
5. Preuves locales dans `docs/step-5/evidence/local-psg-g13-2026-12-11/` ; exécution locale, PAS une validation Docker.

## 5. Hors périmètre

Attribution d'une station, indice floristique ou pédologique, fertilité déduite du LiDAR, comparaison avec le guide
Autunois – Pays d'Uchon, carte des sols, indice d'humidité topographique, toute modification de la base ou des écrans.

## 6. Résultat (2026-12-11, après-midi) — réalisé, local, PAS Docker

- **`tooling/psg/prediag.py`** (nouveau, bibliothèque standard) : faits par unité de gestion (surface et type, altitude,
  pente et exposition sur la grille IGN de 25 m, roche-mère BD Charm-50 sur une grille de 10 m, hauteur dominante LiDAR
  G10, relevés des feuilles Sol et Flore), contrôle du fichier de propositions, document Word et sortie JSON. Liste
  fermée de quatre critères d'exclusion, chacun avec la page imprimée de la clé et l'incertitude de lecture (± 5 cm pour
  les profondeurs) : altitude sous 500 m (unités 5 et 6), sol de plus de 30 cm (12), pas de taches avant 50 cm (9 et 13),
  taches avant 50 cm (7, 8, 10, 11 et 12). Une exclusion est refusée si la valeur relue dans les faits ne dépasse pas le
  seuil de plus que l'incertitude, si le sondage est rattaché à une unité incertaine, s'il s'arrête avant la profondeur
  du critère ou s'il est introuvable.
- **`terrain.py --prediag`** : sur la page de chaque unité, la phrase d'en-tête rappelle les unités du guide les plus
  probables et celles qui sont écartées (« lecture IA, non vérifiée »), puis une ligne en italique donne l'observation à
  faire en priorité ; une ligne libre « Autre espèce » en moins (deux au lieu de trois) pour que chaque unité tienne
  toujours sur une page. Contrôle dans Word : 29 pages comme la fiche G12 (un premier essai débordait à 56 pages, corrigé).
  Sans l'option, la fiche est inchangée (même texte que la fiche G12).
- **Combes** (hors git, `data/combes/prediag-stations-2026-12-11/`) : propositions écrites par l'assistant pour les
  27 unités (`propositions_v1.py`), contrôle passé ; document « Pré-diagnostic des stations à distance » (30 pages) et fiche de
  terrain v2 (`data/combes/psg-2026-12-10/Fiche_terrain_PSG_Combes_v2.docx`), identiques à l'octet à la relance.
  - Écartées partout : unités 5 et 6 (propriété partout sous 500 m, 497 m au plus haut). Écartée en plus pour 1-T11 :
    unité 12 (placette 7, sol d'au moins 45 cm). Rien d'autre n'est écartable à distance : les relevés de 1-T3 et 2-T3
    portent une unité incertaine, et la placette 7 s'arrête à 45 cm, avant le seuil de 50 cm des taches.
  - Plus probables (lecture IA, n'écartent rien) : 10 et 11 pour 11 unités (versant sur leucogranite), 10 et 8 pour
    cinq unités sur paragneiss ou plus fraîches, 8 et 10 pour 1-T3 et 2-T3 (placette 17 : sol épais, taches vers
    55 cm), 1 et 2 pour les trois aulnaies, 8 et 4 pour la frênaie 6-T10, 12 et 11 pour le chêne chétif 7-T2 ; aucune
    pour quatre friches.
- **Tests** : `test_prediag.py` (PG51 à PG55 : faits, propositions conformes, dix-neuf cas de refus, exclusions
  chiffrées relues dans les faits, document identique à l'octet, fiche de terrain avec ou sans `--prediag`) ;
  78/78 tests en local.
- **Non-régression** : brouillon v18 reconstruit identique à l'octet (générateur non modifié) ; 5.5 reste « à
  compléter ».
- Preuves : [evidence/local-psg-g13-2026-12-11/](evidence/local-psg-g13-2026-12-11/README.md).

Limites : les propositions sont une lecture IA de la clé, des fiches du guide et de l'ancien PSG, **non vérifiée** par
François ; le guide est appliqué hors de son aire de validité (DC3-01) ; la flore n'a été relevée nulle part, donc
aucune station n'est attribuée ; le module flore reste très loin d'être terminé.
