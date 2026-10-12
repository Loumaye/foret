# Étape 5C — Clôture documentaire

Date : 2026-10-05. **5C est clôturée dans son état actuel** (décision de l'utilisateur du 2026-10-05 : pas de lot T2d
artificiel ; passage à 5D-A après cette clôture).

- 4 lots validés pour le périmètre technique sous Docker : T1, T2a, T2b (2026-10-04), T2c (2026-10-05).
- **Clôture confirmée sous Docker le 2026-10-05** (mise à jour) : `run-5c`, enchaîné par `run-5da`, après les
  rattachements AMB : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, 0 BLOCKED, 0 INFO, empreintes figées 12/12
  (`docs/step-5/evidence/docker-postgis-5da-2026-10-05/`). 5C est clôturée pour son périmètre technique testé ;
  aucune validation juridique.
- **41 règles transcrites**, toutes `regulatory`, DRAFT / candidate. **Aucune ACTIVE. Aucune validation juridique.**
- 142 candidats de l'inventaire restent non transcrits ; aucun n'est rejeté ni supprimé. Chacun est classé ci-dessous
  avec son motif.
- Cette clôture ne modifie ni T1 / T2a / T2b / T2c, ni leurs manifestes, cas, empreintes ou sorties Docker. Aucune
  migration, aucun identifiant, aucune règle, aucune ambiguïté créée.
