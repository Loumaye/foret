# 5D-D2c — Décisions métier D2C-D1 à D2C-D13 (et questions complémentaires issues de la recherche)

Date : 2026-10-12. Statut : **aucune décision n'est prise.** Le texte de chaque décision est repris mot pour mot de
`5D_D2C_COMPAS_CUBAGE.md` § I ; la « proposition appliquée provisoirement » est le comportement **actuel** du code
(`@foret/caliper-inventory`, `@foret/cubage`), choisi comme le plus prudent, et non un arbitrage. Les recommandations
ci-dessous sont des avis argumentés ; François tranche.

---

## D2C-D1 — Seuil de précomptage non déclaré

- Texte : « Seuil de précomptage non déclaré » — proposition : « totaux des arbres relevés seulement, aucune extrapolation à
  l'hectare ».
- Enjeu : sans seuil connu, la population inventoriée est indéfinie ; une extrapolation à l'hectare serait biaisée vers le haut
  ou le bas sans qu'on le sache.
- Options : (a) statu quo ; (b) seuil par défaut imposé (ex. 7,5 cm IGN) ; (c) seuil exigé à la saisie de la campagne.
- Pour / contre : (a) sûr, mais aucun volume à l'hectare ; (b) pratique mais suppose une donnée non fournie ; (c) fiable,
  ajoute une contrainte de saisie.
- Recommandation : (c), en gardant (a) pour les campagnes existantes. Réponse requise : **oui**. Bloque : extrapolation à
  l'hectare et agrégats par UG (D2c.4).

## D2C-D2 — Diamètre mesuré à une hauteur réelle différente de la hauteur nominale

- Texte : « Diamètre mesuré à une hauteur réelle différente de la hauteur nominale » — proposition : « inutilisable pour G,
  classes, seuil et cubage (aucune correction de hauteur) ».
- Enjeu : tous les tarifs lus (Schaeffer, Chaudé, IGN) sont définis à 1,30 m ; une correction exigerait un modèle de
  décroissance non sourcé.
- Options : (a) statu quo ; (b) correction par une DMM déclarée ; (c) acceptation sous tolérance (ex. ± 10 cm) déclarée par le
  protocole.
- Pour / contre : (a) rigoureux, perte d'arbres ; (b) introduit un modèle ; (c) usuel sur le terrain, mais la tolérance doit
  être sourcée.
- Recommandation : (a), avec (c) seulement si le protocole de mesure D2b.1 déclare une tolérance. Réponse requise : **oui**.
  Bloque : orchestrateur D2c.4 (lecture des détails D2b.1).

## D2C-D3 — Lecture de classe à cheval sur le seuil

- Texte : « Lecture de classe à cheval sur le seuil » — proposition : « population non résolue → effectifs et extrapolation
  NON_EVALUABLE ; alternative : règle explicite du protocole ».
- Enjeu : une classe 5 cm contenant le seuil mélange arbres inventoriés et non inventoriés.
- Options : (a) statu quo ; (b) règle du protocole (classe incluse ou exclue) ; (c) imposer des bornes de classe alignées sur
  le seuil.
- Recommandation : (b) déclarée dans le profil de mesure ; (c) en conseil de saisie. Réponse requise : **oui**. Bloque :
  effectifs et volume à l'hectare des campagnes concernées.

## D2C-D4 — Diamètre représentatif de classe

- Texte : « Diamètre représentatif de classe » — proposition : « seulement convention ACTIVE (déjà en 4C) + acceptation
  explicite par simulation ; résultat marqué approximation ».
- Enjeu : les tarifs sont non linéaires en D (Schaeffer quadratique) ; le centre de classe sous-estime légèrement le volume
  moyen de la classe (inégalité de Jensen) — **à chiffrer**, non chiffré ici.
- Options : (a) statu quo ; (b) centre de classe par défaut ; (c) interdire le cubage par classe.
- Recommandation : (a). Réponse requise : **confirmation**. Bloque : cubage des inventaires par classes (marteloscope 4C).

## D2C-D5 — Préséance entre choix

- Texte : « Préséance entre choix (essence vs tous les arbres, groupe vs essence) » — proposition : « aucune : chevauchement =
  SELECTION_AMBIGUOUS ; alternative à décider : « le plus spécifique l'emporte », déclaré ».
- Enjeu : usage courant « un tarif par essence, un tarif général pour le reste ».
- Options : (a) statu quo ; (b) « le plus spécifique l'emporte », affiché dans le résultat ; (c) choix « tous les arbres sauf
  essences déjà couvertes » explicite.
