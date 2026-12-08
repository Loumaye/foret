# 5D-A2 bis — Inventaire documentaire du guide CNPF « Hêtre » (étape B de 5D-A1 bis)

Date : 2026-12-08. **Statut : cadrage ; implémentation en cours par sous-lots ; rien de validé sous Docker.**

## 1. Décision et point de départ

- Étape B acceptée par François le 2026-12-08 (Q2 du cadrage 5D-A1 bis : inventaire guide par guide, **en commençant par
  le hêtre**), puis « fais comme le mieux » pour la conduite du lot.
- Fichier : `hetre.pdf`, lot `fr-cnpf-hetre-2020`, verrouillé et validé sous Docker le 2026-12-08 (5D-A1 bis, étape A).
  34 pages, soit 17 fiches de 2 pages (Description, Recommandations de gestion) ; itinéraires relevés I1, I2, I3,
  I5 à I10, I12, I13, avec variantes de territoire à identifier fiche par fiche.
- Méthode : **celle de 5D-A2 (Douglas, chênes blancs), sans rien de nouveau** : relevés par itinéraire, page, ligne et
  colonne, extrait exact ≤ 300 caractères vérifié dans son cadre (`pdftotext -bbox` de l'image du runner), classe,
  valeurs écrites, dimensions dont l'énoncé dépend, pictogramme, formulation de force telle qu'écrite, répétitions,
  ambiguïtés. Contrôles D01–D12 inchangés, y compris la couverture mot à mot de chaque page (D11).

## 2. Choix de conduite (pris par l'assistant, réversibles, signalés ici)

1. **Un fichier d'inventaire par guide** : `sources/corpus/inventory/fr-cnpf-hetre-2020.inventory.json`, code document
   `HE`. L'inventaire 5D-A2 existant (`fr-cnpf-5da.inventory.json`, 632 relevés) n'est **pas modifié**.
2. **Vocabulaire commun hérité** : classes, dimensions (dont les 17 de l'utilisateur) et pictogrammes sont lus dans
   l'inventaire 5D-A2 (`vocabulary_from`), jamais redéfinis. Si un énoncé du hêtre ne rentre dans aucune classe ou
   dimension existante, ce n'est pas tranché par l'assistant : question à François.
3. **Ambiguïtés** : une ambiguïté déjà décrite (ex. DA-01 pictogrammes non légendés, DA-02 statut des « valeurs »,
   DA-08 diamètre d'exploitabilité, DA-09 territoires hors référentiel) garde son code et son libellé, hérités de
   5D-A2 ; seuls ses documents changent (`HE`). Les ambiguïtés propres au hêtre sont numérotées à partir de **DA-26**.
4. **Outillage** : `inventory_5da.py` gagne l'héritage du vocabulaire et un rendu générique (documents de revue
   `5D_A2BIS_HETRE_SYNTHESE.md` et `5D_A2BIS_HETRE_REGISTRE.md`, générés) ; le rendu de l'inventaire 5D-A2 reste
   identique octet pour octet. `run-5da.sh` contrôle l'inventaire du hêtre en plus du premier ; l'auto-contrôle par
   altérations reste celui de 5D-A2 (même code de contrôle).
5. **Sous-lots** pour tenir la taille (environ 500 relevés attendus) : B1 = outillage + fiche I1 (p. 1–2) ; puis
   les fiches suivantes par groupes, chaque sous-lot commité avec ses contrôles locaux. **Une campagne Docker de
   François à la fin du hêtre** (run-5da puis run-5b), puis fusion sur main.

## 3. Interdits rappelés

Aucune règle, aucun seuil, aucune recommandation transcrits en base ; rien d'ACTIVE ni de validé ; aucune conversion
(stères, t/ha…) ; aucun territoire rattaché au COG ; aucun itinéraire rattaché aux Combes ; aucune ambiguïté résolue ;
« valeurs » garde le statut ouvert de DA-02 ; aucune validation sylvicole simulée. Les extraits restent privés (dépôt
non public), comme les PDF (`data/`, hors Git).

## 4. Critères d'acceptation

- `inventory_5da.py check` sur le hêtre : D01–D12 PASS (couverture complète des pages inventoriées) ;
- inventaire 5D-A2 inchangé : 12/12 et auto-contrôle 23/23 ; rendu 5D-A2 identique ;
- non-régression : run-5c (empreintes figées 12/12), 5D-A1 10/10, run-5b 290/290, Combes 26/26 ;
- Docker de François PASS avant toute fusion.

## 5. Avancement

| Sous-lot | Pages | Relevés | Statut |
| --- | --- | ---: | --- |
| B1 — outillage + I1 (futaie régulière, France hors zone méditerranéenne) | 1–2 | 87 | inventorié ; contrôle complet run-5da local PASS (2026-12-08) |
| B2 — I1M, I2, I2M | 3–8 | 118 | inventorié ; contrôles D01–D12 locaux (conteneur) PASS |
| B3 — I3, I5, I5M, I6, I6M, I7, I8, I8M | 9–24 | 263 | inventorié ; contrôles D01–D12 locaux (mots extraits par le poppler du runner) PASS |
| B4 — I9, I10, I12, I13, I13M | 25–34 | 153 | inventorié ; contrôles D01–D12 locaux (mots extraits, script de saisie) PASS ; contrôle conteneur à faire |

Total : **621 relevés sur les 34 pages, 17 itinéraires** ; plus aucune page déclarée « non encore inventoriée ».
Points d'étape précédents : 205 (p. 1-8), 468 (p. 1-24, contrôle conteneur 12/12, inventaire 5D-A2 12/12,
auto-contrôle 24/24). Le contrôle conteneur de l'inventaire complet et la campagne locale complète restent à faire,
puis le Docker de François. Documents de revue générés : `5D_A2BIS_HETRE_SYNTHESE.md`, `5D_A2BIS_HETRE_REGISTRE.md`.
Aides de saisie (mots extraits, scripts) conservées hors Git dans `data/travail/inventaire-hetre/`.

## 6. Outillage modifié (sans changer le résultat de 5D-A2)

- `vocabulary_from` (héritage du vocabulaire), rendu générique piloté par `render`, pages déclarées
  `pages_not_yet_inventoried` (D03 exige qu'elles ne soient rattachées à aucun itinéraire ; le rendu affiche
  « Inventaire partiel »), intitulés de colonne propres à une page (`page_variants.phases`, D03/D05/D11).
- D06 : un mot n'est pris pour un intitulé de ligne vertical que s'il a au moins 4 lettres (« la », « le », « si » d'une
  petite police horizontale sont plus hauts que larges dans le hêtre). Inventaire 5D-A2 toujours 12/12.
- Auto-contrôle : altération M24 ajoutée (page inventoriée déclarée « non encore inventoriée » → D03) : 24/24.
- `run-5da.sh` contrôle l'inventaire du hêtre ; A09 porte sur les deux inventaires.
- Déclencheur D10 « t/ha » (DA-11) : ne se déclenche plus sur la fin de « arbres-habitat/ha » (hêtre I3) ; seul un
  « t/ha » isolé compte. L'altération M13 de l'auto-contrôle utilise toujours « t/ha » isolé.

## 7. Ambiguïtés propres au hêtre

DA-26 « diamètre optimal » non défini ; DA-27 I1M dépressage à réaliser / « non recommandé » ; DA-28 I1M hauteur en
Installation inférieure (p. 3) / supérieure (p. 4) à 3 m ; DA-29 I2M phase « Irrégularisation » (p. 7) / « Conversion »
(p. 8) ; DA-30 borne supérieure de surface terrière « selon les contextes » (I3, I7, I10) ; DA-31 I3 prélèvement
20 % / jusqu'à 25 % ; DA-32 I5M « tiges ou cépées » / « tiges de franc-pied ou cépées/ha » ; DA-33 I8 intitulés de
lignes « Enjeux » et « Objectifs » intervertis ; DA-34 I13M en-tête p. 33 aux taxons des chênes (« Quercus robur,
petraea et pubescens ») dans une fiche Hêtre. Autre anomalie notée sans ambiguïté créée : en-tête « FE » au lieu de
« H » p. 16. Aucune n'est résolue.
