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

## 9. Travaux d'après les fiches (G8h, 2026-12-10) — LOCAL UNIQUEMENT

Relevé de 18 règles candidates (13 de travaux ; fiches 2.1, 3.1, 6.2, 6.5, 7.0) et de 27 renvois « voir fiche … », relus
face au PDF (p. 76 à 100, annexe 8 p. 2). Le moteur suit les renvois validés, ne propose pas de passage périodique pour les
fiches de transformation, de populiculture et la fiche 2.3, rappelle les travaux de chaque fiche, date les visites diagnostic
(après chaque coupe, à mi-rotation entre deux coupes de même nature) et alerte : visites absentes du programme, travaux « à
préciser » sans travaux, coupe rase, définitive ou unique sans renouvellement repéré sous 5 ans (SRGS-F12r), moindre
intervention au-delà de 10 %. Tant que ces règles sont candidates, le brouillon des Combes ne change que par deux phrases.
Soumis au propriétaire avec les trois points restants sur G02 et la matrice. Rectificatif du § 8 : le couvert de F431 n'avait
pas à être soumis (libellés déjà justes dans le document validé). Preuves : `evidence/local-psg-g8h-2026-12-10/` (34/34).

## 10. Première intervention et cloisonnements (G8i, 2026-12-10) — LOCAL UNIQUEMENT

Le contrôle des taux saisis utilise les limites déjà validées de la 1re intervention (F12a et F12b « ≤ 45 % », p. 77 ; F53
« jusqu'à 50 % », p. 90) et des coupes avec cloisonnements (F51 « < 50 % », p. 89), reconnues dans la nature de la coupe
(« 1re », « première », « cloisonnement ») ; F53 est enfin contrôlée (« les suivantes moins de 25 % »). Les limites du seul
taillis (fiches 4.1 et 4.2) restent hors contrôle. Combes : aucun changement. Preuves : `evidence/local-psg-g8i-2026-12-10/`
(35/35).

## 11. Cohérence de la saisie avec l'itinéraire (G8j, 2026-12-10) — LOCAL UNIQUEMENT

Alerte « à vérifier » quand la nature d'une coupe ou de travaux saisis sur une unité cite la futaie irrégulière alors que
l'itinéraire de l'unité vise un autre traitement (matrice validée, p. 72-73) ; pas une règle du SRGS. Combes : 7-T1 (1.1) avait
repris de l'ancien PSG la conversion de 2040 ; la fiche v8 la remplace par la « 1re éclaircie » que l'ancien PSG écrit pour ce
type (p. 12). Preuves : `evidence/local-psg-g8j-2026-12-10/` (36/36).

## 12. Validation des règles de travaux ; dernière coupe connue par une borne (G8k, 2026-12-10) — LOCAL UNIQUEMENT

Le propriétaire a validé le 2026-12-10 à 22:34 les 18 règles candidates et les renvois (« ok dans l'ensemble », lecture
annoncée) et les trois points sur SRGS-G02 et la matrice : 39 règles sur 39 validées. La dernière coupe peut être saisie comme
borne (« 2015 au plus tard » : fenêtre « au plus tard ») ou « jamais » (NON_EVALUABLE avec motif). Combes, fiche v9 : 58
propositions, 17 non évaluables. Preuves : `evidence/local-psg-g8k-2026-12-10/` (38/38).

## 13. Réponses du propriétaire aux sept questions (G8l, 2026-12-10) — LOCAL UNIQUEMENT

Extension de SRGS-G02 (fiches 2.2 et 3.3, nuance de la fiche 1.2) refusée par le propriétaire à 22:44 : la règle reprend son
état validé du 20:17 ; seuil du SRGS inchangé, exception « sauf cas particulier argumenté » rappelée. Tiges d'avenir « au moins
30 » acceptées. Combes, fiche v10 : robiniers en fiche 1.2, friches 10A à 10C en 7.0 (9,5 % de moindre intervention), 8 non
évaluables. Preuves : `evidence/local-psg-g8l-2026-12-10/` (39/39).

## 14. Rotation maximale du programme saisi (G8m, 2026-12-10) — LOCAL UNIQUEMENT

Aucune unité ne doit rester sans coupe plus longtemps que la rotation maximale de sa fiche pendant le PSG (début, écarts, fin) ;
bilan par unité dans le brouillon. Combes, fiche v10 : 5 unités à revoir (1-T11, 6-T10, 7-T2, 7-T3, 8-T11). Fiche v11 : rubrique
4.1 remplie d'après la réponse du propriétaire. Preuves : `evidence/local-psg-g8m-2026-12-10/` (40/40).

## 15. Programme des Combes mis en conformité (G8n, 2026-12-10) — LOCAL UNIQUEMENT

À la demande du propriétaire, la fiche v12 (hors git) corrige le programme : coupes avancées ou ajoutées pour la rotation
maximale, taux des coupes de chauffage, visites diagnostic de la fiche 1.3, travaux à préciser des fiches 4.2 et 5.1 repris du
PSG 2026-2045, friches en moindre intervention (cas « attente »). Brouillon : 0 écart de rotation, 0 alerte de travaux ou de
coupes. Aucun changement de code ni de règle. Preuves : `evidence/local-psg-g8n-2026-12-10/`.