- Pour / contre : (a) sûr mais lourd ; (b) commode, règle implicite ; (c) explicite et sans ambiguïté, modèle de choix à étendre.
- Recommandation : (c). Réponse requise : **oui**. Bloque : ergonomie du choix ; pas le calcul.

## D2C-D6 — Statut scientifique minimal

- Texte : « Statut scientifique minimal » — proposition : « SOURCE_VERIFIED ou HUMAN_VALIDATED ; tarif local
  PROVIDED_BY_MANAGER signalé ; à confirmer ».
- Enjeu : la recherche montre qu'aucune méthode n'atteint aujourd'hui une vérification complète (définition du volume
  dépendante du calage) ; Schaeffer rapide et lent ont une formule vérifiée (classe A).
- Options : (a) statu quo ; (b) exiger en plus une définition du volume non `UNSPECIFIED` ; (c) admettre `TRANSCRIBED_UNVERIFIED`
  en simulation non officielle.
- Recommandation : (a) + (b) ; refuser (c). Réponse requise : **oui**. Bloque : activation de toute méthode réelle.

## D2C-D7 — Comparabilité des volumes

- Texte : « Comparabilité des volumes » — proposition : « même nature, même écorce, même découpe ; écorce UNSPECIFIED : comparée
  avec avertissement — à confirmer ou à interdire ».
- Enjeu : Schaeffer calé en « aménagement » et IGN « bois fort tige » ne sont pas comparables ; l'écorce est rarement précisée
  dans les sources (Schaeffer, Chaudé, CRPF).
- Options : (a) statu quo ; (b) interdire l'écart chiffré si l'écorce est `UNSPECIFIED` ; (c) statu quo + affichage obligatoire
  des définitions côte à côte.
- Recommandation : (b) pour l'écart chiffré, (c) pour l'affichage. Réponse requise : **oui**. Bloque : comparaison entre tarifs.

## D2C-D8 — Agrégat incomplet

- Texte : « Agrégat incomplet » — proposition : « aucun total partiel ; alternative : total « sur arbres cubés » explicitement
  libellé ».
- Enjeu : un seul arbre hors domaine bloque le total de la placette.
- Options : (a) statu quo ; (b) total partiel libellé avec effectif et G non couverts ; (c) (b) interdit à l'hectare.
- Recommandation : (c) — total partiel libellé, jamais extrapolé. Réponse requise : **oui**. Bloque : restitution PSG.

## D2C-D9 — Précision de restitution

- Texte : « Précision de restitution » — proposition : « moteur sans arrondi ; démonstration à 3 chiffres significatifs ; règle
  d'affichage à fixer (par grandeur, selon la précision de mesure) ».
- Enjeu : Chaudé restitue en m³ à 3 décimales (S-01) ; le volume à l'hectare usuel est arrondi au m³.
- Options : (a) 3 chiffres significatifs partout ; (b) règle par grandeur (arbre : 3 décimales m³ ; hectare : 1 m³/ha ;
  propriété : 10 m³) ; (c) suivre la source de la méthode.
- Recommandation : (b), stockage sans arrondi. Réponse requise : **oui**. Bloque : interface et document PSG, pas le calcul.

## D2C-D10 — Stère

- Texte : « Stère » — proposition : « jamais converti ; unité de restitution d'un taillis à décider avec une source ».
- Enjeu : coefficients d'empilage très variables (0,45–0,77, eforOwn S-12) ; Chaudé publie un tarif de taillis (S-10, protégé).
- Options : (a) statu quo ; (b) conversion avec coefficient déclaré et sourcé par l'utilisateur, libellée.
- Recommandation : (a) jusqu'à une source ; (b) ensuite. Réponse requise : **oui** (taillis). Bloque : volumes de taillis.

## D2C-D11 — Correspondance base → moteur (D2c.4)

- Texte : « Correspondance base → moteur (D2c.4) » — proposition : « essence = interprétation confirmée du libellé ; seuil et
  hauteur nominale = profil de mesure D2b.1 ACTIVE ; hauteur de mesure = détail D2b.1 ; surface de placette : `area_entered_ha`
  est-elle horizontale ? ; classes = schéma + convention ; à valider avant tout orchestrateur ».
- Enjeu : condition préalable à tout calcul sur données stockées et à l'agrégation par placette, peuplement, UG, propriété
  (0036 ne lie qu'à la campagne et à l'arbre).
- Options : valider ligne à ligne ; pour la surface : (a) horizontale déclarée ; (b) correction de pente (nécessite la pente).
- Recommandation : valider la correspondance ; surface horizontale exigée (a). Réponse requise : **oui**. Bloque : **D2c.4
  entier**.

