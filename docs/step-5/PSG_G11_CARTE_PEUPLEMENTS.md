# PSG-G11 — Carte des peuplements en annexe 3 (2026-12-11)

## 1. Décision

L'annexe 3 du brouillon (plan particulier) ne montrait que le parcellaire cadastral : la notice CNPF y demande aussi les
parcelles forestières ou unités de gestion avec leurs surfaces et la carte des peuplements. Les contours des unités des
Combes existent depuis le lot G10 (carte des peuplements du propriétaire recalée sur le cadastre, IoU 0,995). Après la
confirmation de la hauteur dominante par le propriétaire (11/12, 1 h 09), la carte des peuplements est ajoutée, dans la
ligne de sa consigne du 10/12 (« on continue dans la même direction ») et de celle du même jour (« tous les changements
possibles qu'il faut pour que ça aille au mieux pour le CNPF »).

## 2. Périmètre

- `geologie.Lambert.inverse` : inverse de la projection conique conforme de Lambert déjà utilisée (`forward`), latitude par
  itération sur la latitude isométrique ; aller-retour à 1e-9 degré ; le sommet IGN de la parcelle H 13 retrouvé à 1e-6
  degré près (PG43).
- `cartes.py`, options `--unites`, `--parcelles-forestieres` (GeoJSON en Lambert-93, EPSG:2154 exigé, clés uniques),
  `--reconstruction` (libellés des types et surfaces du PSG) et `--contours-source` : troisième carte
  `carte_peuplements.png` sur orthophotographie (même niveau de zoom que le parcellaire), unités colorées par type
  (palette de contraste maximal de Kelly, 1965, dans l'ordre naturel des codes ; le jaune orangé est reporté après le
  vert-jaune parce qu'il se confond avec l'orange sur l'orthophotographie), parcelles forestières en contour blanc avec
  numéro et surface du PSG (chaque partie de plus de 1 500 pixels porte le numéro), légende sous la carte, échelle et
  nord. Contrôles : type de la carte égal au type de la reconstruction (sinon refus) ; unités sans contour, contours sans
  unité et parcelles sans contour listés dans `cartes.json` et affichés en orange dans le brouillon. Les deux cartes
  existantes sont produites à l'octet près comme avant (empreintes identiques, voir preuves).
- `build_psg_docx.py` : en annexe 3, la carte des peuplements suit le parcellaire, avec sa source (contours et empreinte
  sha256) ; la question devient « accès, cours et plans d'eau, équipements (à reporter sur le plan ou à décrire) ». Sans
  carte des peuplements, le brouillon est identique octet pour octet (vérifié sur les Combes v14).

## 3. Hors périmètre

Tracé des pistes, du cours d'eau et des équipements (visibles sur l'orthophotographie, non vectorisés) ; étiquettes des
unités sur la carte (la légende et la rubrique 4.4 donnent les surfaces par unité).

## 4. Résultat (exécution locale, PAS une validation Docker)

- Tests : PG42 (carte en annexe 3, contrôle des contours, source, question, sans carte inchangé) et PG43 (projection
  inverse, tri naturel, point d'étiquette dans un polygone en C, refus des GeoJSON hors Lambert-93, en double ou sans clé,
  composition de la carte et de la légende) ; 65/65 en local.
- Combes, fiche v15 (hors git ; seule la réponse A3-1 change : accès, pistes à rouvrir aussi pour les pompiers, cours
  d'eau, aucun équipement mentionné dans le PSG) : brouillon conforme (PSG-G1), 21 rubriques remplies, 4 partielles,
  2 à compléter ; 27 unités et 12 parcelles sur la carte, aucun écart de contours ; environ 1/8 700 sur 17 cm.
- Preuves : `evidence/local-psg-g11-2026-12-11/`.