- Seule modification de l'inventaire : les rattachements AMB du § 7, **validés par l'utilisateur et appliqués le
  2026-10-05** (aucune force, aucun effet, aucune classe d'évaluation modifiés).
- Les 12 empreintes T2c sont **figées** (`fr-bfc-srgs-2023.t2c.hashes.json`) : T1, T2a, T2b et T2c sont protégés par
  le même contrôle à chaque `run-5c` (§ 2).

Sources : `sources/corpus/inventory/fr-bfc-srgs-2023.5c.json` (inventaire, 183 candidats), manifestes
`sources/corpus/rules/fr-bfc-srgs-2023.t1|t2a|t2b|t2c.json`, `5C_RECHERCHE_AMBIGUITES_SOURCES_OFFICIELLES.md`
(statuts de recherche des AMB), `5C_QUESTIONS_CNPF_RESTANTES.md` (Q1–Q20), lectures visuelles
`evidence/visual-checks-5c-cloture/`.

## 1. Synthèse

| Ensemble | Candidats | Transcrits | Non transcrits |
| --- | --- | --- | --- |
| Partie II, enjeux (R01xx) | 32 | 19 | 13 |
| Partie III, règles générales (R02xx) | 10 | 0 | 10 |
| Fiches itinéraires (R03xx) | 58 | 22 | 36 |
| Annexe 3 — sites inscrits / classés (A03) | 21 | 0 | 21 |
| Annexe 4 — abords de monuments historiques (A04) | 13 | 0 | 13 |
| Annexe 5 — sites patrimoniaux remarquables (A05) | 13 | 0 | 13 |
| Annexe 6 — arrêtés de protection préfectoraux (A06) | 4 | 0 | 4 |
| Annexe 7 — Parc national de forêts (A07) | 32 | 0 | 32 |
| **Total** | **183** | **41** | **142** |

L'annexe 2 (Natura 2000) n'est pas approuvée (5B : `draft_text`) : aucun candidat. Les annexes 1, 8 à 12 ne portent
pas de prescription (annexe 1 : groupes d'essences ; voir § 6).

**Classement principal des 59 candidats du corps du SRGS** (une classe par candidat) :

| Classe | Nb |
| --- | --- |
| Transcrivable, volontairement différée (R0141) | 1 |
| Déjà couverte | 1 |
| Recommandation (pictogramme « ! ») | 5 |
| Dépend d'une valeur recommandée | 1 |
| Appréciation humaine | 6 |
| Statut normatif à établir (hors blocs normatifs ; AMB-01 / AMB-11, Q1) | 7 |
| Ambiguïté ouverte | 23 |
| Dépend d'un groupe d'essences / de la nomenclature | 8 |
| Source ou donnée absente | 3 |
| Suivi annuel | 2 |
| 5D-D | 2 |
| **Total** | **59** |

**Classement principal des 83 candidats des annexes vertes** : 59 prescriptions de zonage, 10 zonage + groupe
d'essences, 2 zonage + stations hors corpus, 8 prescriptions d'exécution de chantier, 4 renvoyées au suivi annuel.
**Tous** dépendent d'un référentiel des zonages qui n'existe pas (AMB-19).

## 2. Les 41 règles transcrites (base de non-régression)

Toutes `regulatory`, DRAFT / candidate, transcrites par le seul compte pilote ; aucune relecture ni validation simulée.

| Règle | Titre (inventaire) | Lot | Effet transcrit | Évaluation |
| --- | --- | --- | --- | --- |
| R0116 | Refus d'agrément pour pression du grand gibier | T1 | refus_agrement_possible | human |
| R0117 | Exception : demandes de bracelets non satisfaites | T1 | — | human |
| R0118 | Itinéraires de moindre intervention exclus des parcs et enclos de chasse | T1 | avis_defavorable_instructeur | partial |
| R0151 | Coupe rase en forte pente | T1 | avis_defavorable_instructeur | partial |
| R0152 | Coupe rase en pente modérée | T1 | avis_defavorable_instructeur | partial |
| R0153 | Plafond des coupes rases d'un seul tenant | T1 | avis_defavorable_instructeur | partial |
| R0154 | Exception : coupe rase au-delà des limites argumentée | T1 | argumentaire_requis | human |
| R0303 | Tiges d'avenir en fin de fourré et au gaulis (régénération naturelle) | T1 | — | partial |
| R0358 | Taillis à courte et très courte révolution exclus | T1 | exclusion_document_gestion | partial |
| R0301 | Travaux de reconstitution obligatoires dans un PSG | T2a | — | partial |
| R0304 | Coupe d'ensemencement | T2a | avis_defavorable_instructeur | partial |
| R0306 | Coupe définitive | T2a | avis_defavorable_instructeur | partial |
| R0307 | Coupes par bandes successives | T2a | avis_defavorable_instructeur | partial |
| R0308 | Coupes par bandes alternes | T2a | avis_defavorable_instructeur | partial |
| R0310 | Densités de tiges d'avenir selon la densité initiale (reboisement) | T2a | — | partial |
| R0316 | Conversion en futaie irrégulière : rotation et prélèvement maximal | T2a | avis_defavorable_instructeur | partial |
| R0318 | Visites diagnostic planifiées | T2a | — | partial |
| R0323 | Futaie irrégulière : prélèvement dans le taillis | T2a | avis_defavorable_instructeur | partial |
| R0326 | Peupleraie : densité à l'âge de contrôle | T2a | — | partial |
| R0373 | Bandes successives : durée maximale de régénération de toute la surface | T2a | — | partial |
| R0374 | Bandes alternes : durée maximale de régénération de toute la surface | T2a | — | partial |
| R0345 | Conversion du mélange futaie-taillis en futaie irrégulière | T2b | avis_defavorable_instructeur | partial |
| R0353 | Conversion des taillis en futaie régulière | T2b | avis_defavorable_instructeur | partial |
| R0354 | Conversion des taillis en futaie irrégulière | T2b | avis_defavorable_instructeur | partial |
| R0355 | Taillis fureté | T2b | avis_defavorable_instructeur | partial |
| R0356 | Taillis simple : rotation | T2b | avis_defavorable_instructeur | partial |
| R0357 | Exception : première coupe avancée d'une plantation traitée en taillis | T2b | — | partial |
| R0359 | Conversion des peuplements clairs en futaie régulière | T2b | avis_defavorable_instructeur | partial |
| R0360 | Peuplements clairs traités en taillis : rotation | T2b | avis_defavorable_instructeur | partial |
| R0101 | Production de bois toujours présente | T2c | avis_defavorable_instructeur | human |
| R0103 | Sapins de Noël et vergers à truffes impossibles en forêt | T2c | exclusion_document_gestion | partial |
| R0104 | Agroforesterie et TTCR exclus des itinéraires | T2c | exclusion_document_gestion | partial |
| R0105 | Installations de loisirs démontables | T2c | avis_defavorable_instructeur | human |
| R0111 | Efforts pour l'équilibre forêt-gibier | T2c | attention_conseil | human |
| R0112 | Enclos d'élevage hors document de gestion | T2c | avis_defavorable_instructeur | partial |
| R0113 | Parcs et enclos de chasse : analyse approfondie | T2c | attention_conseil | human |
| R0114 | Capacité de régénération des peuplements âgés ou pauvres en réserves | T2c | attention_conseil | human |
| R0121 | Milieux naturels associés et patrimoine culturel | T2c | attention_conseil | human |
| R0122 | Reboisement : essences en limite de station ou à problèmes sanitaires | T2c | attention_conseil | human |
| R0131 | Patrimoine culturel | T2c | attention_conseil | human |
| R0142 | Projets à proximité des captages | T2c | attention_conseil | human |

Protection de non-régression :

- T1, T2a, T2b : empreintes figées (`fr-bfc-srgs-2023.t1|t2a|t2b.hashes.json`, 9 + 12 + 8 versions), contrôlées par
  C39–C41 à chaque lot postérieur ; sorties T1 / T2a / T2b régénérées identiques octet pour octet.
- T2c : les 12 empreintes du passage Docker (`results/5c/hash-ts-t2c.jsonl`, SHA-256
  `4193f180dbed2c667600b74154934285383628a52bc8366fd4c840132dc494e6`) sont **figées** le 2026-10-05 dans
  `fr-bfc-srgs-2023.t2c.hashes.json`, avec les SHA-256 de `t2c-load.sql`, `t2c-resolved.json` (identique au passage
  Docker) et `t2c-hash-input.json`.
- Contrôle commun ajouté à `run-5c` (`tooling/corpus/frozen_5c.py`, étape 5e) : pour **chacun** des quatre lots, F1
  empreintes TypeScript du passage = valeurs figées, F2 sorties régénérées = SHA-256 figés, F3 empreintes calculées par
  la base = valeurs figées. Résultat local : 12/12 PASS ; trois mutations (empreinte altérée, SHA-256 de sortie
  altéré, version manquante) sont bien détectées.

## 3. R0141 — transcrivable, volontairement différée

| Champ | Contenu |
| --- | --- |
| Source | SRGS p. 63, § 6.3, encadré « Limites » (même encadré que R0142, transcrite en T2c) |
| Texte | « Le Conseil de Centre sera particulièrement attentif aux risques pour la sécurité des biens et des personnes, en s'appuyant notamment sur les Plans de prévention des risques naturels (obligation légale) lorsqu'ils existent (inondations, mouvements de terrain, incendies…). » |
| Forme prévue | déclencheur de revue `attention_conseil` (sémantique T2c) ; paramètre catégoriel recopié du texte (« inondations », « mouvements de terrain », « incendies », liste ouverte) ; aucun seuil |
| Ambiguïté | AMB-21 (RESOLVED_FOR_MODEL : renvoi à un acte externe, jamais transcrit comme contenu) |
| Pourquoi différée | sa variable (risque naturel, PPR existant) doit être alimentée par la future couche « contraintes environnementales / PPR » ; un lot d'une seule règle serait artificiel |
| Reprise | quand la couche de contraintes existera ; identifiant inchangé ; aucune autre règle n'en dépend |

## 4. Les 59 candidats du corps du SRGS

Colonne AMB : statut de recherche (`RESOLVED` = RESOLVED_FOR_MODEL, `PARTIALLY`, `DATA` = DATA_OR_ARCHITECTURE,
`LEGAL`, `CNPF` = CNPF_REQUIRED) et question CNPF correspondante.

#### Transcrivable, volontairement différée (1)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0141 | Risques naturels et PPR | SRGS p. 63 | AMB-21 (RESOLVED) | encadré « Limites » § 6.3 p. 63 (même encadré que R0142, T2c) ; déclencheur de revue attention_conseil ; termes cités « inondations, mouvements de terrain, incendies » ; différée jusqu'à la couche contraintes environnementales / PPR (décision utilisateur 2026-10-05) |

#### Déjà couverte (1)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0106 | Compatibilité des taux de prélèvement et rotations avec les fiches | SRGS p. 49 ; SRGS p. 74 | AMB-02 (RESOLVED) | règle chapeau (§ 2.4 p. 49 ; p. 74) : la compatibilité aux fourchettes est portée règle par règle par les fiches transcrites (T2a, T2b) ou en attente |

#### Recommandation (pictogramme « ! ») — hors corpus réglementaire actuel (5)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0319 | Populiculture : station permettant le bois d'œuvre sans intrants | SRGS p. 78 | AMB-11 (PARTIALLY, Q1) | paragraphe marqué du pictogramme « ! » (lecture visuelle p. 78, 80, 86, 90 ; légende p. 74 : « Les points d'attention [!] sont des recommandations ») ; AMB-11 : marqué BLOCKED (décision utilisateur T1) ; ne doit pas entrer dans le corpus réglementaire actuel |
| R0324 | Peupleraie : un même cultivar sur surface contiguë limitée | SRGS p. 80 | AMB-11 (PARTIALLY, Q1) | paragraphe marqué du pictogramme « ! » (lecture visuelle p. 78, 80, 86, 90 ; légende p. 74 : « Les points d'attention [!] sont des recommandations ») ; AMB-11 : marqué BLOCKED (décision utilisateur T1) ; ne doit pas entrer dans le corpus réglementaire actuel |
| R0330 | Éligibilité : arbres d'avenir minimaux (fiche 4.1) | SRGS p. 86 | AMB-11 (PARTIALLY, Q1) | paragraphe marqué du pictogramme « ! » (lecture visuelle p. 78, 80, 86, 90 ; légende p. 74 : « Les points d'attention [!] sont des recommandations ») ; AMB-11 : marqué BLOCKED (décision utilisateur T1) ; ne doit pas entrer dans le corpus réglementaire actuel |
| R0331 | Éligibilité : arbres d'avenir minimaux (fiche 4.2) | SRGS p. 86 | AMB-11 (PARTIALLY, Q1) | paragraphe marqué du pictogramme « ! » (lecture visuelle p. 78, 80, 86, 90 ; légende p. 74 : « Les points d'attention [!] sont des recommandations ») ; AMB-11 : marqué BLOCKED (décision utilisateur T1) ; ne doit pas entrer dans le corpus réglementaire actuel |
| R0332 | Éligibilité : taillis pauvres pour transformation (fiche 5.2) | SRGS p. 90 | AMB-11 (PARTIALLY, Q1) | paragraphe marqué du pictogramme « ! » (lecture visuelle p. 78, 80, 86, 90 ; légende p. 74 : « Les points d'attention [!] sont des recommandations ») ; AMB-11 : marqué BLOCKED (décision utilisateur T1) ; ne doit pas entrer dans le corpus réglementaire actuel |

#### Dépend d'une valeur recommandée — hors corpus réglementaire actuel (1)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0365 | Vieillissement : diamètres au-delà de la fourchette recommandée | SRGS p. 96 | AMB-01 (PARTIALLY, Q1) | fiche 7.0 p. 96, colonne « Description » (lecture visuelle 2026-10-05) ; valeur de référence = « maximum de la fourchette recommandée » de la figure 24, colonne exclue comme recommandation ; rattachée à AMB-01 (décision de l'utilisateur, 2026-10-05, § 7) |

#### Appréciation humaine (6)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0208 | Itinéraire atypique | SRGS p. 72 | — | acceptation sur argumentaire (itinéraire atypique ; station inadaptée ou très faible productivité) : appréciation humaine ; R0210 dépend aussi de R0209 |
| R0210 | Exception : station inadaptée ou très faible productivité | SRGS p. 104 | AMB-14 (DATA) | acceptation sur argumentaire (itinéraire atypique ; station inadaptée ou très faible productivité) : appréciation humaine ; R0210 dépend aussi de R0209 |
| R0377 | Fiche 4.1 : le couple prélèvement - rotation permet d'augmenter progressivement le capital de la futaie | SRGS p. 86 | — | obligation qualitative « couple prélèvement - rotation » (DB-5) : appréciation humaine, aucun seuil |
| R0378 | Fiche 5.1 : le couple prélèvement - rotation permet d'augmenter progressivement le capital de la futaie | SRGS p. 89 | — | obligation qualitative « couple prélèvement - rotation » (DB-5) : appréciation humaine, aucun seuil |
| R0379 | Fiche 5.3 : le couple prélèvement - rotation permet d'augmenter progressivement le capital de la futaie | SRGS p. 90 | — | obligation qualitative « couple prélèvement - rotation » (DB-5) : appréciation humaine, aucun seuil |
| R0380 | Fiche 6.2 : le couple prélèvement - rotation permet d'augmenter progressivement le capital de la futaie | SRGS p. 94 | — | obligation qualitative « couple prélèvement - rotation » (DB-5) : appréciation humaine, aucun seuil |

#### Statut normatif à établir (hors blocs normatifs ; AMB-01 / AMB-11, Q1) (7)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0205 | Description des peuplements affinée | SRGS p. 43 | AMB-01 (PARTIALLY, Q1) | Partie I § 2.4 p. 43, texte courant, impératif hors encadré « Limites » et hors « Règles à respecter » ; rattachée à AMB-01 (décision de l'utilisateur, 2026-10-05, § 7) |
| R0211 | Cartographie de la desserte | SRGS p. 107 | AMB-01 (PARTIALLY, Q1) | Partie III § 5.2 « Points d'attention » p. 107, texte courant ; rattachée à AMB-01 (décision de l'utilisateur, 2026-10-05, § 7) |
| R0363 | Îlots de sénescence et réserves : aucune intervention programmée | SRGS p. 96 | AMB-01 (PARTIALLY, Q1) | fiche 7.0 p. 96, colonne « Description simplifiée, nature des interventions, critères de distinction » ; puces « \| », pas de pictogramme « ! » ; fiche sans cadre « Règles à respecter » ; rattachée à AMB-01 (décision de l'utilisateur, 2026-10-05, § 7) |
| R0364 | Zones biologiques non transformées en réserves à gibier | SRGS p. 96 | AMB-01 (PARTIALLY, Q1) | fiche 7.0 p. 96, colonne « Description simplifiée, nature des interventions, critères de distinction » ; puces « \| », pas de pictogramme « ! » ; fiche sans cadre « Règles à respecter » ; rattachée à AMB-01 (décision de l'utilisateur, 2026-10-05, § 7) |
| R0366 | Opposition possible du Conseil (régulation du gibier) | SRGS p. 96 | AMB-01 (PARTIALLY, Q1) | fiche 7.0 p. 96, colonne « Description simplifiée, nature des interventions, critères de distinction » ; puces « \| », pas de pictogramme « ! » ; fiche sans cadre « Règles à respecter » ; rattachée à AMB-01 (décision de l'utilisateur, 2026-10-05, § 7) |
| R0371 | Pré-bois : renouvellement et pâturage | SRGS p. 100 | AMB-11 (PARTIALLY, Q1) | fiche 8.2 p. 100, bloc « Travaux et coupes indispensables », sans « ! » ni « Règles à respecter » ; rattachée à AMB-11 (décision de l'utilisateur, 2026-10-05, § 7) |
| R0372 | Expérimentation encadrée | SRGS p. 100 | AMB-01 (PARTIALLY, Q1) | fiche 9.0 p. 100, colonne « Description » ; rattachée à AMB-01 (décision de l'utilisateur, 2026-10-05, § 7) |

#### Ambiguïté ouverte (23)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0123 | Diversification des reboisements | SRGS p. 57 | AMB-07 (PARTIALLY, Q6) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0145 | Dérogation au SRGS en situation de crise | SRGS p. 60 | AMB-03 (CNPF, Q2) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0155 | Coupes rases par tranches non contiguës | SRGS p. 65 | AMB-05 (PARTIALLY, Q4) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0156 | Peuplements ruinés : méthodes de régénération précisées | SRGS p. 65 | AMB-06 (CNPF, Q5) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0157 | Peuplements améliorables : méthodes d'enrichissement précisées | SRGS p. 65 | AMB-06 (CNPF, Q5) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0158 | Transformation impossible au-delà du seuil de capital (partie II) | SRGS p. 65 | AMB-06 (CNPF, Q5) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0202 | Peuplement pauvre : transformation au-delà du seuil | SRGS p. 74 | AMB-06 (CNPF, Q5) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0203 | Peuplement améliorable : choix explicités et prélèvement limité | SRGS p. 74 | AMB-06 (CNPF, Q5) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0204 | Peuplement ruiné : pas de prélèvement sous le seuil | SRGS p. 74 | AMB-06 (CNPF, Q5) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0305 | Coupes secondaires | SRGS p. 76 | AMB-12 (PARTIALLY, Q9), AMB-29 (CNPF, Q16) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0315 | Conversion en futaie irrégulière : capital objectif et prélèvement | SRGS p. 78 | AMB-13 (CNPF, Q10) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0317 | Exception : rotation réduite ou allongée justifiée (conversion) | SRGS p. 78 | AMB-31 (PARTIALLY, Q18) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0321 | Futaie irrégulière : rotation et prélèvement | SRGS p. 83 | AMB-13 (CNPF, Q10) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0322 | Exception : rotation réduite ou allongée justifiée (futaie irrégulière) | SRGS p. 83 | AMB-31 (PARTIALLY, Q18) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0327 | Taillis après peupleraie : régression argumentée | SRGS p. 81 | AMB-01 (PARTIALLY, Q1) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0328 | Pas de transformation au-delà du capital d'avenir (fiches 3.3, 4.4) | SRGS p. 84 | AMB-06 (CNPF, Q5), AMB-11 (PARTIALLY, Q1) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0342 | Conversion du mélange futaie-taillis en futaie régulière : préparation | SRGS p. 86 | AMB-29 (CNPF, Q16), AMB-30 (CNPF, Q17) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0343 | Exception : première intervention avec cloisonnement (fiche 4.1) | SRGS p. 86 | AMB-29 (CNPF, Q16), AMB-30 (CNPF, Q17) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0348 | Taillis sous futaie : plan de balivage et coupes | SRGS p. 87 | AMB-12 (PARTIALLY, Q9) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0351 | Mélange futaie-taillis sans balivage strict | SRGS p. 87 | AMB-12 (PARTIALLY, Q9), AMB-29 (CNPF, Q16) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0361 | Moindre intervention : part maximale de la surface | SRGS p. 97 | AMB-27 (PARTIALLY, Q15), AMB-01 (PARTIALLY, Q1) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0362 | Exception : aires de protection forte ou convention | SRGS p. 97 | AMB-27 (PARTIALLY, Q15), AMB-19 (DATA) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |
| R0369 | Sylvitrufficulture : travail du sol | SRGS p. 98 | AMB-11 (PARTIALLY, Q1) | ambiguïté ouverte (voir colonne AMB) ; aucune résolution silencieuse |

#### Dépend d'un groupe d'essences / de la nomenclature (8)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0102 | Part de peuplements monospécifiques non indigènes | SRGS p. 40 ; SRGS p. 49 | AMB-08 (PARTIALLY, Q7) | groupe d'essences BLOCKED ou nomenclature non validée (AMB-10 / AMB-14 / AMB-20) |
| R0209 | Diamètre d'exploitabilité minimal en futaie régulière | SRGS p. 104 ; SRGS p. 105 | AMB-14 (DATA) | groupe d'essences BLOCKED ou nomenclature non validée (AMB-10 / AMB-14 / AMB-20) |
| R0302 | Densité minimale de renouvellement | SRGS p. 76 | AMB-10 (CNPF, Q8) | groupe d'essences BLOCKED ou nomenclature non validée (AMB-10 / AMB-14 / AMB-20) |
| R0311 | Éclaircies : prélèvement maximal en résineux | SRGS p. 77 | AMB-10 (CNPF, Q8), AMB-29 (CNPF, Q16) | groupe d'essences BLOCKED ou nomenclature non validée (AMB-10 / AMB-14 / AMB-20) |
| R0312 | Éclaircies : prélèvement maximal en feuillus | SRGS p. 77 | AMB-10 (CNPF, Q8), AMB-29 (CNPF, Q16) | groupe d'essences BLOCKED ou nomenclature non validée (AMB-10 / AMB-14 / AMB-20) |
| R0313 | Éclaircies : rotations par groupe d'essences | SRGS p. 77 | AMB-10 (CNPF, Q8) | groupe d'essences BLOCKED ou nomenclature non validée (AMB-10 / AMB-14 / AMB-20) |
| R0347 | Taillis sous futaie : baliveaux | SRGS p. 87 | AMB-10 (CNPF, Q8) | groupe d'essences BLOCKED ou nomenclature non validée (AMB-10 / AMB-14 / AMB-20) |
| R0370 | Sylvitrufficulture : densités et composition | SRGS p. 98 | AMB-10 (CNPF, Q8), AMB-11 (PARTIALLY, Q1) | groupe d'essences BLOCKED ou nomenclature non validée (AMB-10 / AMB-14 / AMB-20) |

#### Source ou donnée absente (3)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0115 | Contenu cynégétique obligatoire du PSG | SRGS p. 52 | AMB-26 (DATA) | source primaire (Code forestier R. 312-4) hors corpus 5B (AMB-26) |
| R0124 | Réglementations des zonages respectées dans le document | SRGS p. 53 | AMB-21 (RESOLVED) | renvoi aux règles de zonages externes (AMB-21) : dépend d'un référentiel des zonages |
| R0320 | Futaie irrégulière : capital objectif | SRGS p. 83 | AMB-13 (CNPF, Q10) | accroissement mesuré absent du modèle d'inventaire ; G/ha non calculable sur les Combes (4C) |

#### Renvoyée au suivi annuel (2)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0146 | Modificatif après coupe d'urgence | SRGS p. 62 | — | obligation postérieure à un événement ou en cours de document : non évaluable à l'agrément ; futur suivi annuel |
| R0161 | Changement d'orientation par demande de coupe ou avenant | SRGS p. 69 | — | obligation postérieure à un événement ou en cours de document : non évaluable à l'agrément ; futur suivi annuel |

#### Renvoyée à 5D-D (2)

| Candidat | Titre | Pages | AMB (statut de recherche, question) | Motif |
| --- | --- | --- | --- | --- |
| R0206 | Matrice : transition à argumenter | SRGS p. 72 | AMB-09 (DATA) | matrice de la figure 22 (AMB-09) : exige la typologie des peuplements actuel / objectif (5D-D) et une transcription visuelle des cellules |
| R0207 | Matrice : régression | SRGS p. 72 | AMB-09 (DATA) | matrice de la figure 22 (AMB-09) : exige la typologie des peuplements actuel / objectif (5D-D) et une transcription visuelle des cellules |


## 5. Les 83 candidats des annexes vertes

Communs à tous :

- territoire = un zonage (site, abords, SPR, APP, Parc national) absent du référentiel territorial (AMB-19,
  DATA_OR_ARCHITECTURE) : impossible de dire à quelle forêt ils s'appliquent ;
- annexes 4 et 5 : entrée en vigueur à établir (AMB-15, LEGAL_SOURCE_REQUIRED) ;
- on ne sait pas aujourd'hui si le Domaine des Combes est concerné par l'un de ces zonages ; ce sera une donnée de la
  future couche de contraintes, jamais une hypothèse.

| Annexe | Zonage | Candidats | Prescription de zonage | Zonage + groupe d'essences | Zonage + stations / tableaux hors corpus | Prescription d'exécution de chantier | Après événement / avenant |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A03 | Sites inscrits / sites classés | 21 | 17 | 3 | 0 | 0 | 1 |
| A04 | Abords de monuments historiques | 13 | 10 | 3 | 0 | 0 | 0 |
| A05 | Sites patrimoniaux remarquables | 13 | 10 | 3 | 0 | 0 | 0 |
| A06 | Arrêtés de protection préfectoraux | 4 | 4 | 0 | 0 | 0 | 0 |
| A07 | Parc national de forêts | 32 | 18 | 1 | 2 | 8 | 3 |

| Candidat | Titre | Pages | Effet candidat | Évaluation | AMB | Classe |
| --- | --- | --- | --- | --- | --- | --- |
| A03.R0001 | Dessertes lourdes, drainage, terrassement hors annexe | annexe-03 p. 2 | non_conformite | partial | — | Prescription de zonage |
| A03.R0002 | Défrichement et boisement de terres hors DGD | annexe-03 p. 2 | non_conformite | partial | — | Prescription de zonage |
| A03.R0003 | Renouvellement après coupe d'urgence par avenant | annexe-03 p. 2 | non_conformite | not_evaluable | — | Après événement / avenant |
| A03.R0004 | Expérimentation exclue (types 1 à 4) | annexe-03 p. 4 | non_conformite | partial | AMB-17 (CNPF, Q11), AMB-19 (DATA) | Prescription de zonage |
| A03.R0010 | Coupe rase : formes irrégulières | annexe-03 p. 4 | avis_externe_requis | human | — | Prescription de zonage |
| A03.R0011 | Coupes rases contiguës espacées | annexe-03 p. 4 | avis_externe_requis | auto | — | Prescription de zonage |
| A03.R0012 | Taillis sous futaie : pas de coupe classique du taillis | annexe-03 p. 4 | avis_externe_requis | partial | — | Prescription de zonage |
| A03.R0013 | Régénération résineuse : feuillus en mélange | annexe-03 p. 4 | avis_externe_requis | human | — | Prescription de zonage |
| A03.R0014 | Coupe définitive sur régénération acquise | annexe-03 p. 4 | avis_externe_requis | partial | — | Prescription de zonage |
| A03.R0015 | Plantations : essences indigènes | annexe-03 p. 4 | avis_externe_requis | partial | AMB-20 (CNPF, Q13) | Zonage + groupe d'essences |
| A03.R0016 | Plantations : part d'autres essences adaptées à la GRECO | annexe-03 p. 4 | avis_externe_requis | partial | AMB-20 (CNPF, Q13) | Zonage + groupe d'essences |
| A03.R0017 | Renouvellement de peuplements non indigènes : densité plafonnée | annexe-03 p. 4 | avis_externe_requis | partial | AMB-20 (CNPF, Q13) | Zonage + groupe d'essences |
| A03.R0018 | Résineux : pas d'éclaircie systématique | annexe-03 p. 4 | avis_externe_requis | partial | — | Prescription de zonage |
| A03.R0019 | Cloisonnements résineux : pas de longues lignes droites visibles | annexe-03 p. 4 | avis_externe_requis | human | AMB-18 (CNPF, Q12) | Prescription de zonage |
| A03.R0020 | Dérogation : avis de l'inspecteur des sites | annexe-03 p. 4 | avis_externe_requis | human | — | Prescription de zonage |
| A03.R0031 | Type 1 : limite de coupe rase déclenchant l'avis DREAL | annexe-03 p. 4 | avis_externe_requis | partial | AMB-18 (CNPF, Q12), AMB-19 (DATA) | Prescription de zonage |
| A03.R0032 | Type 2 : limite de coupe rase déclenchant l'avis DREAL | annexe-03 p. 6 | avis_externe_requis | partial | AMB-18 (CNPF, Q12), AMB-19 (DATA) | Prescription de zonage |
| A03.R0033 | Type 3 : limite de coupe rase déclenchant l'avis DREAL | annexe-03 p. 8 | avis_externe_requis | partial | AMB-18 (CNPF, Q12), AMB-19 (DATA) | Prescription de zonage |
| A03.R0034 | Type 4 : limite de coupe rase déclenchant l'avis DREAL | annexe-03 p. 10 | avis_externe_requis | partial | AMB-18 (CNPF, Q12), AMB-19 (DATA) | Prescription de zonage |
| A03.R0035 | Taillis sous futaie et coupe définitive : limites déclenchant l'avis DREAL | annexe-03 p. 4 | avis_externe_requis | partial | AMB-18 (CNPF, Q12), AMB-04 (PARTIALLY, Q3) | Prescription de zonage |
| A03.R0036 | Type 5 : prescriptions du type 1 le cas échéant | annexe-03 p. 11 | renvoi | human | AMB-19 (DATA) | Prescription de zonage |
| A04.R0010 | Coupe rase : formes irrégulières | annexe-04 p. 3 | avis_externe_requis | human | — | Prescription de zonage |
| A04.R0011 | Coupes rases contiguës espacées | annexe-04 p. 3 | avis_externe_requis | auto | — | Prescription de zonage |
| A04.R0012 | Taillis sous futaie : pas de coupe classique du taillis | annexe-04 p. 3 | avis_externe_requis | partial | — | Prescription de zonage |
| A04.R0013 | Régénération résineuse : feuillus en mélange | annexe-04 p. 3 | avis_externe_requis | human | — | Prescription de zonage |
| A04.R0014 | Coupe définitive sur régénération acquise | annexe-04 p. 3 | avis_externe_requis | partial | — | Prescription de zonage |
| A04.R0015 | Plantations : essences indigènes | annexe-04 p. 3 | avis_externe_requis | partial | AMB-20 (CNPF, Q13) | Zonage + groupe d'essences |
| A04.R0016 | Plantations : part d'autres essences adaptées | annexe-04 p. 3 | avis_externe_requis | partial | AMB-20 (CNPF, Q13) | Zonage + groupe d'essences |
| A04.R0017 | Renouvellement de non indigènes : densité plafonnée | annexe-04 p. 3 | avis_externe_requis | partial | AMB-20 (CNPF, Q13) | Zonage + groupe d'essences |
| A04.R0018 | Résineux : pas d'éclaircie systématique | annexe-04 p. 3 | avis_externe_requis | partial | — | Prescription de zonage |
| A04.R0019 | Cloisonnements résineux : lignes droites | annexe-04 p. 3 | avis_externe_requis | human | AMB-18 (CNPF, Q12) | Prescription de zonage |
| A04.R0020 | Dérogation : avis de l'Architecte des bâtiments de France | annexe-04 p. 3 | avis_externe_requis | human | — | Prescription de zonage |
| A04.R0031 | Limite de coupe rase déclenchant l'avis ABF | annexe-04 p. 3 | avis_externe_requis | partial | AMB-18 (CNPF, Q12), AMB-19 (DATA) | Prescription de zonage |
| A04.R0035 | Taillis sous futaie et coupe définitive : limites déclenchant l'avis ABF | annexe-04 p. 3 | avis_externe_requis | partial | AMB-18 (CNPF, Q12), AMB-04 (PARTIALLY, Q3) | Prescription de zonage |
| A05.R0010 | Coupe rase : formes irrégulières | annexe-05 p. 3 | avis_externe_requis | human | — | Prescription de zonage |
| A05.R0011 | Coupes rases contiguës espacées | annexe-05 p. 3 | avis_externe_requis | auto | — | Prescription de zonage |
| A05.R0012 | Taillis sous futaie : pas de coupe classique du taillis | annexe-05 p. 3 | avis_externe_requis | partial | — | Prescription de zonage |
| A05.R0013 | Régénération résineuse : feuillus en mélange | annexe-05 p. 3 | avis_externe_requis | human | — | Prescription de zonage |
| A05.R0014 | Coupe définitive sur régénération acquise | annexe-05 p. 3 | avis_externe_requis | partial | — | Prescription de zonage |
| A05.R0015 | Plantations : essences indigènes | annexe-05 p. 3 | avis_externe_requis | partial | AMB-20 (CNPF, Q13) | Zonage + groupe d'essences |
| A05.R0016 | Plantations : part d'autres essences adaptées | annexe-05 p. 3 | avis_externe_requis | partial | AMB-20 (CNPF, Q13) | Zonage + groupe d'essences |
| A05.R0017 | Renouvellement de non indigènes : densité plafonnée | annexe-05 p. 3 | avis_externe_requis | partial | AMB-20 (CNPF, Q13) | Zonage + groupe d'essences |
| A05.R0018 | Résineux : pas d'éclaircie systématique | annexe-05 p. 3 | avis_externe_requis | partial | — | Prescription de zonage |
| A05.R0019 | Cloisonnements résineux : lignes droites | annexe-05 p. 3 | avis_externe_requis | human | AMB-18 (CNPF, Q12) | Prescription de zonage |
| A05.R0020 | Dérogation : avis de l'Architecte des bâtiments de France | annexe-05 p. 3 | avis_externe_requis | human | — | Prescription de zonage |
| A05.R0031 | Limite de coupe rase déclenchant l'avis ABF | annexe-05 p. 3 | avis_externe_requis | partial | AMB-18 (CNPF, Q12), AMB-19 (DATA) | Prescription de zonage |
| A05.R0035 | Taillis sous futaie et coupe définitive : limites déclenchant l'avis ABF | annexe-05 p. 3 | avis_externe_requis | partial | AMB-18 (CNPF, Q12), AMB-04 (PARTIALLY, Q3) | Prescription de zonage |
| A06.R0001 | Conformité aux arrêtés préfectoraux de protection | annexe-06 p. 3 | non_conformite | not_evaluable | AMB-21 (RESOLVED) | Prescription de zonage |
| A06.R0002 | Écosystèmes associés maintenus en l'état | annexe-06 p. 3 | non_conformite | human | AMB-01 (PARTIALLY, Q1) | Prescription de zonage |
| A06.R0003 | Bande boisée en bord de berge | annexe-06 p. 3 | non_conformite | partial | AMB-01 (PARTIALLY, Q1) | Prescription de zonage |
| A06.R0004 | Transformation après examen de l'amélioration | annexe-06 p. 3 | non_conformite | human | — | Prescription de zonage |
| A07.R0001 | Taillis à courte révolution exclus | annexe-07 p. 3 | non_conformite | partial | — | Prescription de zonage |
| A07.R0002 | Libre évolution cartographiée | annexe-07 p. 3 | non_conformite | partial | — | Prescription de zonage |
| A07.R0003 | Coupes rases plafonnées hors cibles | annexe-07 p. 3 | non_conformite | auto | AMB-23 (RESOLVED) | Prescription de zonage |
| A07.R0004 | Coupes rases contiguës et rapprochées : surface cumulée | annexe-07 p. 3 | non_conformite | partial | AMB-05 (PARTIALLY, Q4) | Prescription de zonage |
| A07.R0005 | Cibles patrimoniales : coupes rases interdites | annexe-07 p. 3 | non_conformite | partial | AMB-23 (RESOLVED) | Prescription de zonage |
| A07.R0006 | Cibles patrimoniales : prélèvement limité sur la période | annexe-07 p. 3 | autorisation_requise | partial | AMB-23 (RESOLVED) | Prescription de zonage |
| A07.R0007 | Information du PNF au-delà des limites | annexe-07 p. 3 | autorisation_requise | human | — | Prescription de zonage |
| A07.R0008 | Secteurs à forte sensibilité paysagère | annexe-07 p. 3 | renvoi | not_evaluable | AMB-23 (RESOLVED) | Prescription de zonage |
| A07.R0009 | Diamètres d'exploitabilité précisés | annexe-07 p. 4 | non_conformite | partial | — | Prescription de zonage |
| A07.R0010 | Diamètres minimaux par essence et classe de station | annexe-07 p. 4 | non_conformite | not_evaluable | AMB-22 (DATA) | Zonage + stations / tableaux hors corpus |
| A07.R0011 | Régime des plantations (cibles / hors cibles) | annexe-07 p. 5 | autorisation_requise | not_evaluable | AMB-22 (DATA) | Zonage + groupe d'essences |
| A07.R0012 | Résineux après résineux sauf bord de cours d'eau | annexe-07 p. 5 | non_conformite | partial | — | Prescription de zonage |
| A07.R0013 | Essences et proportions stipulées | annexe-07 p. 5 | non_conformite | partial | — | Prescription de zonage |
| A07.R0014 | Mode de protection contre le gibier précisé | annexe-07 p. 5 | non_conformite | partial | — | Prescription de zonage |
| A07.R0015 | Engrillagements hors cibles | annexe-07 p. 5 | autorisation_requise | partial | — | Prescription de zonage |
| A07.R0016 | Engrillagements interdits en cibles | annexe-07 p. 5 | non_conformite | partial | AMB-23 (RESOLVED) | Prescription de zonage |
| A07.R0017 | Truffières grillagées proches d'un bâtiment | annexe-07 p. 5 | non_conformite | partial | — | Prescription de zonage |
| A07.R0018 | Retrait des protections | annexe-07 p. 5 | non_conformite | not_evaluable | — | Après événement / avenant |
| A07.R0019 | Prescriptions d'exécution jointes au PSG | annexe-07 p. 7 | non_conformite | partial | AMB-22 (DATA) | Zonage + stations / tableaux hors corpus |
| A07.R0020 | Nids occupés : périodes et rayons d'interdiction | annexe-07 p. 7 | non_conformite | not_evaluable | AMB-23 (RESOLVED) | Prescription d'exécution de chantier |
| A07.R0021 | Blaireautières | annexe-07 p. 7 | non_conformite | not_evaluable | AMB-23 (RESOLVED) | Prescription d'exécution de chantier |
| A07.R0022 | Export de souches, bois mort et petits bois interdit | annexe-07 p. 7 | non_conformite | not_evaluable | — | Prescription d'exécution de chantier |
| A07.R0023 | Horaires d'exploitation | annexe-07 p. 7 | non_conformite | not_evaluable | — | Prescription d'exécution de chantier |
| A07.R0024 | Période d'entretien des fossés | annexe-07 p. 7 | non_conformite | not_evaluable | — | Prescription d'exécution de chantier |
| A07.R0025 | Kit de franchissement | annexe-07 p. 7 | non_conformite | not_evaluable | — | Prescription d'exécution de chantier |
| A07.R0026 | Huiles biodégradables | annexe-07 p. 7 | non_conformite | not_evaluable | — | Prescription d'exécution de chantier |
| A07.R0027 | Produits phytosanitaires | annexe-07 p. 7 | autorisation_requise | not_evaluable | — | Prescription d'exécution de chantier |
| A07.R0028 | Miradors et lignes de tir | annexe-07 p. 7 | autorisation_requise | partial | AMB-23 (RESOLVED) | Prescription de zonage |
| A07.R0029 | Dessertes lourdes : autorisation du directeur | annexe-07 p. 2 | autorisation_requise | partial | — | Prescription de zonage |
| A07.R0030 | Coupes d'urgence au-delà des seuils | annexe-07 p. 2 | autorisation_requise | not_evaluable | — | Après événement / avenant |
| A07.R0031 | Avenants et coupes dérogatoires | annexe-07 p. 5 | non_conformite | not_evaluable | — | Après événement / avenant |
| A07.R0032 | Vestiges archéologiques : typologie à établir | annexe-07 p. 7 | autorisation_requise | not_evaluable | AMB-23 (RESOLVED) | Prescription de zonage |

## 6. Index transversal des dépendances

Un candidat peut figurer dans plusieurs listes. Les listes sont calculées depuis l'inventaire (champs
`ambiguity_refs`, `species_groups`, `evaluation`) et le classement ci-dessus.

Définitions :

- **BLOCKED** : ne peut pas progresser sans un apport extérieur au dépôt — réponse du CNPF, groupe d'essences ou nomenclature validée, référentiel des zonages, source juridique, source ou donnée absente — ou marqué BLOCKED par décision (AMB-11 : R0319, R0324, R0330, R0331, R0332). R0141 n'y figure pas (différée volontairement).
- **Ouverts sans blocage extérieur identifié** : progressent par une décision humaine interne ou par une brique future de l'application. Les candidats « statut à établir » dépendent désormais de Q1 (rattachements du § 7 appliqués) et figurent donc parmi les BLOCKED.

- **BLOCKED** — 131 : R0102, R0115, R0123, R0124, R0145, R0155, R0156, R0157, R0158, R0202, R0203, R0204, R0205, R0209, R0210, R0211, R0302, R0305, R0311, R0312, R0313, R0315, R0317, R0319, R0321, R0322, R0320, R0324, R0327, R0328, R0330, R0331, R0332, R0342, R0343, R0347, R0348, R0351, R0361, R0362, R0363, R0364, R0365, R0366, R0369, R0370, R0371, R0372 ; + 83 candidats des annexes vertes (tous)
- **Ouverts sans blocage extérieur identifié** — 10 : R0106 (Déjà couverte), R0146 (Renvoyée au suivi annuel), R0161 (Renvoyée au suivi annuel), R0206 (Renvoyée à 5D-D), R0207 (Renvoyée à 5D-D), R0208 (Appréciation humaine), R0377 (Appréciation humaine), R0378 (Appréciation humaine), R0379 (Appréciation humaine), R0380 (Appréciation humaine)

- **Dépendantes d'une réponse du CNPF (question ouverte Q1–Q20)** — 69 : R0102, R0123, R0145, R0155, R0156, R0157, R0158, R0202, R0203, R0204, R0205, R0211, R0302, R0305, R0311, R0312, R0313, R0315, R0317, R0319, R0321, R0322, R0320, R0324, R0327, R0328, R0330, R0331, R0332, R0342, R0343, R0347, R0348, R0351, R0361, R0362, R0363, R0364, R0365, R0366, R0369, R0370, R0371, R0372 ; + 25 candidats des annexes vertes
- **Dépendantes des groupes d'essences / de la nomenclature** — 19 : R0102, R0209, R0210, R0302, R0311, R0312, R0313, R0347, R0370, A03.R0015, A03.R0016, A03.R0017, A04.R0015, A04.R0016, A04.R0017, A05.R0015, A05.R0016, A05.R0017, A07.R0011
- **Dépendantes des zonages (référentiel absent)** — 86 : R0124, R0141, R0362 ; + 83 candidats des annexes vertes
- **Dépendantes d'une source juridique (entrée en vigueur, AMB-15)** — 26 : A04.R0010, A04.R0011, A04.R0012, A04.R0013, A04.R0014, A04.R0015, A04.R0016, A04.R0017, A04.R0018, A04.R0019, A04.R0020, A04.R0031, A04.R0035, A05.R0010, A05.R0011, A05.R0012, A05.R0013, A05.R0014, A05.R0015, A05.R0016, A05.R0017, A05.R0018, A05.R0019, A05.R0020, A05.R0031, A05.R0035
- **Évaluation humaine (champ « evaluation » de l'inventaire)** — 35 : R0141, R0145, R0208, R0210, R0317, R0319, R0322, R0324, R0330, R0331, R0332, R0364, R0366, R0369, R0371, R0377, R0378, R0379, R0380, A03.R0010, A03.R0013, A03.R0019, A03.R0020, A03.R0036, A04.R0010, A04.R0013, A04.R0019, A04.R0020, A05.R0010, A05.R0013, A05.R0019, A05.R0020, A06.R0002, A06.R0004, A07.R0007

- **Renvoyées au suivi annuel** — 6 : R0146, R0161, A03.R0003, A07.R0018, A07.R0030, A07.R0031 ; plus 8 prescriptions
  d'exécution de chantier pour le futur outil terrain : A07.R0020 à A07.R0027.
- **Renvoyées à 5D-D (diagnostic des peuplements)** — 2 au premier rang : R0206, R0207 (matrice, typologie des
  peuplements). Au second rang, une fois leur ambiguïté levée, R0156, R0157, R0158, R0202, R0203, R0204 (classes
  ruiné / améliorable / pauvre selon G) et R0320 (accroissement) exigeront aussi le diagnostic des peuplements et un
  G/ha calculable (aujourd'hui NOT_COMPUTABLE sur les Combes, 4C).
- **Recommandations qui ne doivent pas entrer dans le corpus réglementaire actuel** :
  - candidats : R0319, R0324, R0330, R0331, R0332 (pictogramme « ! ») et R0365 (valeur = maximum « recommandé » de
    la figure 24) ;
  - parties déjà exclues de l'inventaire (non candidates) : partie I hors définitions ; « Situation » et
    « Recommandations » de la partie II ; figures 20, 21, 25 ; colonne « Recommandé » de la figure 24 ; § 3.1 à 3.3
    de la partie III ; descriptions, exemples et points d'attention des fiches ; pages « Recommandations » des
    annexes vertes 3 à 7 ;
  - le schéma actuel l'interdit déjà : la famille `regulatory` n'admet que `obligation`, `prohibition`,
    `conformity_condition` (contrainte `rule_version_force_family`, 0016). Leur représentation éventuelle relève du
    modèle de 5D-A (famille technique distincte, non contraignante), jamais d'un élargissement de `regulatory`.
- **Transcrivable mais volontairement différée** — 1 : R0141 (§ 3).

## 7. Lecture visuelle et rattachements AMB (validés et appliqués le 2026-10-05)

Lecture visuelle faite le 2026-10-05 sur le SRGS verrouillé (`evidence/visual-checks-5c-cloture/`, empreintes et
constats). Principe : **aucune ambiguïté n'est créée pour ranger une règle** ; on ne propose un rattachement que si
la question posée par une fiche AMB existante est exactement celle que soulève le candidat.

**Rectification préalable.** Dans l'analyse orale précédente, R0361 à R0366 étaient dits « dans un paragraphe « ! » ».
C'est faux : la p. 96 et la p. 97 portent des puces « \| », pas le pictogramme « ! » rond et coloré défini p. 74.
Ces candidats ne sont donc **pas** des recommandations par pictogramme ; leur question est leur emplacement.

Fiches AMB existantes concernées :

- **AMB-01** — « Force des formulations impératives hors des encadrés « Limites » » (PARTIALLY_RESOLVED, Q1). Règle de
  traitement : « un impératif linguistique hors de ces blocs [« Limites », « Règles à respecter »] ne devient jamais
  une règle ». Elle couvre déjà, au niveau des fiches, P-SRGS-078 (fiche 2.4, « NB2 ») et P-SRGS-101 (fiche 7.0,
  « Compléments techniques »).
- **AMB-11** — « Statut des blocs « Travaux et coupes indispensables » des fiches » (PARTIALLY_RESOLVED, Q1).

| Candidat | Passage | Contexte vérifié | Rattachement | Justification |
| --- | --- | --- | --- | --- |
| R0205 | P-SRGS-006, p. 43 | partie I, texte courant ; « La description des peuplements doit être affinée… » | **AMB-01** | impératif hors encadré « Limites » et hors « Règles à respecter » ; même question que les phrases de la partie II déjà rattachées |
| R0211 | P-SRGS-112, p. 107 | partie III, § 5.2 intitulé « Points d'attention », texte courant ; « … est demandée en annexe des documents de gestion » | **AMB-01** | même question ; à noter dans la fiche : le titre « Points d'attention » croise la légende p. 74 (qui vise les pictogrammes des fiches) ; aucune conclusion tirée |
| R0363 | P-SRGS-098, p. 96 | fiche 7.0, colonne « Description simplifiée, nature des interventions, critères de distinction », puce « \| » | **AMB-01** | fiche 7.0 sans cadre « Règles à respecter » ; la colonne « Description » est exclue de l'inventaire en général ; précédent P-SRGS-101 (même fiche) |
| R0364 | P-SRGS-099, p. 96 | idem | **AMB-01** | idem |
| R0365 | P-SRGS-103, p. 96 | idem, ligne « Vieillissement » | **AMB-01** | idem ; en plus, sa valeur est la fourchette « recommandée » de la figure 24 (reste classée « dépend d'une valeur recommandée ») |
| R0366 | P-SRGS-100, p. 96 | idem, rubrique « Dans tous les cas » | **AMB-01** | idem ; c'est un pouvoir d'opposition du Conseil, pas une obligation du rédacteur |
| R0372 | P-SRGS-107, p. 100 | fiche 9.0, colonne « Description simplifiée… » ; « L'expérimentation devra être encadrée par un organisme de recherche » | **AMB-01** | même question ; la fiche 9.0 n'a pas de cadre « Règles à respecter » |
| R0371 | P-SRGS-106, p. 100 | fiche 8.2, bloc « Travaux et coupes indispensables », sans « ! » ni « Règles à respecter » | **AMB-11** | c'est exactement l'objet d'AMB-11 (même situation que R0369, fiche 8.1) |

Décision de l'utilisateur (2026-10-05) : rattachements validés tels que proposés. **R0365** est rattachée à AMB-01 mais
reste **principalement** classée « dépend d'une valeur recommandée » : AMB-01 ne remplace pas ce motif.

Application (micro-révision d'inventaire tracée dans `meta.revisions`) :

- passages ajoutés aux fiches AMB-01 (P-SRGS-006, 098, 099, 100, 103, 107, 112) et AMB-11 (P-SRGS-106) ; références
  AMB ajoutées aux 8 candidats et à leurs passages ; niveau d'ambiguïté de P-SRGS-099 porté de « none » à « low »
  (passage désormais rattaché à une fiche) ;
- **aucune** force normative, **aucun** effet, aucune classe d'évaluation, aucun statut, aucun identifiant modifiés ;
  aucune règle transcrite touchée ; aucune ambiguïté créée ;
- `inventory_5c.py render` : registre, inventaire et ambiguïtés régénérés ; contrôle de l'inventaire inchangé
  (863 / 0 / 0 / 28) ;
- Q1 au CNPF élargie (`5C_QUESTIONS_CNPF_RESTANTES.md`) à la colonne « Description » des fiches 7.0 et 9.0, au bloc
  « Travaux et coupes indispensables » de la fiche 8.2 et au texte courant des p. 43 et 107 ;
- `run-5c` rejoué en local (§ 9), puis sous Docker le 2026-10-05 (enchaîné par `run-5da`) : PASS, empreintes figées 12/12.

Observation sans suite : la p. 100 contient aussi « Indiquer dans le document de gestion, que les pré-bois doivent
avoir un objectif sylvicole affirmé » (fiche 8.2, colonne « Description »). Elle n'est pas inventoriée, conformément à
l'exclusion générale des descriptions de fiches. Aucun candidat n'est créé.

## 8. Règles gelées pouvant demander plus tard une nouvelle version

Inchangé depuis `5C_REPRISE_APRES_RECHERCHE.md` § 5 : R0151–R0153 (Q3, Q4), R0316 (atomisation, AMB-31), R0353 et
R0359 (Q19), R0357 (Q20), règles « V ou G » de T2a / T2b (Q16). **Une version gelée n'est jamais modifiée** : toute
évolution passera par une nouvelle version ou un identifiant ≥ R0381.

## 9. Contrôle final de cohérence (2026-10-05)

| Contrôle | Résultat |
| --- | --- |
| Inventaire = transcrits + non transcrits | 183 = 41 + 142 ; ensembles disjoints ; union = inventaire |
| Non transcrits = 59 (corps) + 83 (annexes) ; chaque candidat a une classe principale | oui (59 + 83) |
| Les 41 identifiants transcrits existent dans l'inventaire ; aucun en double entre lots | oui (T1 9, T2a 12, T2b 8, T2c 12) |
| Les 25 exclusions motivées des manifestes sont parmi les 142 non transcrits | oui |
| `inventory_5c.py check` sur les fichiers verrouillés, après rattachements | 863 PASS / 0 FAIL / 0 BLOCKED / 28 INFO (identique au passage Docker T2c) ; auto-contrôle 14/14 |
| `run-5c` local après rattachements (cloud, PostgreSQL 16 + PostGIS 3.4.2) | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, 0 BLOCKED, 0 INFO ; empreintes figées 12/12 ; sémantique 360/360 ; auto-contrôles 14/14, 25/25, 19/19, 16/16, 21/21 ; rejoué sous Docker le 2026-10-05 (via `run-5da`) : mêmes verdicts, empreintes figées 12/12 |
| Sorties T1 / T2a / T2b / T2c après rattachements | `hash-ts*.jsonl`, `*-resolved.json`, `counts-t2c.txt` identiques au passage Docker T2c ; `*-load.sql` et `*-hash-input.json` identiques au passage local précédent |
| Identifiants : R0375 / R0376 `never_assigned` ; prochain libre R0381 | oui (`fr-bfc-srgs-2023.ids.json`) |
| Manifestes, cas, empreintes figées T1 / T2a / T2b, sorties `results/5c` | non modifiés (comparaison SHA-256 avec le dossier validé) ; `t2c.hashes.json` ajouté |
| Empreintes T2c Docker = dernier passage local | oui (`hash-ts-t2c.jsonl`, `t2c-resolved.json`) ; figées dans `t2c.hashes.json` |
| Preuves Docker T2c | quatre journaux vérifiés (01 : base 502, 0 FAIL, 21/21, 18/18, 7/7, 26/26, 4/4 ; 02 : 5B 290/290, 2 BLOCKED, 20 INFO ; 03 : 5C PASS, C21 PASS ×4) ; `SHA256SUMS.txt` créé |
| `STATUS.md.bak`, `5C_RAPPORT_T2C.md.bak` | différences avec les versions finales relues : seuls les passages « en attente du passage Docker » remplacés par les résultats Docker ; fichiers retirés |

Le `SHA256SUMS.txt` de T2c est créé le 2026-10-05 sur les fichiers reçus : il atteste leur intégrité **à partir de
cette date**, pas avant.

## 10. Suite

5D-A — Corpus de références techniques CNPF : plan dans `5D_A_PLAN_REFERENCES_CNPF.md` ; 5D-A1 / 5D-A2 clôturés
le 2026-10-05 (`5D_A_CLOTURE.md`).
5C reste rouvrable par lot ou par nouvelle version quand un levier se lève (réponses du CNPF, référentiel d'essences,
référentiel des zonages, couche de contraintes, diagnostic des peuplements).