## D2C-D12 — Numéro de tarif

- Texte : « Numéro de tarif (tarifs à une entrée indexés) » — proposition : « paramètre fourni par l'utilisateur dans le
  choix ; son calage sur des hauteurs mesurées serait une méthode distincte, non implémentée ».
- Enjeu : les règles de calage (V50 = H/10 épicéa/sapin, V45 = H/10 hêtre, V55 mélèze ; S-05, S-06) sont rapportées, non
  vérifiées en source primaire ; le numéro détermine aussi la nature du volume (Q-T1).
- Options : (a) statu quo ; (b) aide au calage non contraignante affichée avec sa source ; (c) calage par cubage d'arbres
  échantillons (méthode distincte).
- Recommandation : (a) + (b) comme recommandation non contraignante. Réponse requise : **oui**. Bloque : ergonomie de Schaeffer.

## D2C-D13 — Arbres limites au compas

- Texte : « Arbres limites au compas » — proposition : « les arbres fournis sont ceux retenus sur le terrain ; règles d'arbre
  limite : D2b.x ».
- Enjeu : biais de bord sur placettes à surface fixe.
- Recommandation : statu quo jusqu'à D2b.x. Réponse requise : **confirmation**. Bloque : rien dans le cubage.

---

## Questions complémentaires issues de la recherche (hors numérotation D1–D13)

| Code | Question | Enjeu | Recommandation | Bloque |
|---|---|---|---|---|
| Q-T1 | Où porter la définition du volume d'un tarif indexé (Schaeffer, Algan) : dans la version de méthode (une méthode par nature de calage) ou dans le choix de l'utilisateur ? | la nature du volume dépend du calage (A-06) | une version par nature de calage déclarée (« Schaeffer rapide — calage bois fort tige ») ; aucun champ libre au choix | chargement de Schaeffer |
| Q-T2 | Exclure Schaeffer intermédiaire tant que A-01 est ouverte ? | anomalie −0,39 % | oui, classe D | — |
| Q-T3 | Ajouter les entrées hauteur de découpe / hauteur marchande, C1,30 mesurée et DMM ? | Chaudé, CNPF, IGN, DMM fixe | oui, par nouvelle version de spécification et nouvelle migration, après arbitrage | DMM fixe, barèmes propres à deux entrées |
| Q-T4 | Barèmes propres du gestionnaire : quelles preuves de provenance exiger ? | droits, traçabilité | document source, date, auteur, droits `OWN_DATA` ou accord écrit, valeurs de contrôle tirées du document | voie « barème propre » |
| Q-T5 | Neutraliser la sélection automatique de `dendro` ? | contournement du choix explicite | interdire l'appel de `computeVolume` par tout orchestrateur ; décision sur son avenir avant D2c.4 | D2c.4 |
| Q-T6 | Les tables Chaudé, Algan ou Lapasse acquises par François peuvent-elles être saisies pour son usage interne ? | droits d'auteur | seulement avec accord ou usage interne établi, `INTERNAL_USE_GRANTED`, diffusion `NOT_DIFFUSIBLE` | barèmes protégés |

## Tableau récapitulatif

| Code | Recommandation | Réponse de François requise | Bloque |
|---|---|---|---|
| D2C-D1 | seuil exigé à la saisie ; statu quo sinon | oui | volume à l'hectare, agrégats UG |
| D2C-D2 | inutilisable ; tolérance seulement si protocole | oui | D2c.4 |
| D2C-D3 | règle du protocole | oui | effectifs à cheval sur le seuil |
| D2C-D4 | statu quo | confirmation | cubage par classes |
| D2C-D5 | choix « reste des arbres » explicite | oui | ergonomie du choix |
| D2C-D6 | statu quo + définition du volume précisée | oui | toute activation réelle |
| D2C-D7 | écart interdit si écorce non précisée ; définitions affichées | oui | comparaison |
| D2C-D8 | total partiel libellé, jamais extrapolé | oui | restitution PSG |
| D2C-D9 | règle par grandeur, stockage sans arrondi | oui | affichage |
| D2C-D10 | jamais converti jusqu'à une source | oui | taillis |
| D2C-D11 | valider la correspondance ; surface horizontale | oui | D2c.4 entier |
| D2C-D12 | numéro saisi ; aide au calage non contraignante | oui | Schaeffer |
| D2C-D13 | statu quo jusqu'à D2b.x | confirmation | — |
| Q-T1 à Q-T6 | voir tableau ci-dessus | oui | chargement des tarifs réels |
