# Étape 5C — Recherche sur sources officielles : ambiguïtés AMB-01 à AMB-34

Date : 2026-10-05. Révision documentaire. **Aucune règle codée, aucune règle modifiée, aucune activation, aucun manifeste,
aucune migration, aucun identifiant créé.** Les 34 fiches AMB restent `open` dans l'inventaire : le « statut de
recherche » ci-dessous dit seulement ce que les sources publiques permettent d'établir pour le modèle technique.

## 0. Règles de lecture de ce document

- **RESOLVED_FOR_MODEL ne veut pas dire validation juridique.** Cela veut dire qu'une source officielle suffit pour
  fixer le comportement du modèle technique. Les règles restent DRAFT / candidate.
- **Hypothèses internes.** Les « réponses » données le 2026-10-05 dans la conversation entre François et Claude sont des
  **HYPOTHÈSES DE TRAVAIL**, élaborées en interne à partir de la lecture du SRGS et de raisonnements métier.
  - Elles ne sont **pas** des réponses du CNPF, ni une doctrine, ni une validation, ni une interprétation officielle,
    ni une source réglementaire.
  - Chacune est confrontée aux sources au § 3 (tableau HYPOTHESES_INTERNES_VS_SOURCES). Aucune n'est supprimée.
- **Hiérarchie des sources utilisées.**
  - Texte approuvé : SRGS, annexes, arrêtés, Code.
  - Documents officiels de la procédure d'élaboration (DRAAF, CNPF) : ils éclairent l'intention, mais ne peuvent pas
    contredire le texte approuvé.
  - Publication de vulgarisation du CNPF BFC : simple indice.
  - Aucun blog, forum, site commercial ni réponse d'IA n'a été utilisé.
- **Accès.** Les pages et PDF externes au corpus 5B ont été lus le 2026-10-05 dans le navigateur du poste de
  l'utilisateur. Aucun fichier externe n'a été versé au corpus, et **aucune empreinte SHA-256 n'est donnée** pour eux.
- **Lectures visuelles.** Elles ont été faites sur le fichier verrouillé `srgs-cnpf-bfc-version-web.pdf`, dont le
  SHA-256 a été vérifié : `6484747ad4bc1377cd93e227372197c6da161d911a0bde10824ca5c19aace37d`. Les rendus sont archivés
  avec leurs empreintes dans `evidence/visual-checks-5c-recherche/` (§ 4).

## 1. Sources utilisées

### 1.1 Déjà verrouillées dans 5B (corpus inchangé)

| Réf. | Document | Passages utilisés |
| --- | --- | --- |
| SRGS | SRGS BFC, version web (lot `fr-bfc-srgs-2023`) | p. 44 (introduction de la partie II), p. 49 (§ 2.4), p. 57 (§ 4.3), p. 60 (§ 6.1), p. 64-65 (§ 7), p. 72-74, fiches p. 76-100, p. 103 (diamètres) |
| A01 | Annexe 1, essences par grande région écologique (GRECO) | p. 1-3 |
| A03 | Annexe verte Sites inscrits / Sites classés | p. 4 (tableau type 1), p. 6, 8, 10 |
| A04, A05 | Annexes vertes Abords de monuments historiques / Sites patrimoniaux remarquables | liste des exclusions, tableaux |
| A07 | Annexe verte Parc national de forêts | p. 1-6 |
| A09 | Annexe 9, glossaire | entrées « Coupe rase », « Feuillus précieux » |
| RAA | Recueil des actes administratifs BFC-2026-127 | p. 202-203 (arrêté DRAAF/SREAF-2026-11) |
| JO-3, JO-6, JO-7 | Notices Légifrance des arrêtés du 16/06/2026 (JORFTEXT000054283717, 054283693, 054283704) | publication relevée le 2026-10-05 : JORF n° 0144 du 21 juin 2026, textes n° 11, 9 et 10 ; aucun article d'entrée en vigueur |

### 1.2 Sources officielles NON verrouillées dans 5B (à intégrer plus tard, § F)

