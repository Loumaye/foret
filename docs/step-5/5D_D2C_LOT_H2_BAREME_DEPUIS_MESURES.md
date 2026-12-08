# 5D-D2c — Lot H2 : construire un barème personnel à partir de ses propres mesures

Date : 2026-12-08. Branche : `feat/d2c-bareme-depuis-mesures` (au-dessus de `169e4a8`, lots C → G2 validés sous Docker).
Décision appliquée : **§ 4 quinquies du registre** (`5D_D2C_DECISIONS_METIER.md`, François, 2026-12-08) : moyenne
arithmétique des volumes mesurés par classe, effectif affiché, aucun effectif minimum, résultat importé en BROUILLON. Q-T4
(barème du gestionnaire, jamais une validation scientifique). R-08 reste **ouverte**. Statut : voir `STATUS.md`.

## 1. Objet et périmètre

Le lot H permet de saisir un barème déjà construit. Le lot H2 aide à le **construire** à partir des arbres que le
gestionnaire a lui-même mesurés (diamètre, éventuellement hauteur, volume mesuré, par exemple par cubage des billons) :

- **Module pur** `@foret/cubage` `tariff-builder.ts` (`buildTariffFromMeasurements`) :
  - classes **déclarées** par le gestionnaire (bornes et convention d'inclusion) ; aucune largeur de classe par défaut ;
    chevauchement, trou et bornes incohérentes refusés ;
  - pour chaque classe (ou case diamètre × hauteur) : effectif, **moyenne arithmétique**, minimum, maximum, liste des arbres ;
  - une classe sans arbre n'a **pas de valeur** : le barème n'est pas produit (aucune interpolation, aucun lissage, aucune
    extrapolation) ; le rapport est tout de même écrit, pour que le gestionnaire voie quelle classe manque ;
  - un arbre en double, sans diamètre, sans volume (ou volume nul ou négatif), sans hauteur pour un barème à deux entrées, ou
    hors des classes déclarées est **écarté avec son motif**, jamais corrigé ;
  - moyennes écrites à trois décimales (D2C-D9) dans le fichier du barème ; valeurs exactes dans le résultat du module.
- **Outil** `tooling/inventory/build-tariff-from-measurements.ts` (fichiers seulement, aucune base) : lit un fichier
  `arbre;d;h;volume` enregistré par Excel en français, écrit `rapport-classes.csv` et, si chaque classe a au moins un arbre,
  `bareme.csv` au format exact de l'import du lot H. Le gestionnaire l'importe ensuite par `import-manager-tariff.ts`
  (origine « mesures du gestionnaire », BROUILLON, droits « données propres »).

Aucun effectif minimum n'est imposé (décision de François) : l'effectif de chaque classe est **affiché** pour qu'il juge
lui-même. La définition du volume (nature, écorce, découpe) est celle de SES mesures, déclarée à l'import.

## 2. Fichiers

| Fichier | Rôle |
|---|---|
| `packages/cubage/src/tariff-builder.ts` (+ `index.ts`) | moyenne par classe, rapport, fichier d'import |
| `tooling/inventory/build-tariff-from-measurements.ts` | outil en ligne de commande (fichiers seulement) |
| `packages/cubage/test/loth2.test.ts` | LH2-01 → LH2-06 |
| `tooling/inventory/selftest-loth2-engine-mutations.sh` | 9 mutations du module |
| `tooling/inventory/tariff-builder-e2e.sh` | TB-01 → TB-07 : mesures → barème → import du lot H en contrôle seul |
| `docker/runner/run-db-tests.sh` | auto-contrôle et bout en bout ajoutés |
| `docs/step-5/5D_D2C_DECISIONS_METIER.md` | § 4 quinquies (décisions du 2026-12-08) |

## 3. Tests

- **Unitaires LH2** : moyennes d'une table à une entrée, borne basse incluse ; classe vide (refus, rapport conservé) ;
  arbres écartés avec leur motif, moyennes inchangées ; deux entrées (hauteur exigée) ; classes fautives ; fichier produit
  accepté tel quel par l'import du lot H.
- **Bout en bout TB** : fichier Excel (BOM, « ; », virgule) → barème (0,450 et 0,750) et rapport ; import du lot H en
  contrôle seul accepté ; classe sans arbre, en-tête inattendu, convention de bornes absente : refusés.

## 4. Limites

- La moyenne arithmétique par classe est la méthode retenue par François ; aucune autre (régression, lissage) n'est
  proposée sans nouvelle décision.
- Le barème obtenu reste un BROUILLON « fourni par le gestionnaire » : son activation suit les règles des lots C et E
  (valeurs de contrôle, qualification humaine).
- R-08 reste ouverte.

## 5. Résultats

Contrôles locaux : `evidence/local-5d-d2c-loth2-docker-2026-12-08/` (PAS la validation Docker de François).

Docker (utilisateur) : **campagne de François le 2026-12-08, 4/4 PASS** (`evidence/docker-5d-d2c-loth2-2026-12-08/`) ;
validation pour le périmètre technique testé seulement.
