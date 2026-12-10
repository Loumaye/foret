# PSG-G8 — Cadrage : propositions de coupes et travaux d'après le SRGS — 2026-12-10

**Statut : CADRAGE. Règles CANDIDATES, aucune validée. Rien n'est proposé par l'application tant que François n'a pas validé.**

Demande de François (2026-12-10, 18:01) : que l'application propose elle-même les coupes et travaux à partir de ce qui est
saisi pour les peuplements. Accord sur la direction le 2026-12-10 à 20:10 (« vasy go »).

## 1. Source

SRGS de Bourgogne-Franche-Comté (approuvé le 04/11/2023), lot `fr-bfc-srgs-2023` : matrice des possibilités (fig. 22,
p. 72-73), fiches itinéraires (p. 76-96), diamètres d'exploitabilité (p. 105), limites des coupes rases (partie II § 7.3,
p. 65), définitions (p. 74), annexe 8. Les fourchettes sont des limites régionales au-delà desquelles l'instructeur émet un
avis défavorable (p. 74) ; il peut demander mieux selon la station.

## 2. Règles candidates

`tooling/psg/regles_srgs_bfc_2023.json` : 21 règles et la matrice, chacune avec fiche et page, `status: candidate`.
Relevé par l'assistant (texte du PDF ; matrice lue sur l'image, couleurs). Chaque règle passe à `validated` (date, auteur)
seulement sur décision de François ; une règle non validée n'est jamais appliquée.

## 3. Décisions demandées à François

- **D1 — Classe SRGS de chaque type de peuplement** (FRE, FIR, MFT, TAS/TAF, ACC, TNU). Proposition à confirmer :
  T1, T2, T3, T10 (futaies de chêne, de frêne) → FRE ; T4-T7 (douglas) → FRE ; T8-T9 (robinier) → FRE ou TAS selon
  l'origine (rejets ?) ; T11, T12 (taillis, taillis d'aulne) → TAS/TAF ; T13 (friche) → ACC ou TNU. Un type ne peut pas être
  déduit de son seul nom : présence d'un taillis sous la futaie de chêne (MFT ?) à confirmer.
- **D2 — Itinéraire choisi par unité** parmi ceux que la matrice autorise (conseillé, possible, à argumenter) : décision du
  propriétaire, l'application montre seulement la couleur de la matrice.
- **D3 — Données par unité à saisir** : année de la dernière coupe ; tiges d'avenir/ha (estimation) ; pour un MFT, part de
  la futaie et du taillis. L'inventaire donne G, N, dg par strate, mais ni volume, ni tiges d'avenir, ni séparation
  futaie/taillis : sans ces données, les contrôles correspondants restent NON_EVALUABLE.
- **D4 — Validation des règles**, une à une ou en bloc (« règles ok »), avec corrections éventuelles.

## 4. Ce que fera l'application (après validation)

1. Pour chaque unité dont l'itinéraire est choisi : fenêtres d'années de passage (dernière coupe + rotation min/max, dans la
   période du PSG, avec la souplesse de ± 4 ans de l'article L.312-5), nature de la coupe selon la fiche, taux plafond.
   Résultat : lignes « proposées » dans la feuille « Coupes », que François accepte, modifie ou supprime.
2. Contrôle des coupes saisies : taux au-delà du plafond, rotation trop courte, coupe rase au-delà de 2 / 4 / 10 ha selon
   la pente (pente du relief IGN), transformation d'un peuplement à plus de 10 m²/ha, capital futur sous 5 m²/ha,
   itinéraire « régression ». Chaque alerte cite la règle et la page.
3. Travaux : rappels des travaux indispensables de la fiche (dégagements, cloisonnements, renouvellement sous 5 ans,
   densités minimales).

## 5. Hors périmètre de ce lot

Choix des essences (rubrique 5.5, déjà en place) ; tarifs de cubage (saisis par François) ; volumes et recettes ;
annexes vertes (en attente d'approbation d'après le SRGS lui-même, p. 7).

## 6. Critères d'acceptation

Tests unitaires : une règle candidate n'est jamais appliquée ; fenêtre de rotation correcte ; plafonds et alertes citant
la page ; données manquantes → NON_EVALUABLE. Essai sur les Combes avec les décisions D1 à D4. Preuves locales (pas Docker).

## 7. Implémentation (G8b, 2026-12-10) — LOCAL UNIQUEMENT

- `tooling/psg/propositions.py` : `propose` (passages au plus tôt, fenêtre de rotation, nature selon la fiche, taux
  maximal, alertes de capital et de matrice, NON_EVALUABLE motivés) et `check_cuts` (taux, rotation, plafond de coupe rase
  de 10 ha). N'utilise que les règles `validated`. Plafond de coupe rase selon la pente : NON évalué tant que la pente par
  unité n'est pas disponible (les unités n'ont pas encore de contour).
- Fiche de saisie : feuille « Itinéraires » (classe SRGS, itinéraire, groupe d'essences, dernière coupe, tiges d'avenir, G).
- Générateur : `--regles-srgs`, sous-partie « Propositions de l'application d'après le SRGS » en 5.2.
- Preuves : `evidence/local-psg-g8-2026-12-10/` (31/31).

## 8. Corrections du relevé (G8g, 2026-12-10) — LOCAL UNIQUEMENT

Relevé recomparé au PDF (G8e) puis corrigé avec l'accord du propriétaire (question de 21 h 38, réponse « Ok » de 21 h 48,
consignées dans `corrections` du relevé) : limites « moins de » marquées strictes (G04, F41, F42, F51, F53, F551) ; F12r sans
la fiche 5.5.2 ; diamètres d'exploitabilité « hors éclaircies ». Le moteur alerte sur un taux égal à une limite stricte.
Reste à soumettre au propriétaire : note de G02, avis « à argumenter » de la moindre intervention, libellés du couvert de F431.
Preuves : `evidence/local-psg-g8g-2026-12-10/` (32/32).
