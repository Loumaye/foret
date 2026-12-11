# PSG-G14 — Types de peuplement dans la nomenclature du formulaire (rubrique 4.4) : CADRAGE (2026-12-11)

**Statut : proposé le 2026-12-11 vers 15 h (Paris) ; accepté par la règle permanente de François (« prends toujours les
meilleures décisions et prends-les tout seul », 2026-12-10, 11 h 07 UTC), comme 5D-C3c et G13 ; enchaîné après G13 à la
demande du coordinateur. François peut l'arrêter ou le modifier à tout moment. Réalisé le même jour, en local (PAS une
validation Docker) : voir § 6.**

## 1. Point de départ

La rubrique 4.4 du brouillon v18 est « partielle ». Elle donne la répartition en surface des 13 types du propriétaire
(T1 à T13) par parcelle, le contrôle de la notice (totaux égaux à la surface de la forêt, écarts d'arrondi expliqués) et
les hauteurs LiDAR par unité (G10). Il manque ce que le formulaire de PSG du CNPF (version 2026, tableau des pages 10-1 à
10-3, `PSG-IFC-tableaux-2026.xlsx`, sha256 23103819…) demande vraiment : la même répartition **dans sa nomenclature
fermée** — taillis simple (exploitable ou non pendant la durée du PSG), mélange futaie taillis (taillis exploitable ou
non), peuplement en conversion vers la futaie régulière ou irrégulière, futaie feuillue irrégulière, futaie feuillue
régulière et futaie résineuse régulière par classe de hauteur totale (moins de 10 m, 10 à 15 m, plus de 15 m), futaie
résineuse irrégulière, peuplement mixte, peupleraie, noyeraie, accrus, étangs, cultures à gibier, chemins, landes ; les
lignes de la typologie des chênaies (types .1 à .9) ne se remplissent que si cette typologie a été utilisée.

Ce qui est déjà là : la **classe SRGS du peuplement actuel** de chaque unité, déclarée par François dans la feuille
« Itinéraires » (FRE, FIR, MFT, TAS/TAF, PEU, ACC, TNU ; matrice du SRGS validée), la hauteur dominante approchée par
LiDAR de chaque unité (G10) et le programme des coupes. Ce qui manque : pour la futaie, feuillue, résineuse ou mixte ;
pour le taillis et le mélange futaie taillis, taillis exploitable ou non pendant la durée du PSG.

## 2. Proposition

Deux côtés, comme G13 :

1. **Côté application, déterministe** — module `tooling/psg/nomenclature.py` et option `--nomenclature` du générateur :
   - liste fermée des lignes du tableau de la page 10-1 (libellés du formulaire, empreinte du classeur) ;
   - contrôle du fichier de classement : chaque unité de gestion classée une fois ; ligne prise dans la liste fermée ;
     ligne cohérente avec la classe SRGS déclarée par François (correspondance de libellés : FRE vers futaie régulière
     feuillue ou résineuse ou peuplement mixte, FIR vers futaie irrégulière ou peuplement mixte, MFT vers mélange futaie
     taillis ou peuplement en conversion, TAS/TAF vers taillis simple ou peuplement en conversion vers la futaie
     régulière, PEU vers peupleraie, ACC vers accrus, TNU vers landes) ; « exploitable » ou « non exploitable » donné pour
     le taillis simple et le mélange futaie taillis ; chaque choix sourcé ;
   - la classe de hauteur de la futaie régulière n'est pas choisie : elle est lue sur la hauteur dominante approchée LiDAR
     de l'unité (mêmes classes que G10) ; sans mesure, l'unité est signalée « classe de hauteur non évaluable » ;
   - dans la rubrique 4.4 : tableau « dans la nomenclature du formulaire » (lignes utilisées, une colonne par parcelle,
     totaux, contrôle de la notice), puis une ligne par unité (classe SRGS, ligne du formulaire, source) ;
   - tant que François n'a pas validé le classement, le tableau porte la mention « proposition de l'assistant, lecture
     IA, non vérifiée » et la rubrique reste « partielle » avec la question « valider le classement proposé » ; une fois
     validé (date et référence de son message enregistrées dans le fichier), la question disparaît.
2. **Côté agent** — l'assistant écrit `data/combes/nomenclature-2026-12-11/classement.json` : pour chaque unité, la
   ligne du formulaire proposée, feuillue ou résineuse d'après les types et l'ancien PSG, taillis exploitable ou non
   d'après les coupes programmées pendant la durée du PSG, avec les sources. Marqué « lecture IA, non vérifiée ».

## 3. Garde-fous

- Aucun seuil inventé : les classes de hauteur sont celles du formulaire ; la statistique est celle de G10.
- La correspondance SRGS vers formulaire ne produit aucune valeur : elle refuse seulement un classement incohérent avec
  la classe que François a déclarée ; elle est présentée avec le classement, pour sa validation.
- Les lignes de la typologie (types .1 à .9) ne sont pas remplies : la typologie n'a pas été utilisée.
- Brouillon sans `--nomenclature` : texte inchangé (seul le pied de page porte la nouvelle version du générateur).
- Aucune validation simulée : le classement reste une proposition tant que François ne l'a pas validé par écrit.

## 4. Critères d'acceptation

1. Contrôles du fichier de classement couverts par des tests : unité absente ou inconnue, ligne hors liste, ligne
   incohérente avec la classe SRGS, exploitabilité absente, source absente, marque « lecture IA » absente, validation
   sans date ni référence.
2. Classe de hauteur lue sur le LiDAR, jamais saisie ; unité sans mesure signalée.
3. Totaux du tableau égaux à ceux du tableau des types (même surface déclarée) ; contrôle de la notice repris.
4. Brouillon v18 reconstruit avec le nouveau code sans l'option : même texte ; brouillon v19 avec l'option ; tous les
   tests passent.
5. Preuves locales dans `docs/step-5/evidence/local-psg-g14-2026-12-11/` ; exécution locale, PAS une validation Docker.

## 5. Hors périmètre

Description des peuplements par classes de grosseur (rubrique 4.3, typologie), changement de la classe SRGS d'une unité,
choix des traitements (rubrique 5.1), toute modification de la base ou des écrans.

## 6. Résultat (2026-12-11, après-midi) — réalisé, local, PAS Docker

- **`tooling/psg/nomenclature.py`** (nouveau) : liste fermée des 16 lignes du tableau de la page 10-1 (hors typologie),
  correspondance de libellés avec les classes SRGS, contrôle du fichier de classement, sous-ligne de chaque unité
  (exploitabilité du taillis, ou classe de hauteur lue sur le LiDAR).
- **Générateur** (`psg-g14@1`) : option `--nomenclature` ; dans la rubrique 4.4, tableau « dans la nomenclature du
  formulaire » (lignes utilisées, une colonne par parcelle, totaux), lignes vides et typologie non utilisée signalées,
  puis une ligne par unité (classe SRGS de la fiche, ligne du formulaire, sources). Un classement non conforme arrête
  le générateur sans écrire de brouillon. Tant que le classement n'est pas validé, il porte la mention « proposition de
  l'assistant, lecture IA, non vérifiée » et la rubrique garde la question « valider le classement proposé » ; validé
  (personne, date, référence), la question disparaît.
- **Combes** (hors git) : classement des 27 unités (`data/combes/nomenclature-2026-12-11/classement_v1.py`), brouillon
  v19 (21 / 5 / 1, 39 pages dans Word, PSG-G1 conforme, identique à l'octet à la relance). Surfaces : taillis simple
  exploitable 3,99 ha ; mélange futaie taillis, taillis exploitable 6,33 ha ; futaie feuillue régulière 0,66 ha
  (10 à 15 m) et 4,69 ha (plus de 15 m) ; futaie résineuse régulière 1,96 ha (moins de 10 m), 0,95 ha (10 à 15 m) et
  3,89 ha (plus de 15 m) ; accrus 3,34 ha ; total 25,81 ha comme le tableau des types. Deux variantes laissées au choix
  de François : « peuplement en conversion vers la futaie irrégulière » pour les futaies adultes de chêne si la
  conversion programmée dès 2026 est jugée engagée, et « peuplement mixte » pour 3-T6 si la part des feuillus le
  justifie.
- **Tests** : `test_nomenclature.py` (PG56 à PG59 : treize cas de refus, classe de hauteur lue sur le LiDAR ou non
  évaluable, proposition non validée dans la rubrique, classement validé, brouillon sans l'option) ; 82/82 en local.
- **Non-régression** : brouillon v18 reconstruit sans l'option : même texte, seul le pied de page change (version du
  générateur) ; le manifeste gagne la clé `nomenclature` vide.
- Preuves : [evidence/local-psg-g14-2026-12-11/](evidence/local-psg-g14-2026-12-11/README.md).

Limites : classement non validé par François ; « exploitable » est déduit des coupes programmées (lecture IA) ; la
typologie des chênaies n'est pas utilisée.
