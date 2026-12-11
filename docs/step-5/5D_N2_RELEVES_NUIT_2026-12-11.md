# 5D-N2 — Relevés contrôlés des énoncés chiffrés de cinq documents téléchargés (nuit du 11/12/2026)

## Décision

Dans le cadre de l'instruction de l'utilisateur du 11/12/2026 à 1 h 13 (« Renforce un maximum la base de données […]
Inventaire, peuplement, flore »), l'assistant a relevé, tels qu'écrits, les énoncés chiffrés de cinq documents verrouillés
en 5D-N1, choisis pour leur utilité directe à l'inventaire et à la description des peuplements d'un PSG. Mêmes format et
contrôles que les relevés des brochures de 5D-D3 (`inventory_brochures.py`, schéma `brochure-statements-inventory-v1`,
contrôles B01–B07 et auto-contrôle par altérations).

**Statut : relevés UNREVIEWED, aucune validation humaine, activation NONE.** Aucun seuil, aucun score, aucune règle,
aucune conversion n'est activé ; aucun type de peuplement, cas IBP ou plan d'échantillonnage n'est attribué aux Combes.

## Relevés

| Fichier (`sources/corpus/inventory/`) | Document (lot) | Énoncés | dont lecture visuelle | Ambiguïtés ouvertes |
|---|---|---|---|---|
| `fr-web-ibp-fr-v3-2.statements.json` | IBP FR v3.2, fiche de définition, p. 2 à 4 (`fr-web-cnpf-pub-ibp-v3-2`) | 51 | 0 | 3 |
| `fr-web-ifc-cle-types-peuplement.statements.json` | Fiche Gestion 5 du CNPF IFC, clés de détermination (`fr-web-cnpf-pub-ifc-fiches-gestion-2023`) | 24 | 10 | 4 |
| `fr-web-ifc-typologie-chenes.statements.json` | Fiche Gestion 4 du CNPF IFC, typologie des peuplements à chênes prépondérants (même lot) | 18 | 0 | 3 |
| `fr-web-eforown-inventaire-echantillonnage.statements.json` | eforOwn 16, inventaire par échantillonnage systématique (`fr-web-other-copy-eforown-2019`) | 18 | 0 | 4 |
| `fr-web-ign-methodologie-2024.statements.json` | IGN, méthodologie 2024 de l'inventaire forestier national (`fr-web-other-ign-inventaire-forestier-2024`) | 18 | 1 | 4 |

Contenu, en bref :

- **IBP** : les dix facteurs A à J (genres autochtones, strates, bois morts sur pied et au sol, très gros bois, arbres
  porteurs de dendromicrohabitats et dimensions des 15 groupes, milieux ouverts florifères, continuité temporelle,
  milieux aquatiques et rocheux), leurs barèmes 0/1/2/5 et leurs seuils par cas IBP. Le cas applicable n'est pas établi.
- **Clé des types de peuplement IFC** : clé de surface terrière (classes 00/00B à 6), jauge d'angle, placette de 12 à
  20 tiges, clé des neuf structures (pourcentages PB, BM, GB ; lecture visuelle car les signes ≤ et ≥ manquent dans la
  couche texte) et réglette des catégories de grosseur (7,5 / 17,5 / 27,5 / 47,5 / 57,5 cm).
- **Typologie des chênaies IFC** : arbres pris en compte (plus de 17,5 cm, essences à bois d'œuvre), coefficient 6 à 8
  entre surface terrière et volume bois d'œuvre (approximation écrite), noms des neuf structures, maillage de 50 m.
- **eforOwn 16** : erreurs maximales tolérées par type de peuplement et surface (exemples), 15 à 25 tiges par placette,
  seuil de 7,5 cm, t = 2 ; valeurs des deux exemples. Les formules (images) ne sont pas transcrites.
- **IGN** : définitions des couvertures boisées et de la forêt de production, arbres recensables (23,5 cm de
  circonférence), découpe 7 cm, placettes concentriques de 6, 9 et 15 m, transect de 12 m, non recensable, quatre
  catégories de dimension.

Les ambiguïtés le plus utiles pour la suite : les **limites des catégories de grosseur diffèrent selon les documents**
(très gros bois au-delà de 57,5 cm dans la fiche IFC, 67,5 cm à l'IGN et à l'IBP cas 1 ; « gros bois » au-delà de 37,5 cm
dans la figure du dispositif IGN) ; aucune n'est retenue par l'application, ce choix reste à l'utilisateur.

## Chaîne

`tooling/corpus/run-5da.sh` contrôle désormais aussi les fichiers `fr-web-*.statements.json` (même boucle que les
brochures, résultats `inventory-brochure-check-fr-web-<slug>.jsonl`).

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n2-2026-12-11/controles-locaux.txt`](evidence/local-5d-n2-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les cinq relevés (35/35) ; auto-contrôle 18/18 ou 19/19 altérations détectées sur chacun. Exécution
sous Windows avec le module du dépôt, le nombre de pages étant lu par PyMuPDF faute de `pdfinfo` sur le PC. Non exécuté
dans `run-5da`, bloqué en amont par la question N1-Q4 (garde-fou 5C et migration 0045).