| Réf. | Document | Émetteur |
| --- | --- | --- |
| CF-R312-4 / R312-5 | Code forestier, articles R. 312-4 et R. 312-5 | Légifrance |
| CF-L122 | Code forestier, articles L. 122-3, L. 122-7, L. 122-8 | Légifrance |
| CF-L312-5 | Code forestier, article L. 312-5 (coupes d'urgence) | Légifrance |
| CC-1 | Code civil, article 1er | Légifrance |
| CRPA-L221-2 | Code des relations entre le public et l'administration, article L. 221-2 | Légifrance |
| DRAAF-REP | « Réponse DRAAF synthèse » : réponse de la DRAAF aux avis du public | DRAAF BFC |
| DRAAF-SYN | « Synthèse DRAAF » : synthèse des contributions du public | DRAAF BFC |
| CNPF-REP | « Réponse CNPF » : réponse du CNPF BFC aux contributions du public | CNPF BFC (pièce publiée par la DRAAF) |
| CNPF-DE | « Déclaration environnementale » (VCM-BFC-2022-12), dossier de consultation | CNPF BFC |
| CNPF-RECUEIL | « Recueil des avis, synthèse et éléments de réponse », dossier de consultation : avis de l'Autorité environnementale (Ae) et mémoire en réponse du CRPF | CNPF BFC / IGEDD |
| PF4 | « Parlons Forêts en BFC » n° 4, juin 2024 | CNPF BFC (coédition Fransylva) |
| CNPF-PAGE | Page « Le Schéma Régional de Gestion Sylvicole (SRGS) », relue le 2026-10-05 | CNPF BFC |

**Limite.** CNPF-DE et CNPF-RECUEIL datent de 2022 et sont **antérieurs** au texte approuvé. Ils ne servent qu'à
éclairer une intention. Quand ils divergent du texte final, c'est le texte final qui prévaut, et la divergence est
signalée.

## 2. Fiches AMB-01 à AMB-34

Le champ « Statut de recherche » prend exactement une des cinq valeurs définies par la consigne.

---

### AMB-01 — Force normative hors des encadrés « Limites »

- **Problème initial.** Des phrases à l'impératif figurent hors des encadrés « Limites ». Sont-elles des règles
  d'agrément ?
- **Passages.** P-SRGS-008/009/010/027/029/115/078/101, P-A06-002/003.
- **Sources trouvées.**
  - SRGS p. 44 : les enjeux sont « structurés en trois parties : situation, recommandations applicables partout, et
    limites au-delà desquelles les instructeurs devront faire remonter un avis défavorable auprès des élus du Conseil
    de Centre. […] Les limites sont identifiables dans le texte par les encadrés. »
  - SRGS p. 74 : « Les points d'attention [trois pictogrammes « ! »] sont des recommandations. » Lecture visuelle
    `srgs-p74-074.png`.
  - CNPF-REP p. 3 : « une série de recommandations valables partout sont détaillées avant que des limites ne soient
    posées. Ces limites aident les instructeurs à émettre le cas échéant un avis défavorable ».
  - CNPF-RECUEIL p. 47 : l'Ae demande de clarifier le « statut de prescription ou de recommandation » (recommandation 16).
    Le CRPF répond qu'« une grille de lecture sera intégrée en début de SRGS ». Le texte final contient l'introduction
    de la p. 44, mais aucun document intitulé « grille de lecture » n'a été trouvé.
  - PF4 p. 6 : « Le principe de limite est une nouveauté qui permettra plus de lisibilité sur le fondement de nos
    demandes de modification ou de refus d'agrément. »
- **Ce que les sources établissent.**
  - Dans la partie II, seuls les encadrés « Limites » portent le mécanisme d'avis défavorable.
  - Les parties « situation » et « recommandations » ne sont pas des limites, même lorsqu'elles sont rédigées à
    l'impératif.
  - Dans les fiches, les paragraphes marqués du pictogramme « ! » (points d'attention) sont des recommandations.
- **Ce qu'elles n'établissent pas.**
  - Le statut juridique d'une formulation impérative placée dans une recommandation (« proscrire », « il convient »).
  - Le statut des « points de vigilance » de l'annexe 6.
  - La portée des contenus du cadre « RÈGLES À RESPECTER » autres que les fourchettes de prélèvement et de rotation (voir AMB-11).
  - Le statut du texte des fiches qui n'est ni un point d'attention ni dans le cadre « RÈGLES À RESPECTER » (voir AMB-11).
- **Hypothèse interne.** Le paragraphe marqué « ! » serait une recommandation, et le cadre « RÈGLES À RESPECTER »
  serait normatif.
- **Vérification.** Première partie CONFIRMÉE (p. 74, pictogrammes). Seconde partie PARTIELLEMENT CONFIRMÉE : l'intitulé
  et la p. 74 le confirment pour les fourchettes.
- **Statut de recherche : PARTIALLY_RESOLVED.**
- **Conséquence pour les candidats.** La règle T1 est confortée : un impératif hors encadré ne devient jamais une
  règle. R0327 reste non transcrite. Les candidats situés dans un paragraphe « ! » relèvent de la recommandation (AMB-11).
- **Décision humaine.** Oui : reclasser éventuellement les candidats « ! » (nouvelle version d'inventaire, pas
  maintenant).
- **Question au CNPF.** Oui, Q1 (statut des contenus non marqués).
- **Nouvelle source à intégrer à 5B.** Oui : CNPF-REP, CNPF-RECUEIL, PF4.

---

### AMB-02 — Effet d'un dépassement

- **Sources trouvées.**
  - SRGS p. 44 : « limites au-delà desquelles les instructeurs devront faire remonter un avis défavorable auprès des
    élus du Conseil de Centre. Ce dernier décide, mais peut toutefois être amené à émettre un avis défavorable bien que
    les limites ne soient pas franchies. »
  - SRGS p. 74 : même mécanisme pour les fourchettes de prélèvement et de rotation, avec possibilité d'un avis
    défavorable même lorsqu'elles sont respectées.
  - CNPF-DE p. 3 : « au-delà des limites définies dans cette partie, le plan de gestion ne peut être agréé qu'après
    justification des choix auprès du Conseil de Centre ».
  - PF4 p. 6 : les limites fondent les « demandes de modification ou de refus d'agrément ».
  - SRGS § 3.3 : cas particulier du refus possible pour le gibier (« pourra faire l'objet d'un refus d'agrément »).
- **Ce que les sources établissent.**
  - Un dépassement entraîne un avis défavorable de l'instructeur, transmis au Conseil de Centre, qui décide.
  - Ce n'est ni un refus automatique, ni une infraction.
  - Le Conseil peut aussi refuser alors qu'aucune limite n'est franchie.
- **Ce qu'elles n'établissent pas.** Rien qui manque pour le modèle.
- **Hypothèse interne.** Pas de refus automatique : avis défavorable de l'instructeur, puis décision du Conseil.
  CONFIRMÉE.
- **Statut de recherche : RESOLVED_FOR_MODEL.**
- **Conséquence.**
  - Le vocabulaire existant `avis_defavorable_instructeur` correspond au texte.
  - Le noyau d'interprétation ne produit jamais « non conforme » : c'est conforme au texte.
  - Aucune règle n'est modifiée.
- **Question au CNPF.** Non.
- **Nouvelle source à intégrer à 5B.** CNPF-DE, PF4 (contexte).

---

### AMB-03 — « En situation de crise grave et avérée, il est possible de déroger au SRGS »

- **Sources trouvées.**
  - SRGS p. 60, § 6.1 (partie « situation », hors encadré) : la phrase elle-même.
  - CF-L312-5, al. 4 : « En cas d'évènements fortuits, accidents, maladies ou sinistres, qui impliquent des mesures
    d'urgence, le propriétaire peut procéder aux coupes nécessaires. Il doit au préalable en aviser le centre régional
    de la propriété forestière et observer un délai fixé par décret pendant lequel le centre peut faire opposition à
    cette coupe. En cas de sinistre de grande ampleur constaté par arrêté du ministre chargé des forêts, il est dispensé
    de cette formalité préalable. »
  - SRGS p. 65, § 7.2 : un modificatif est nécessaire après une coupe d'urgence.
  - SRGS p. 103 : le diamètre d'exploitabilité ne concerne pas les coupes d'urgence.
  - SRGS § 7.3 : au-delà des plafonds de coupe rase, la demande doit être « argumentée (impératifs sanitaires…) pour
    pouvoir être validée par le Conseil de Centre ».
  - CNPF-DE p. 7 (2022, antérieur au texte final) : « Les coupes sanitaires et les coupes rases dans les peuplements qui
    dépérissent ne sont pas prises en compte dans ces seuils de surfaces maximales. »
  - CNPF-RECUEIL p. 25 : l'avis de l'Ae rapporte la même idée.
  - A04 / A05 : les coupes sanitaires d'urgence, « non planifiables », ne sont pas intégrées aux annexes.
- **Ce que les sources établissent.**
  - Le régime légal des coupes d'urgence est celui de l'article L. 312-5 : avis préalable au CRPF, délai d'opposition,
    dispense en cas de sinistre de grande ampleur.
  - La phrase du SRGS est hors encadré « Limites ».
- **Ce qu'elles n'établissent pas.**
  - La portée de « déroger au SRGS » (tout le SRGS ou le seul volet sanitaire).
  - L'autorité qui constate la crise.
  - Le lien avec les plafonds de coupe rase. Le texte final exige une argumentation validée par le Conseil, alors que
    la déclaration environnementale de 2022 disait les coupes sanitaires hors plafonds : les deux formulations divergent.
- **Hypothèse interne.** La phrase ne serait pas une exception globale. NON ÉTABLIE : la lettre (« déroger au SRGS »)
  est générale, et aucune source ne la restreint.
- **Statut de recherche : CNPF_REQUIRED.**
- **Conséquence.** R0145 reste sans lien d'exception et en évaluation humaine. Aucune exception globale n'est posée.
- **Question au CNPF.** Oui, Q2.
- **Nouvelle source à intégrer à 5B.** Oui : CF-L312-5, CNPF-DE.

---

### AMB-04 — Coupes rases : classes de pente et bornes

- **Sources trouvées.**
  - SRGS § 7.3 p. 65 (encadré) : « 2 ha en forte pente (supérieure à 30 %) », « 4 ha en pente modérée (entre 10 % et
    30 %) », « plafonnées à 10 ha d'un seul tenant ».
  - Les mêmes valeurs figurent dans PF4 p. 7, dans CNPF-REP p. 3 (« 10 ha, 4 ha et 2 ha ») et dans CNPF-DE p. 7.
  - A03 p. 4 : classes « pente > à 10 % » des sites de types 2 et 3 (0,5 ou 1 ha).
- **Vérification des sous-points de l'hypothèse interne.**

| Sous-point | Résultat | Justification |
| --- | --- | --- |
| > 30 % = forte pente | CONFIRMED | « supérieure à 30 % » (texte) |
| 30 % exactement = pente modérée | PARTIALLY_CONFIRMED | exclu de la forte pente par le texte ; inclus dans la pente modérée seulement si « entre 10 % et 30 % » est inclusif, ce qu'aucune source ne dit |
| 10 % exactement = pente modérée | NOT_FOUND | même problème d'inclusivité ; aucune classe explicite sous 10 % hors plafond de 10 ha |
| pente = pente moyenne de la zone coupée | NOT_FOUND | aucune méthode de mesure dans le SRGS, les annexes ou les documents de procédure |
| mesure au clisimètre ou par relief numérique (RGE ALTI) | NOT_FOUND | idem ; la décision T1 (pente = variable manuelle qualifiée, jamais déduite d'un relief numérique) reste valable |
| sur-réserves / arbres bio : la coupe reste une coupe rase | PARTIALLY_CONFIRMED | voir AMB-24 |

- **Statut de recherche : PARTIALLY_RESOLVED.** Valeurs et forte pente établies ; bornes 10 % et 30 % et méthode de
  mesure non établies.
- **Conséquence.**
  - R0151 à R0154 (T1, gelées) sont inchangées.
  - Une réponse du CNPF sur les bornes ou sur la méthode pourrait exiger une nouvelle version de R0152 (jamais une
    modification de la version gelée).
- **Question au CNPF.** Oui, Q3.
- **Nouvelle source à intégrer à 5B.** Non (sources déjà dans 5B ; PF4 et CNPF-REP en simple contexte).

---

### AMB-05 — Coupes rases par tranches et contiguïté

- **Sources trouvées.**
  - SRGS § 7.3 : au-delà des seuils, « procéder par tranches non contiguës ». Chaque tranche correspond « à la coupe,
    à la reconstitution du peuplement et aux dégagements nécessaires […], soit un délai minimum de 4 ans. Ce n'est qu'à
    l'issue de cette phase d'installation que la tranche suivante, immédiatement contiguë, pourra être engagée. La
    taille de chaque tranche relève des limites ci-dessus. »
  - A03 p. 4, colonne « Prescriptions » (lecture visuelle `annexe03-p4-04.png`) : « Espacer les coupes rases contiguës
    d'au moins 4 ans dans le programme des coupes et s'engager à respecter cet intervalle durant l'application du DGD,
    sauf motif sanitaire. » La même phrase figure dans A04 et A05.
  - A07 : « en cas de coupes rases contiguës et rapprochées de 4 ans ou moins, leur surface cumulée ne devra pas
    dépasser ces mêmes seuils. »
- **Vérification de l'hypothèse interne.**
  - « Tranche contiguë seulement après reconstitution de la précédente » : CONFIRMED.
  - « Délai minimal de 4 ans » : CONFIRMED.
  - « Deux coupes contiguës plus rapprochées s'additionnent » : PARTIALLY_CONFIRMED. C'est explicite dans l'annexe 7
    (Parc national) ; les annexes 3 à 5 imposent un espacement d'au moins 4 ans ; le corps du SRGS pose une obligation
    de procéder par tranches, pas une règle de cumul.
  - « Aucune distance de contiguïté inventée » : CONFIRMED. Aucune source ne fixe de distance.
- **Ce que les sources n'établissent pas.**
  - Le point de départ exact du délai (début de la coupe, fin de la coupe, fin des dégagements).
  - La définition géométrique de « contiguë ».
  - Le cumul hors du Parc national.
- **Statut de recherche : PARTIALLY_RESOLVED.**
- **Conséquence.** R0155 est sémantiquement clarifiée. La contiguïté et les dates restent des données manuelles ;
  inconnues, elles donnent NOT_EVALUABLE.
- **Question au CNPF.** Oui, Q4.
- **Nouvelle source à intégrer à 5B.** Non.

---

### AMB-06 — Seuils de capital (5 et 10 m²/ha)

- **Sources trouvées.**
  - Les formulations divergentes du SRGS (p. 65, p. 74, fiches 3.3 et 4.4) et du glossaire sont confirmées.
  - PF4 p. 7 ajoute une formulation de vulgarisation : « transformation (G < 5 m²/ha) ou amélioration (G > 5 m²/ha) ».
- **Ce que les sources n'établissent pas.** Le choix entre « < 5 » et « ≤ 5 », ni la surface terrière visée (totale,
  de futaie, des tiges d'avenir ou de qualité).
- **Hypothèse interne.** Aucune.
- **Statut de recherche : CNPF_REQUIRED.** Les formulations sont conservées séparément, sans fusion.
- **Question au CNPF.** Oui, Q5.

---

### AMB-07 — Diversification d'au moins 30 % au-delà de 4 ha

- **Sources trouvées.**
  - SRGS § 4.3 (encadré « Limites ») : « Dans tous les cas, la diversification est exigée par plantation ou par le
    maintien de recrus naturels, avec un taux de diversification d'au moins 30 % de la surface au-delà de 4 ha. Dans le
    cas du peuplier, les cultivars seront assimilés à des essences différentes. »
  - CNPF-REP p. 3 : « limite en matière de diversification des essences lors de la reconstitution (30 % de la surface
    dès 4 ha) ».
  - PF4 p. 7 : « Diversification des reconstitutions d'au moins 30 % de la surface dès 4 ha (plantation, recrû) ».
  - CNPF-DE p. 4 (2022) : « une diversification de 30 % est fortement préconisée ». Cette formulation est antérieure au
    texte final, qui dit « exigée » ; c'est le texte final qui prévaut.
- **Ce que les sources établissent.**
  - 30 % est une part de **surface**.
  - La limite s'applique à la reconstitution / au renouvellement (deux sources CNPF).
  - La plantation et les recrus naturels comptent.
- **Ce qu'elles n'établissent pas.**
  - L'unité d'agrégation des 4 ha : projet, unité de gestion ou cumul sur le document de gestion.
  - La borne : le SRGS dit « au-delà de » (strict), le CNPF dit « dès » (inclusif). Les deux formulations divergent.
- **Statut de recherche : PARTIALLY_RESOLVED.** Aucun cumul de parcelles séparées n'est supposé.
- **Question au CNPF.** Oui, Q6.
- **Nouvelle source à intégrer à 5B.** Oui : CNPF-REP, PF4.

---

### AMB-08 — Part de peuplements monospécifiques non indigènes

- **Sources trouvées.**
  - SRGS § 2.4 (encadré) : « Une vigilance sera apportée pour limiter les projets conduisant à terme à une proportion
    supérieure à 50 % de la surface totale de la propriété en peuplements monospécifiques non indigènes. »
  - PF4 p. 7 : « Moins de 50 % d'une propriété en peuplements monospécifiques non indigènes ».
  - Définition de « monospécifique » en partie I : IGN, plus des 3/4 du couvert.
- **Ce que les sources établissent.**
  - Le dénominateur écrit est la « surface totale de la propriété ».
  - La force est celle d'une vigilance (attention du Conseil).
- **Ce qu'elles n'établissent pas.**
  - Si « surface totale de la propriété » vise la seule surface boisée.
  - Le référentiel de « non indigène » (annexe 1 ? liste IGN 2020 ?).
  - L'horizon « à terme ».
- **Statut de recherche : PARTIALLY_RESOLVED.**
- **Conséquence.** R0102 garde l'effet `attention_conseil` ; le groupe d'essences reste BLOCKED.
- **Question au CNPF.** Oui, Q7.

---

### AMB-09 — Matrice des possibilités (figure 22)

- **Sources trouvées.** Légende de la p. 72 (texte) : « Conseillé », « Possible », « Possible, mais à argumenter avec
  explications des choix dans le DGD », « Régression, fortement déconseillée », « Interdit sauf cas très particuliers à
  argumenter dans le DGD », « ( / ) Non concerné ». On y lit aussi « Tout itinéraire atypique […] pourra toutefois être
  accepté sous réserve d'être accompagné d'un argumentaire ».
- **Ce que les sources n'établissent pas.** La catégorie de chaque cellule, portée par la seule couleur.
- **Statut de recherche : DATA_OR_ARCHITECTURE.** Transcription cellule par cellule sur rendu visuel
  (`srgs-p72-072.png` et p. 73), avec provenance de cellule et double contrôle humain. Aucune catégorie n'est tirée de
  l'OCR seul.
- **Question au CNPF.** Non.

---

### AMB-10 — Listes d'essences ouvertes

- **Sources trouvées.**
  - A09 (glossaire) : « Feuillus précieux : pouvant atteindre une grande valeur économique : érable sycomore, noyers,
    alisier torminal, merisier, frêne... ».
  - Le glossaire **ne définit pas** « essences nobles ».
  - A01 nomme quatre alisiers (blanc, de Fontainebleau, de Mougeot, torminal) et cinq érables (champêtre, plane,
    sycomore, à feuilles d'obier, de Montpellier) au titre de l'indigénat.
  - La fiche 8.1 précise ses propres listes entre parenthèses, par exemple « érables (champêtre, à feuilles d'obier) ».
- **Vérification.**
  - « Feuillus précieux » : liste ouverte du glossaire. CONFIRMED.
  - « Essences nobles » rattachées au glossaire : NOT_FOUND.
  - Alisiers et érables : l'annexe 1 recense des espèces, mais elle ne définit pas les groupes employés dans les fiches.
    PARTIALLY_CONFIRMED.
- **Statut de recherche : CNPF_REQUIRED.** Aucune liste ouverte n'est fermée ; les groupes restent BLOCKED.
- **Question au CNPF.** Oui, Q8.

---

### AMB-11 — « Travaux et coupes indispensables »

- **Sources trouvées.**
  - SRGS p. 73 : les fiches comportent un « détail des travaux et coupes indispensables ».
  - SRGS p. 74 : la légende des pictogrammes « ! » dit qu'ils marquent des recommandations.
- **Lecture visuelle individuelle** (rendus archivés au § 4) :

| Candidat | Page | Fiche | Emplacement |
| --- | --- | --- | --- |
| R0319 | 78 | 1.4 | **dans un paragraphe « ! »** (« A réserver aux zones de forêts alluviales… sans intrants. ») ; sous le paragraphe : « Règles à respecter : Voir Fiche 2.1 » |
| R0324 | 80 | 2.1 | **dans un paragraphe « ! »** (« Ne pas utiliser le même cultivar sur plus de 4 ha contigus ») ; le cadre « RÈGLES À RESPECTER » vient après |
| R0328 | 84 (et 88) | 3.3 (et 4.4) | **ailleurs** : phrase alignée à la marge, sous le paragraphe « ! » et hors de son retrait, au-dessus de « Règles à respecter : Voir Fiche 1.2 » ; ni dans un paragraphe « ! », ni dans un cadre « RÈGLES À RESPECTER ». Même disposition p. 88 (fiche 4.4) |
| R0330 | 86 | 4.1 | **dans un paragraphe « ! »** (« Au moins 30 arbres d'avenir/ha… ») ; le cadre « RÈGLES À RESPECTER » vient après |
| R0331 | 86 | 4.2 | **dans un paragraphe « ! »** |
| R0332 | 90 | 5.2 | **dans un paragraphe « ! »** (« Pour les taillis simples ou furetés pauvres (< 30 tiges d'avenir/ha)… ») |
| R0369 | 98 | 8.1 | **ailleurs** : section « Travaux et coupes indispensables » de la fiche 8.1, **sans pictogramme « ! » ni cadre « RÈGLES À RESPECTER »** (« Travail du sol obligatoire avant plantation ») |
| R0370 | 98 | 8.1 | **ailleurs**, même section (densités et composition) |

- **Vérification de l'hypothèse interne.**
  - « ! » = recommandation : CONFIRMED (p. 74).
  - Cadre « RÈGLES À RESPECTER » obligatoire : PARTIALLY_CONFIRMED (intitulé, et p. 74 pour les fourchettes).
  - « Le grand titre ne donne pas à lui seul le statut normatif » : PARTIALLY_CONFIRMED. La section contient des
    recommandations, mais le statut du texte non marqué (R0328, fiche 8.1) n'est fixé par aucune source.
- **Statut de recherche : PARTIALLY_RESOLVED.**
- **Conséquence.**
  - R0319, R0324, R0330, R0331 et R0332 relèvent de la recommandation d'après la source. Elles ne deviennent jamais
    des limites exécutables, et leur reclassement éventuel demande une décision humaine.
  - R0328, R0369 et R0370 restent en attente.
  - Les rattachements à AMB-11 ont été faits (micro-correction 3, § 5).
- **Question au CNPF.** Oui, Q1.

---

### AMB-12 — Valeurs indicatives

- **Sources trouvées.**
  - SRGS p. 74 : les fourchettes de **prélèvement et de rotation** sont des limites.
  - Rien de général sur « généralement », « le plus souvent » ou « voisin de ».
  - Fiche 2.1 (lecture visuelle `srgs-p80-080.png`) : « plantation de cultivars autorisés (156 à 240 tiges/ha
    généralement en plançons) ». La mise en page ne permet pas de dire si « généralement » porte sur la densité ou sur
    les plançons.
  - Fiche 4.3.1 (p. 87) : « Rotation permettant de prélever entre 40 et 55 % de G tout en laissant un capital sur pied
    de 5 à 13 m²/ha (ou couvert voisin de 30 % après coupe et inférieur à 70 % avant coupe). »
- **Vérification.**
  - « Généralement », « le plus souvent », « voisin de » = valeurs indicatives : NOT_FOUND (aucune définition officielle).
  - Bornes explicites et fourchettes = limites : PARTIALLY_CONFIRMED (seulement prélèvement et rotation, p. 74).
  - Fiche 2.1, « généralement » portant sur les plançons : NOT_FOUND.
  - Fiche 4.3.1, couvert = équivalence approximative et capital = critère principal : **CONTRADICTED** pour la
    hiérarchie. Le texte présente le couvert comme une **alternative** (« ou »), pas comme un critère secondaire.
- **Statut de recherche : PARTIALLY_RESOLVED.**
- **Conséquence.**
  - R0348 doit garder les deux formulations comme alternatives (atomisation future).
  - R0305 et R0351 restent conditionnées.
  - La valeur unique « 25 % » (fiche 4.3.2) n'est pas une fourchette : son statut reste ouvert.
- **Question au CNPF.** Oui, Q9.

---

### AMB-13 — Capital objectif des fiches 1.3 et 3.1 ; « en évitant de dépasser 5 m²/ha »

- **Sources trouvées.**
  - Fiche 1.3 (p. 78, sous « RÈGLES À RESPECTER ») : « 12 à 18 m² […] en feuillu, 15 à 35 en résineux » ;
    « prélèvement maximal de 25 % du volume sur pied ».
  - Fiche 3.1 (p. 83) : « 15 à 35 m² (résineux et mixtes) » ; « prélèvement maximal de 25 % du volume sur pied en
    évitant de dépasser les 5 m²/ha ».
  - SRGS p. 74 : les fourchettes de prélèvement sont des limites.
- **Vérification.**
  - Mixtes de la fiche 1.3 traités avec les valeurs de la fiche 3.1 : NOT_FOUND.
  - Choix à expliciter dans le PSG : NOT_FOUND (c'est une recommandation interne).
  - « En évitant de dépasser 5 m²/ha » = recommandation forte : NOT_FOUND.
  - Limite dure = 25 % du **volume** : CONFIRMED (texte et p. 74).
  - Dépassement de 5 m²/ha seulement à justifier : NOT_FOUND.
- **Statut de recherche : CNPF_REQUIRED.**
- **Conséquence.** R0315 et R0321 inchangées. R0321 est composite (rotation, prélèvement en volume, plafond de
  5 m²/ha) : il faudra l'atomiser plus tard.
- **Question au CNPF.** Oui, Q10.

---

### AMB-14 — Diamètres minimaux

- **Sources trouvées.**
  - SRGS p. 103 : « Limites : la colonne de diamètre d'exploitabilité minimal à respecter correspond au diamètre […]
    en dessous duquel, en futaie régulière, il n'est pas possible de récolter le peuplement sur des stations où il est
    susceptible de produire du bois d'œuvre, sauf cas particuliers à justifier. Ce diamètre minimal ne s'applique pas
    sur des stations où l'essence est inadaptée ou n'a qu'une très faible productivité ».
  - SRGS p. 103 : il « ne concerne pas les éclaircies, ni les coupes intermédiaires, ni les coupes d'urgence ».
  - CNPF-REP p. 5 : « le SRGS ne prévoit pas de diamètre d'exploitabilité maximum. Il est question de diamètres
    minimum et de diamètres recommandés ».
  - PF4 p. 7 : les diamètres des documents de gestion « doivent être supérieurs aux diamètres minimum ».
- **Ce que les sources établissent.**
  - Il s'agit d'une limite **minimale**, en futaie régulière, sur les stations productives.
  - Elle a des exceptions : stations inadaptées ou à très faible productivité, et cas particuliers justifiés.
  - Il n'y a pas de maximum.
- **Ce qu'elles n'établissent pas.**
  - La classification des stations (donnée de terrain ou catalogue).
  - Le contenu des lignes de groupes (référentiel d'essences).
- **Statut de recherche : DATA_OR_ARCHITECTURE.** Aucun groupe BLOCKED n'est fermé sans référentiel.
- **Question au CNPF.** Non.

---

### AMB-15 — Entrée en vigueur des annexes vertes

| Annexe | Acte | Signature | Publication | Disposition d'entrée en vigueur | Date défendable |
| --- | --- | --- | --- | --- | --- |
| 3 (sites inscrits / classés) | arrêté ministériel, JORFTEXT000054283717, NOR TECT2605656A | 16/06/2026 | JORF n° 0144 du 21/06/2026, texte 11 | aucune | **candidate : 22/06/2026** (Code civil, art. 1er : à défaut de date fixée, lendemain de la publication) — à valider par un juriste |
| 6 (arrêtés de protection) | arrêté ministériel, JORFTEXT000054283693 | 16/06/2026 | JORF n° 0144 du 21/06/2026, texte 9 | aucune | candidate : 22/06/2026 (idem) |
| 7 (Parc national de forêts) | arrêté ministériel, JORFTEXT000054283704, NOR TECT2605653A | 16/06/2026 | JORF n° 0144 du 21/06/2026, texte 10 | aucune | candidate : 22/06/2026 (idem) |
| 4 (abords de monuments historiques), 5 (sites patrimoniaux remarquables) | arrêté préfectoral DRAAF/SREAF-2026-11 | 24/07/2026 | RAA BFC-2026-127 du 12/08/2026 ; l'art. 3 prévoit une publication au JORF, **non trouvée** dans la recherche JORF de Légifrance du 2026-10-05 | aucune | **non établie** |

- **Sources.** CC-1 ; CRPA-L221-2 (« Un acte réglementaire entre en vigueur le lendemain du jour de l'accomplissement
  des formalités prévues […], sauf à ce qu'il en soit disposé autrement […] par l'acte réglementaire lui-même ») ;
  notices JO-3, JO-6, JO-7 ; RAA p. 203.
- **Ce que les sources n'établissent pas.**
  - Pour les annexes 4 et 5 : si la publication au recueil suffit alors que l'acte prescrit une publication au JORF.
  - La qualification réglementaire des arrêtés d'approbation, qui conditionne l'application de l'art. 1er du Code civil
    et de l'art. L. 221-2 du CRPA.
- **Statut de recherche : LEGAL_SOURCE_REQUIRED.** La part 3 / 6 / 7 est établie sur pièces ; la part 4 / 5 est
  juridique.
- **Conséquence.** `effective_from` reste vide. Les dates candidates sont consignées, jamais chargées sans validation
  humaine.
- **Question au CNPF.** Non : à soumettre à un juriste ou à la DRAAF.
- **Nouvelle source à intégrer à 5B.** Oui : CC-1, CRPA-L221-2, et date de publication JORF des trois notices.

---

### AMB-16 — Statut actuel des annexes

- **Source.** CNPF-PAGE, relue le 2026-10-05 :
  - « Annexe 2 (en cours d'approbation ministérielle) » ;
  - annexes 3, 6 et 7 « approuvée par arrêté ministériel du 16 juin 2026 » ;
  - annexes 4 et 5 « approuvée par arrêté préfectoral du 24 juillet 2026 ».
  Les notices JORF et le RAA le confirment.
- **Contexte.** PF4 p. 2 (juin 2024) : les annexes vertes n'étaient pas encore approuvées, et « dans l'attente, ce
  sont les anciennes qui s'appliquent en Bourgogne ». C'est utile pour la temporalité historique, mais hors périmètre.
- **Statut de recherche : RESOLVED_FOR_MODEL.** Le sommaire du SRGS de 2024 est obsolète sur ce point.
- **Question au CNPF.** Non.

---

### AMB-17 — « Expérimentation (fiche 8.0) » dans l'annexe 3

- **Sources trouvées.**
  - A03 p. 4, 6, 8, 10 : « sauf l'expérimentation (fiche 8.0) ». Le texte est confirmé, lecture visuelle p. 4.
  - SRGS : la fiche 9.0 s'intitule « Expérimentation » ; les fiches 8.1 et 8.2 concernent la vocation mixte ; il n'y a
    pas de fiche 8.0.
  - CNPF-RECUEIL p. 48 (mémoire en réponse du CRPF, 2022) : « les pré-bois sont bien traités dans le projet de SRGS et
    plus précisément par l'itinéraire 8.0 ».
  - A04 / A05 excluent « les expérimentations forestières » sans numéro de fiche.
- **Vérification.**
  - « Fiche 9.0 visée » : NOT_FOUND. Aucun erratum ni correctif officiel n'a été trouvé.
  - Hypothèse auxiliaire formulée en conversation (« ancienne numérotation où 8.0 = expérimentation ») :
    **CONTRADICTED** par le mémoire de 2022, où 8.0 désignait le pré-bois.
- **Statut de recherche : CNPF_REQUIRED.**
- **Conséquence.** A03.R0004 continue de viser l'itinéraire par son nom, sans numéro.
- **Question au CNPF.** Oui, Q11.

---

### AMB-18 — Annexes 3 à 5 : rattachement des seuils et « 200/300 m »

- **Sources trouvées.**
  - A03 p. 4 (lecture visuelle) : la ligne « Cloisonnement en peuplement résineux » est dans la colonne
    « **Prescriptions** » : « Ne pas avoir recours à des lignes droites de plus de 200/300 m de long si le peuplement
    est visible de loin ».
  - Le chapeau de la même page dit : « les règles de gestion suivantes devront être respectées. Toute dérogation à ces
    prescriptions fera l'objet d'une demande d'avis auprès de l'inspecteur des sites. »
  - La même valeur figure dans A04 et A05.
- **Vérification.** L'hypothèse « ≤ 200 m conforme ; 200 à 300 m tolérable avec justification ; > 300 m non conforme »
  est NOT_FOUND. Aucune source n'explique la double valeur.
- **Ce que les sources établissent.** Le statut de prescription, et l'effet d'une dérogation : demande d'avis à
  l'inspecteur des sites.
- **Statut de recherche : CNPF_REQUIRED** (la question peut aussi relever de la DREAL, coautrice de l'annexe).
- **Conséquence.**
  - Le paramètre reste catégoriel, tel qu'écrit.
  - Le rattachement des autres seuils aux lignes du tableau reste à valider sur rendu visuel (donnée).
- **Question au CNPF.** Oui, Q12.

---

### AMB-19 — Territoire des annexes vertes (zonages)

- **Statut de recherche : DATA_OR_ARCHITECTURE.** L'appartenance à un site classé ou inscrit, aux abords d'un
  monument historique, à un site patrimonial remarquable, à un arrêté de protection ou au cœur du Parc national est une
  donnée géographique externe.
- **Architecture future.**
  - Un objet « zonage » portant : source, version, type, géométrie officielle, période de validité et provenance.
  - Une intersection géographique seulement avec une géométrie officielle.
  - Sinon, une qualification manuelle UNKNOWN / PRESENT / ABSENT, jamais FALSE par défaut.
- Les sources géographiques officielles restent à identifier. Aucune URL n'est donnée ici sans vérification.
- **Micro-correction 4 appliquée** (§ 5). Aucune migration.

---

### AMB-20 — Annexe 1 et signe « (X) »

- **Sources trouvées.**
  - A01, lecture visuelle `annexe01-p1-1.png` : « (X) » apparaît **une seule fois** dans les trois pages (sapin
    pectiné, colonne GRECO Massif central).
  - Aucune légende.
  - Introduction : « présumées indigènes et adaptées », source IGN 2020, « annexe à considérer avec précaution ».
  - La publication IGN 2020 n'a pas été localisée sur un site officiel lors de cette recherche.
- **Vérification.** L'hypothèse « (X) = essence indigène, station pas forcément favorable partout » est NOT_FOUND.
- **Statut de recherche : CNPF_REQUIRED.**
- **Conséquence.** Les groupes restent BLOCKED, et aucune définition de « (X) » n'est inscrite.
- **Question au CNPF.** Oui, Q13.

---

### AMB-21 — Actes externes

- **Sources trouvées.**
  - CF-L122 : l'art. L. 122-7 prévoit une dispense de formalités dans deux cas : document conforme aux annexes (1°),
    ou accord explicite de l'autorité compétente au titre des législations de l'art. L. 122-8 (2°).
  - L'annexe 6 présente des « mesures généralement prévues ».
  - SRGS § 6.3 : les plans de prévention des risques sont une « obligation légale ».
- **Ce que les sources établissent.** La prescription opposable vient de l'acte ou de la législation applicable. Le
  SRGS ne permet pas d'en inventer le contenu.
- **Statut de recherche : RESOLVED_FOR_MODEL** (principe de modèle, pas validation).
- **Question au CNPF.** Non.

---

### AMB-22 — Annexe 7 : tableaux, stations, numérotation

- **Source.** A07 p. 3-4. L'annexe contient elle-même :
  - les correspondances entre l'ancien catalogue de stations (2004) et le nouveau (2021) ;
  - les classes de station (pauvres, moyennes, riches) ;
  - les diamètres par essence et par classe (60, 70, 75, 80, 85 cm).
- **Statut de recherche : DATA_OR_ARCHITECTURE.**
  - Les tableaux peuvent être transcrits sur rendu visuel, avec provenance de cellule.
  - La station réelle de la parcelle reste une donnée de terrain séparée.
  - La numérotation 1, 2, 3, 5… 11 puis 4 est confirmée (anomalie de mise en page sans effet sur le fond).
- **Question au CNPF.** Non.

---

### AMB-23 — Information par le Parc national

- **Source.** A07 :
  - « Ces interdictions sont subordonnées à l'information par le Parc national de forêts du propriétaire ou de
    l'exploitant concerné de l'existence d'un nid occupé et sont applicables dès réception de cette information » ;
  - « C'est à l'établissement public Parc national (EPPN) d'informer le propriétaire de la localisation » des cibles
    patrimoniales, vestiges et espèces sensibles ;
  - les secteurs paysagers sont « portés à connaissance du propriétaire ».
- **Vérification.** L'hypothèse « absence d'information connue = UNKNOWN, jamais FALSE » est CONFIRMED pour la règle de
  déclenchement.
- **Statut de recherche : RESOLVED_FOR_MODEL.** Il faut conserver la provenance et la date de notification.
- **Question au CNPF.** Non.

---

### AMB-24 — Définition de la coupe rase

- **Sources trouvées.**
  - A09 (glossaire) : « récolte de tous les arbres d'une parcelle ».
  - SRGS p. 64 : « l'intégralité du peuplement est récoltée ».
  - Fiche 1.1 : « 100 % des bandes coupées * » et « Reliquat des tiges * », avec la note « * sauf éventuelles
    sur-réserves ou arbres "bios" conservés ».
  - DRAAF-SYN : des contributions du public demandaient une définition plus stricte (« toute coupe laissant moins de
    10 % du couvert »). Rien n'indique qu'elle ait été retenue.
- **Vérification.** L'hypothèse « quelques sur-réserves ou arbres biologiques n'empêchent pas la qualification » est
  PARTIALLY_CONFIRMED : elle est confortée pour les coupes définitives et par bandes de la fiche 1.1, mais aucune
  définition générale ne le dit, et aucun seuil de couvert conservé n'est fixé.
- **Statut de recherche : CNPF_REQUIRED.** Le terme garde ses citations, sans choix.
- **Question au CNPF.** Oui, Q14.

---

### AMB-25 — Portée procédurale

- **Sources trouvées.**
  - CF-L122, art. L. 122-3 : les documents de gestion des particuliers sont les PSG, les RTG et les CBPS, « établis
    conformément aux […] schémas régionaux ».
  - Art. L. 122-7 : la coordination joue pour les documents du « 1° et [des] a et b du 2° », soit, pour les
    particuliers, le **PSG et le RTG**, et **non le CBPS**.
  - Art. L. 122-8 : liste des législations concernées.
  - DRAAF-REP p. 1-2 : la cohérence avec le SRGS est examinée aussi pour les autorisations de coupe (art. L. 124-5,
    L. 312-9) et les coupes extraordinaires (L. 312-5).
- **Statut de recherche : RESOLVED_FOR_MODEL.** Les annexes vertes valent pour l'agrément des PSG et RTG ; le corps du
  SRGS vaut pour les PSG, RTG, CBPS et l'instruction des coupes. La variable de contexte « procédure » est à prévoir
  (proposition M2), sans migration maintenant.
- **Question au CNPF.** Non.

---

### AMB-26 — Contenu du PSG (Code forestier)

- **Sources trouvées** (Légifrance, 2026-10-05).
  - R. 312-4 : contenu du PSG. Le 4° dit : « leur quotité soit en surface pour les coupes rases, soit en volume ou en
    taux de prélèvement » ; durée de 10 à 20 ans.
  - R. 312-5 : « Le plan simple de gestion […] doi[t] être conforme[s] au schéma régional de gestion sylvicole ».
- **Statut de recherche : DATA_OR_ARCHITECTURE** (provenance). Le texte est établi, mais il n'est pas encore versé au
  corpus 5B ; R0115 reste citée sur le SRGS.
- **Question au CNPF.** Non.
- **Nouvelle source à intégrer à 5B.** Oui (§ F).

---

### AMB-27 — Moindre intervention : base de la limite de 10 % et exceptions

- **Sources trouvées.**
  - Fiche 7.0, p. 97 : « Dans la limite de 10 % de la surface forestière du DGD. Cette limitation ne s'applique pas
    aux parcelles situées dans les aires de protection forte au sens de […] la Stratégie nationale pour les aires
    protégées 2030 […]. Elle ne s'applique pas non plus si une convention est signée […] pour le suivi de ses forêts. »
  - Figure 22, p. 73 : « 10 % de la surface du document de gestion ».
  - DRAAF-REP p. 3 : « dans la limite de 10 % de la surface de la propriété boisée […] Les surfaces non accessibles
    (considérée en "hors sylviculture") sont involontairement non gérées, cela n'est donc pas de la libre évolution
    choisie. »
  - CNPF-DE p. 8 (2022) : « aucune limite pour la non intervention liée aux conditions stationnelles […] et une limite
    à 10 % pour les parcelles volontairement figées ».
  - La fiche 7.0 (p. 95) range elle-même sous « Moindre intervention » les parcelles non exploitables, difficilement
    exploitables et « attente ».
- **Vérification.**
  - Base = surface forestière, pas surface cadastrale : PARTIALLY_CONFIRMED. Trois formulations officielles coexistent
    (« surface forestière du DGD », « surface du document de gestion », « surface de la propriété boisée »). Aucune ne
    vise la surface cadastrale totale, mais elles ne coïncident pas forcément.
  - Exemption de plein droit pour les aires de protection forte : CONFIRMED (« ne s'applique pas »).
  - Pas de dérogation supplémentaire : CONFIRMED (aucune procédure décrite).
  - L'instructeur vérifie seulement la preuve : NOT_FOUND.
  - Exemption limitée aux parcelles du périmètre : CONFIRMED pour les aires (« aux parcelles situées dans ») ; NOT_FOUND
    pour la convention, dont la rédaction est générale.
- **Ce que les sources n'établissent pas.** Si la non-intervention imposée par la station ou l'accès compte dans les
  10 %. La DRAAF et la déclaration environnementale disent non ; la fiche 7.0 range ces parcelles dans le même
  itinéraire.
- **Statut de recherche : PARTIALLY_RESOLVED.**
- **Conséquence.** R0361 reste attachée aussi à AMB-01, car son passage figure dans les « Compléments techniques » de
  la fiche. R0362 dépend d'une donnée de zonage (AMB-19).
- **Question au CNPF.** Oui, Q15.
- **Nouvelle source à intégrer à 5B.** Oui : DRAAF-REP, CNPF-DE.

---

### AMB-28 — Forêts sans PSG ni RTG agréé (Parc national)

- **Sources.** A07 et SRGS p. 65 : « Pour les forêts ne disposant pas d'un plan simple de gestion ou d'un règlement
  type de gestion agréé au titre de cette annexe, les coupes rases de plus de 0,5 hectare et les coupes de plus de
  0,5 hectare prélevant un volume supérieur à 75 % du volume sur pied de la futaie, sont soumises à autorisation du
  directeur du PNF. »
- **Statut de recherche : RESOLVED_FOR_MODEL.** Il s'agit d'une procédure distincte, hors du moteur de conformité PSG.
- **Question au CNPF.** Non.

---

### AMB-29 — « V ou G »

- **Sources trouvées.**
  - Fiches : « V ou G ».
  - SRGS p. 74 : « Les éventuels prélèvements sont inférieurs à 10 % du capital sur pied en volume (V) ou en surface
    terrière (G). »
  - § 2.4 : « compatibilité des taux de prélèvements (surface, volume, surface terrière) programmés dans les documents
    de gestion avec les taux détaillés en partie III ».
  - CF-R312-4, 4° : quotité « en volume ou en taux de prélèvement ».
- **Vérification.**
  - Le rédacteur choisit V ou G : NOT_FOUND.
  - Une seule base suffit : NOT_FOUND.
  - La base doit être cohérente avec l'inventaire : NOT_FOUND.
  - Aucune conversion V ↔ G : règle d'outil interne, hors sources (maintenue par D1).
  - Base inconnue = NOT_EVALUABLE : règle d'outil interne (maintenue).
  - Fiches 1.3 et 3.1 en volume seulement : CONFIRMED (« 25 % du volume sur pied ») ; la fiche 3.1 garde « V ou G »
    pour le taillis.
- **Statut de recherche : CNPF_REQUIRED.** Les règles T2a et T2b ne sont pas modifiées.
- **Question au CNPF.** Oui, Q16.

---

### AMB-30 — Fiche 4.1 : « < 25 % de V ou G de la futaie et du taillis »

- **Recherche prioritaire.**
  - Aucune source officielle hors du texte de la fiche n'a été trouvée : rien dans la déclaration environnementale, le
    recueil des avis, les réponses DRAAF et CNPF, ni dans Parlons Forêts n° 4.
  - La fiche 4.2 (même page) reste un **indice** : « futaie : prélèvement < 25 % » ; « taillis : […] 1ère intervention
    pouvant prélever jusqu'à 50 % […], les suivantes moins de 25 % ».
- **Vérification.**
  - 25 % par compartiment : NOT_FOUND (indices seulement).
  - 50 % ne concernant que le taillis : CONFIRMED par la lettre (« prélèvement dans le taillis jusqu'à 50 % »).
- **Statut de recherche : CNPF_REQUIRED.**
- **Conséquence.**
  - R0342 et R0343 restent non transcrites.
  - **R0375 et R0376 sont never_assigned : ils n'ont jamais été attribués et sont définitivement inutilisés. Aucun
    backfill n'est autorisé** (micro-correction 2).
  - Une atomisation future éventuelle prendra des identifiants ≥ R0381.
- **Question au CNPF.** Oui, Q17.

---

### AMB-31 — Rotation réduite à 3 ans ou portée au-delà de 12 ans

- **Sources trouvées.**
  - Fiches 1.3 et 3.1 : « Ces exceptions devront faire l'objet de justifications. »
  - SRGS p. 74 : hors fourchette de rotation, avis défavorable de l'instructeur et décision du Conseil.
  - CNPF-DE p. 3 : « agréé qu'après justification des choix auprès du Conseil de Centre ».
- **Vérification.**
  - Pas de procédure séparée : PARTIALLY_CONFIRMED (aucune procédure n'est décrite).
  - Justification inscrite dans le PSG : NOT_FOUND explicitement (lieu non précisé).
  - Justification insuffisante → avis défavorable → décision du Conseil : PARTIALLY_CONFIRMED (mécanisme général).
- **Ce que les sources n'établissent pas.** Si une rotation justifiée de 3 ans est **dans** la limite (exception
  objective) ou **hors** limite, et donc soumise au Conseil.
- **Statut de recherche : PARTIALLY_RESOLVED.**
- **Conséquence architecturale.**
  - **Pas** d'`exception_of` de R0317 vers R0316, ni de R0322 vers R0321, tant que R0316 et R0321 mêlent rotation et
    prélèvement.
  - Il faudra d'abord atomiser par une nouvelle version et de nouveaux identifiants ≥ R0381, pour qu'une exception de
    rotation ne neutralise jamais le prélèvement.
- **Question au CNPF.** Oui, Q18.

---

### AMB-32 — « avec cloisonnements » (fiches 5.1 et 6.2)

- **Sources trouvées.**
  - Fiche 1.2 : « La première intervention prend aussi en compte l'ouverture de cloisonnements d'exploitation. »
  - Fiche 4.1 : « première intervention avec cloisonnement ».
  - Fiche 5.3 : « 1ère intervention (dont cloisonnements) ».
  - Fiches 5.1 et 6.2 : seulement « avec cloisonnements », sans « première ».
- **Vérification.** L'hypothèse « intervention qui ouvre les cloisonnements » est NOT_FOUND pour les fiches 5.1 et 6.2.
  Ce sont des analogies avec d'autres fiches, pas une preuve.
- **Statut de recherche : CNPF_REQUIRED.** R0353 et R0359 (T2b, gelées) gardent la qualification manuelle.
- **Question au CNPF.** Oui, Q19.

---

### AMB-33 — « selon l'essence » (fiche 5.5.2)

- **Sources trouvées.**
  - Note (b) de la matrice, p. 72 : « inclut les plantations de certaines essences (robinier, châtaignier…) destinées
    à être ensuite conduites en taillis ».
  - Fiche 5.5.2, description : « traitement en taillis d'un boisement prévu pour cela (robinier, châtaignier…) ».
  - Fiche 5.5.2, point d'attention : « Pour certaines essences (châtaignier, robinier, aulne...) […] le taillis simple
    peut être intéressant ».
- **Vérification.**
  - Critère « essences qui rejettent bien de souche » : NOT_FOUND. C'est un raisonnement interne, absent du texte.
  - Exemples robinier et châtaignier : CONFIRMED, en liste ouverte.
  - Exemple aulne : PARTIALLY_CONFIRMED. Il est cité pour le taillis simple en général, pas pour les plantations
    destinées au taillis.
- **Statut de recherche : PARTIALLY_RESOLVED.** Les exemples officiels sont établis ; ni le critère ni la liste fermée
  ne le sont.
- **Conséquence.** R0357 reste en qualification manuelle, sans liste.
- **Question au CNPF.** Oui, Q20.

---

### AMB-34 — Phrase en italique sous « Travaux » dans le cadre « RÈGLES À RESPECTER » (fiche 5.5.2)

- **Sources trouvées.**
  - Lecture visuelle p. 92 (déjà archivée) : la phrase est en italique, sous « ► Travaux », dans le cadre
    « RÈGLES À RESPECTER ».
  - Aucune source ne définit le statut de l'italique.
  - Ailleurs, l'italique sert à des remarques explicatives : NB de la fiche 1.2, remarque de la fiche 4.4 (p. 88),
    « cf. tableau ci-dessous ». C'est un indice contraire, pas une preuve.
- **Vérification.**
  - Phrase réglementaire parce qu'elle est dans le cadre : NOT_FOUND.
  - Retour à la rotation normale après la première coupe : CONFIRMED (« puis rotation de coupe normale »).
  - Taillis à courte révolution (moins de 15 ans) exclus : CONFIRMED (même fiche).
- **Statut de recherche : CNPF_REQUIRED.**
- **Conséquence.** R0357 reste DRAFT / candidate. Micro-correction 1 appliquée : « hypothèse de transcription
  candidate » au lieu de « comportement conservateur ».
- **Question au CNPF.** Oui, Q20.

---

## 3. HYPOTHESES_INTERNES_VS_SOURCES

Hypothèses de travail François + Claude du 2026-10-05. **Aucune n'est une réponse du CNPF.**

| AMB | Hypothèse interne | Source officielle trouvée | Résultat | Commentaire | Conséquence | Question CNPF |
| --- | --- | --- | --- | --- | --- | --- |
| Gén. | Les fourchettes de prélèvement et de rotation sont des limites | SRGS p. 74 | CONFIRMED | lettre du texte | aucune modification | non |
| Gén. | Dépassement → avis défavorable de l'instructeur → décision du Conseil | SRGS p. 44, p. 74 ; CNPF-DE p. 3 | CONFIRMED | — | AMB-02 levée pour le modèle | non |
| Gén. | Les points d'attention sont des recommandations | SRGS p. 74 (pictogrammes) | CONFIRMED | — | — | non |
| 01 / 11 | Le paragraphe « ! » est une recommandation | SRGS p. 74 | CONFIRMED | légende des pictogrammes | R0319, R0324, R0330-R0332 : recommandation | non |
| 01 / 11 | Le cadre « RÈGLES À RESPECTER » est normatif | intitulé ; p. 74 | PARTIALLY_CONFIRMED | établi pour les fourchettes seulement | — | oui (Q1) |
| 11 | Le grand titre ne donne pas à lui seul le statut normatif | p. 73-74 ; lecture visuelle | PARTIALLY_CONFIRMED | statut du texte non marqué inconnu | R0328, R0369, R0370 en attente | oui (Q1) |
| 02 | Pas de refus ni de non-conformité automatique | p. 44 ; PF4 | CONFIRMED | — | — | non |
| 03 | La phrase sur la crise n'est pas une exception globale | aucune ; L. 312-5 encadre les coupes d'urgence | NOT_FOUND | la lettre est générale | aucune exception posée | oui (Q2) |
| 04 | 10 % exactement = pente modérée | — | NOT_FOUND | inclusivité de « entre » | — | oui (Q3) |
| 04 | 30 % exactement = pente modérée | « supérieure à 30 % » | PARTIALLY_CONFIRMED | exclu de la forte pente seulement | — | oui (Q3) |
| 04 | Pente = pente moyenne de la zone coupée | — | NOT_FOUND | — | variable manuelle (T1) | oui (Q3) |
| 04 | Mesure au clisimètre ou par relief numérique (RGE ALTI) | — | NOT_FOUND | — | jamais déduite d'un relief numérique | oui (Q3) |
| 04 / 24 | Quelques sur-réserves ou arbres bio : toujours coupe rase | fiche 1.1 (note *) | PARTIALLY_CONFIRMED | pas de définition générale | — | oui (Q14) |
| 05 | Tranche contiguë seulement après reconstitution | SRGS § 7.3 | CONFIRMED | — | R0155 clarifiée | non |
| 05 | Délai minimal de 4 ans | SRGS § 7.3 ; A03 à A05 ; A07 | CONFIRMED | — | — | non |
| 05 | Coupes contiguës à moins de 4 ans additionnées | A07 ; A03 à A05 (espacement) | PARTIALLY_CONFIRMED | explicite pour le Parc national seulement | — | oui (Q4) |
| 05 | Aucune distance de contiguïté inventée | aucune distance dans les sources | CONFIRMED | — | donnée manuelle | non |
| 07 | 30 % = part de surface | SRGS § 4.3 | CONFIRMED | — | — | non |
| 07 | Seuil lié au renouvellement / à la reconstitution | CNPF-REP ; PF4 | PARTIALLY_CONFIRMED | le texte du SRGS ne le dit pas | — | oui (Q6) |
| 07 | Plantation et recrû comptent | SRGS § 4.3 ; PF4 | CONFIRMED | — | — | non |
| 07 | Pas de cumul de parcelles séparées sans source | — | NOT_FOUND | unité des 4 ha inconnue | aucun cumul supposé | oui (Q6) |
| 10 | « Feuillus précieux » = glossaire, liste ouverte | A09 | CONFIRMED | — | groupe BLOCKED | non |
| 10 | « Essences nobles » = glossaire | — | NOT_FOUND | glossaire muet | — | oui (Q8) |
| 10 | Alisiers = 4 espèces ; érables = 5 espèces | A01 (recensement, pas définition) | PARTIALLY_CONFIRMED | — | groupes BLOCKED | oui (Q8) |
| 12 | « Généralement », « le plus souvent », « voisin de » = indicatif | — | NOT_FOUND | — | non paramétré | oui (Q9) |
| 12 | Bornes explicites et fourchettes = limites | p. 74 (prélèvement / rotation) | PARTIALLY_CONFIRMED | — | — | oui (Q9) |
| 12 | Fiche 2.1 : « généralement » porte sur les plançons | lecture visuelle p. 80 | NOT_FOUND | mise en page ambiguë | — | oui (Q9) |
| 12 | Fiche 4.3.1 : couvert approximatif, capital principal | p. 87 (« ou ») | CONTRADICTED | le texte pose une alternative | R0348 : deux alternatives | oui (Q9) |
| 13 | Mixtes de la fiche 1.3 → valeurs de la fiche 3.1 | — | NOT_FOUND | — | R0315 inchangée | oui (Q10) |
| 13 | Choix à expliciter dans le PSG | — | NOT_FOUND | recommandation interne | — | oui (Q10) |
| 13 | « En évitant de dépasser 5 m²/ha » = recommandation forte | — | NOT_FOUND | — | — | oui (Q10) |
| 13 | Limite dure = 25 % du volume | fiches 1.3 et 3.1 ; p. 74 | CONFIRMED | — | — | non |
| 13 | Dépassement de 5 m²/ha : seulement à justifier | — | NOT_FOUND | — | — | oui (Q10) |
| 17 | Lire « fiche 9.0 » | — | NOT_FOUND | aucun erratum | — | oui (Q11) |
| 17 | Ancienne numérotation (8.0 = expérimentation) | mémoire CRPF 2022 (8.0 = pré-bois) | CONTRADICTED | — | — | oui (Q11) |
| 18 | ≤ 200 m conforme ; 200-300 m toléré ; > 300 m non conforme | — | NOT_FOUND | statut de prescription établi | — | oui (Q12) |
| 20 | « (X) » = indigène, station pas favorable partout | — | NOT_FOUND | — | aucune définition inscrite | oui (Q13) |
| 20 | Cas du sapin pectiné, GRECO Massif central | A01 (lecture visuelle) | CONFIRMED | seule occurrence | — | — |
| 21 | La prescription vient de l'acte externe | L. 122-7, L. 122-8 ; A06 | CONFIRMED | — | — | non |
| 23 | Information du Parc absente → UNKNOWN, jamais FALSE | A07 | CONFIRMED | — | — | non |
| 27 | Base = surface forestière, pas cadastrale | fiche 7.0 ; DRAAF-REP | PARTIALLY_CONFIRMED | trois formulations | — | oui (Q15) |
| 27 | Aire de protection forte = exemption de plein droit | fiche 7.0 | CONFIRMED | — | — | non |
| 27 | Pas de dérogation supplémentaire | fiche 7.0 | CONFIRMED | — | — | non |
| 27 | L'instructeur vérifie seulement la preuve | — | NOT_FOUND | — | — | oui (Q15) |
| 27 | Exemption limitée aux parcelles du périmètre | fiche 7.0 | PARTIALLY_CONFIRMED | oui pour les aires, non établi pour la convention | — | oui (Q15) |
| 28 | Procédure distincte hors moteur PSG | A07 ; SRGS p. 65 | CONFIRMED | — | — | non |
| 29 | Le rédacteur choisit V ou G | — | NOT_FOUND | — | T2a / T2b inchangées | oui (Q16) |
| 29 | Une seule base suffit | — | NOT_FOUND | — | — | oui (Q16) |
| 29 | Base cohérente avec l'inventaire | — | NOT_FOUND | — | — | oui (Q16) |
| 29 | Aucune conversion V ↔ G ; inconnue → NOT_EVALUABLE | règle d'outil (D1), hors sources | — | maintenue par prudence | — | — |
| 29 | Fiches 1.3 et 3.1 : 25 % en volume seulement | texte des fiches | CONFIRMED | 3.1 garde « V ou G » pour le taillis | — | non |
| 30 | 25 % séparément dans la futaie et dans le taillis | fiche 4.2 (indice) | NOT_FOUND | — | R0342 / R0343 non transcrites | oui (Q17) |
| 30 | 50 % ne concerne que le taillis | lettre de la fiche 4.1 | CONFIRMED | — | — | non |
| 31 | Aucune procédure séparée | — | PARTIALLY_CONFIRMED | aucune procédure décrite | — | oui (Q18) |
| 31 | Justification inscrite dans le PSG | — | NOT_FOUND | lieu non précisé | — | oui (Q18) |
| 31 | Justification insuffisante → avis défavorable ; le Conseil décide | p. 74 ; CNPF-DE | PARTIALLY_CONFIRMED | mécanisme général | pas d'`exception_of` avant atomisation | oui (Q18) |
| 32 | « Avec cloisonnements » = intervention qui ouvre | fiches 1.2, 4.1, 5.3 (analogies) | NOT_FOUND | — | qualification manuelle | oui (Q19) |
| 33 | Essences qui rejettent bien de souche | — | NOT_FOUND | critère absent du texte | — | oui (Q20) |
| 33 | Exemples châtaignier, robinier | matrice note (b) ; fiche 5.5.2 | CONFIRMED | liste ouverte | — | — |
| 33 | Exemple aulne | point d'attention de la fiche 5.5.2 | PARTIALLY_CONFIRMED | cité pour le taillis en général | — | oui (Q20) |
| 34 | Phrase réglementaire car dans le cadre « RÈGLES » | — | NOT_FOUND | l'italique sert ailleurs aux remarques | R0357 DRAFT | oui (Q20) |
| 34 | Puis retour à la rotation normale | fiche 5.5.2 | CONFIRMED | — | — | non |
| 34 | Taillis à courte révolution (< 15 ans) exclus | fiche 5.5.2 | CONFIRMED | — | — | non |

## 4. Preuves visuelles archivées

Dossier : `docs/step-5/evidence/visual-checks-5c-recherche/`.

- Rendu : `pdftoppm` 22.02.0 à 90 dpi, sur les fichiers verrouillés dont le SHA-256 a été vérifié par
  `inventory_5c.py check`.
- Examen visuel : rendu pdf.js dans le navigateur du poste, sur le même fichier (même taille, même date de
  modification).
- Les empreintes de p. 90 et p. 92 sont identiques à celles du dossier `visual-checks/` de T2a : le rendu est
  reproductible.

| Image | SHA-256 | Objet |
| --- | --- | --- |
| `srgs-p72-072.png` | `4933e96ddce7dabc4dc677844eb0cb5440c81da6b4f8a20d8a7f99fdbd94cb0e` | matrice et légende (AMB-09, AMB-33) |
| `srgs-p74-074.png` | `dff5fe6c4c70efd735b289d09a0eed4cf46b27ed03593b34f52b9005cf33c9a2` | pictogrammes des points d'attention (AMB-01, AMB-11) |
| `srgs-p78-078.png` | `92640d5cf371585a308dcc878d08f7468b624aa9de0ff44ea34740f8a01573a1` | fiche 1.3 (« RÈGLES ») et fiche 1.4 (R0319 dans « ! ») |
| `srgs-p80-080.png` | `0abfb40592cb296702b4e653e27096ed7aa51c14bc002cacc22f44e32c875a52` | fiche 2.1 (R0324 dans « ! » ; « généralement ») |
| `srgs-p84-084.png` | `89c6db6476431bf0639b4204766904ee0f6cc0a26a72464883d6fb9646cac2fb` | fiche 3.3 (R0328 hors « ! » et hors « RÈGLES ») |
| `srgs-p86-086.png` | `019c33f0f8c2f4fc31672572c7e47d59f09d537d4ef27c9e33d40fac500f3d6a` | fiches 4.1 et 4.2 (R0330, R0331 dans « ! ») |
| `srgs-p87-087.png` | `cd6876dc504d2d7feabe33db710a582df235ae6690060b92496ee6407b64ac50` | fiche 4.3.1 (couvert « ou ») |
| `srgs-p88-088.png` | `f40388e60bc03e30e13370d46acc23497f434256d88399148e173b8bb24a9b14` | fiche 4.4 (même disposition que la fiche 3.3) |
| `srgs-p90-090.png` | `6b73282d4f4eca1fd914f2cbcd4eebe819b7e0bd81b0bf10d69a9a12b87f3cf8` | fiche 5.2 (R0332 dans « ! ») |
| `srgs-p92-092.png` | `e5cfd4cb35c12206f8a2a8a9a7f7c15a3a7ac5dc010b24f6a5377f06b749391c` | fiche 5.5.2 (italique, AMB-34) |
| `srgs-p98-098.png` | `6fb48893565522e658a76c8f0567d61ca3baf149867079e35103e2a7e700a38c` | fiche 8.1 (R0369, R0370 : ni « ! » ni « RÈGLES ») |
| `annexe01-p1-1.png` | `a949cd7f532407767bf9b76c84f634787866986857629030fb2cca2629a12d74` | « (X) », sapin pectiné, GRECO Massif central |
| `annexe03-p4-04.png` | `eab62899d357cb6f6884b7155702e19a4d5bfc86d8b2b56718d9ef1c8678a6ce` | colonnes Prescriptions / Limites ; « fiche 8.0 » ; « 200/300 m » ; espacement de 4 ans |

## 5. Micro-corrections documentaires appliquées (fiches AMB)

Elles sont faites dans `sources/corpus/inventory/fr-bfc-srgs-2023.5c.json` puis régénérées par
`inventory_5c.py render`, et tracées dans `meta.revisions` (2026-10-05).

1. **AMB-34** : « comportement conservateur » devient « hypothèse de transcription candidate ».
2. **AMB-30** : nouveau texte : « R0375 et R0376 sont never_assigned : ils n'ont jamais été attribués et sont
   définitivement inutilisés. Aucun backfill n'est autorisé. »
3. **AMB-11** : rattachement de R0328, R0369 et R0370. `ambiguity_refs` des trois règles candidates et des passages
   P-SRGS-082, P-SRGS-104 et P-SRGS-105 ; ajout de ces passages à la fiche. Aucun changement de statut, de niveau
   d'ambiguïté ni de blocage.
4. **AMB-19** : « variable booléenne » devient « futur contexte de zonage ou qualification catégorielle avec état
   UNKNOWN (UNKNOWN / PRESENT / ABSENT) ; jamais FALSE par défaut ».

Fichiers régénérés : `5C_AMBIGUITES.md`, `5C_REGISTRE_REGLES.md`, `5C_INVENTAIRE_NORMATIF.md`. Les 34 fiches restent
`open`.

Hors fiches AMB, non modifiés : `5C_MAPPING_MODELE.md` emploie encore « variable booléenne » à propos de la grammaire
5A (§ M3, texte général) ; les rapports historiques T2b restent tels quels.

## A. RESOLVED_FOR_MODEL

AMB-02, AMB-16, AMB-21, AMB-23, AMB-25, AMB-28 (6).

## B. PARTIALLY_RESOLVED

AMB-01, AMB-04, AMB-05, AMB-07, AMB-08, AMB-11, AMB-12, AMB-27, AMB-31, AMB-33 (10).

## C. DATA_OR_ARCHITECTURE

AMB-09, AMB-14, AMB-19, AMB-22, AMB-26 (5).

## D. LEGAL_SOURCE_REQUIRED

AMB-15 (1). Entrée en vigueur des annexes 4 et 5 ; qualification des arrêtés d'approbation.

## E. CNPF_REQUIRED

AMB-03, AMB-06, AMB-10, AMB-13, AMB-17, AMB-18, AMB-20, AMB-24, AMB-29, AMB-30, AMB-32, AMB-34 (12).

Total : 6 + 10 + 5 + 1 + 12 = 34.

## F. SOURCES_OFFICIELLES_A_INTEGRER_ULTERIEUREMENT_A_5B

Aucune n'est intégrée pendant ce tour. Aucune empreinte n'est donnée : elles seront calculées à l'intégration, sur les
octets téléchargés.

| Titre | Émetteur | URL officielle | Date | Type | Passage pertinent | AMB | Raison |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Code forestier, art. R. 312-4 et R. 312-5 | Légifrance | https://www.legifrance.gouv.fr/codes/section_lc/LEGITEXT000025244092/LEGISCTA000026128960/ | en vigueur au 05/10/2026 (R. 312-4 depuis le 01/07/2012 ; R. 312-5 depuis le 05/06/2016) | code | contenu du PSG ; 4° quotité ; conformité au SRGS | 26, 29 | source primaire de R0115 |
| Code forestier, art. L. 122-3, L. 122-7, L. 122-8 | Légifrance | https://www.legifrance.gouv.fr/codes/section_lc/LEGITEXT000025244092/LEGISCTA000025245777/ | en vigueur au 05/10/2026 | code | documents de gestion ; coordination des procédures ; législations visées | 21, 25 | portée procédurale des annexes |
| Code forestier, art. L. 312-5 | Légifrance | https://www.legifrance.gouv.fr/codes/article_lc/LEGIARTI000029595931 | en vigueur depuis le 15/10/2014 | code | coupes d'urgence (al. 4), coupes extraordinaires | 03, 25 | régime des coupes d'urgence |
| Code civil, art. 1er | Légifrance | https://www.legifrance.gouv.fr/codes/article_lc/LEGIARTI000006419280 | en vigueur depuis le 01/06/2004 | code | entrée en vigueur des actes publiés au JO | 15 | date d'effet des annexes 3, 6, 7 |
| CRPA, art. L. 221-2 | Légifrance | https://www.legifrance.gouv.fr/codes/article_lc/LEGIARTI000031367544 | en vigueur depuis le 01/01/2016 | code | entrée en vigueur d'un acte réglementaire | 15 | annexes 4, 5 |
| Dates de publication des arrêtés du 16/06/2026 (complément des notices 5B) | Légifrance | https://www.legifrance.gouv.fr/jorf/id/JORFTEXT000054283717 (et 054283693, 054283704) | JORF n° 0144 du 21/06/2026 | notice JO | textes n° 11, 9, 10 ; NOR TECT2605656A, TECT2605653A (PNF) ; pas d'article d'entrée en vigueur | 15 | compléter les notices 5B |
| Réponse de la DRAAF aux avis et propositions du public | DRAAF BFC | https://draaf.bourgogne-franche-comte.agriculture.gouv.fr/IMG/pdf/reponse_draaf_synthese_vf.pdf | page mise à jour le 29/02/2024 | réponse officielle | § 2 (régimes de coupe), § 8 (10 % de la surface de la propriété boisée) | 25, 27 | base de la limite de 10 % |
| Synthèse DRAAF de la consultation | DRAAF BFC | https://draaf.bourgogne-franche-comte.agriculture.gouv.fr/IMG/pdf/synthse_draaf_vf.pdf | idem | synthèse | demandes de définition de la coupe rase | 24 | contexte |
| Réponse du CNPF aux contributions | CNPF BFC (publiée par la DRAAF) | https://draaf.bourgogne-franche-comte.agriculture.gouv.fr/IMG/pdf/reponse_cnpf_vf.pdf | idem | réponse officielle | p. 3 (recommandations et limites ; 10 / 4 / 2 ha ; 30 % dès 4 ha) ; p. 5 (diamètres) | 01, 02, 07, 14 | intention de l'auteur |
| Page DRAAF « Approbation du nouveau SRGS » | DRAAF BFC | https://draaf.bourgogne-franche-comte.agriculture.gouv.fr/approbation-du-nouveau-schema-regional-de-gestion-sylvicole-srgs-a2908.html | publiée le 07/09/2023, mise à jour le 29/02/2024 | page | liste des pièces | — | provenance des trois PDF ci-dessus |
| Déclaration environnementale (VCM-BFC-2022-12) | CNPF BFC | https://cloud.cnpf.fr/index.php/s/3crAs8NSZxyriMT (fichier « 8.Déclaration environnementale.pdf ») | 2022 (antérieure au texte final) | document de procédure | p. 3 (limites et Conseil), p. 4, p. 7 (coupes sanitaires), p. 8 (10 %) | 02, 03, 07, 27, 31 | intention ; divergences signalées |
| Recueil des avis, synthèse et éléments de réponse | CNPF BFC / IGEDD | même partage (fichier « 9. RECUEIL DES AVIS, SYNTHESE ET ELEMENTS DE REPONSE.pdf ») | 2022 | recueil | Ae p. 25, 30-31 ; mémoire du CRPF p. 39-48 (réponse 16 ; « itinéraire 8.0 » = pré-bois) | 01, 03, 17 | traçabilité de la numérotation |
| Parlons Forêts en BFC n° 4 | CNPF BFC (coédition Fransylva) | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2024-06/Parlons%20For%C3%AAts%20en%20BFC%20%234%20-%20Juin%202024_WEB.pdf | juin 2024 | vulgarisation | p. 2, 6, 7 | 01, 02, 06, 07, 08, 14, 16 | indice seulement, jamais normatif |
| Page CNPF « Le SRGS » (relue) | CNPF BFC | https://bourgognefranchecomte.cnpf.fr/gestion-durable-des-forets/la-reglementation/le-schema-regional-de-gestion-sylvicole-srgs | relue le 05/10/2026 | page | statut des annexes 2 à 7 | 16 | relevé daté du statut |
| Publication IGN 2020 « Indigénat des espèces d'arbres… » | IGN | **non localisée** sur un site officiel | 2020 | référentiel | source de l'annexe 1 | 08, 20 | à rechercher |
