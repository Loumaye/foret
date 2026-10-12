# Étape 5C — Reprise des candidats après la recherche sur sources officielles

Date : 2026-10-05. **Document d'analyse : rien n'est modifié.**

- Les versions gelées T1 / T2a / T2b sont inchangées.
- Aucune règle n'est ACTIVE.
- Aucun identifiant n'est créé ; le prochain identifiant éventuel sera ≥ R0381.
- R0375 et R0376 restent never_assigned.

Référence : `5C_RECHERCHE_AMBIGUITES_SOURCES_OFFICIELLES.md`.

## 1. Désormais déblocables sur source officielle

**Aucun candidat n'est intégralement déblocable.**

Les sources lèvent des **éléments** ponctuels, repris dans les catégories 2 et 4 :

- 25 % du volume pour les fiches 1.3 et 3.1 ;
- délai minimal de 4 ans entre tranches ;
- exemption de plein droit pour les aires de protection forte ;
- effet `avis_defavorable_instructeur` conforme au texte (AMB-02).

Aucun de ces éléments ne suffit à rendre un candidat transcriptible tel quel. Chacun bute encore sur une ambiguïté
ouverte, une donnée manquante ou un besoin d'atomisation.

## 2. Sémantiquement clarifiés, mais à atomiser ou à reverser dans une nouvelle version

| Candidat | Clarification sourcée | Ce qui reste à faire |
| --- | --- | --- |
| R0319 (fiche 1.4) | dans un paragraphe « ! » : **recommandation** (SRGS p. 74) | ne jamais en faire une limite exécutable ; reclassement éventuel (force, effet) par décision humaine, dans une nouvelle version d'inventaire |
| R0324 (fiche 2.1) | idem | idem |
| R0330 (fiche 4.1) | idem | idem |
| R0331 (fiche 4.2) | idem | idem |
| R0332 (fiche 5.2) | idem | idem |
| R0155 | tranche contiguë seulement après installation, délai minimal de 4 ans (§ 7.3) | cumul des coupes contiguës hors Parc national (Q4) ; contiguïté et dates = données (catégorie 4) |
| R0321 (fiche 3.1) | plafond de prélèvement = 25 % du **volume** ; fourchette de rotation = limite (p. 74) | composite (rotation + prélèvement en volume + « en évitant de dépasser 5 m²/ha ») : atomisation future en identifiants ≥ R0381 ; statut des 5 m²/ha ouvert (Q10) |
| R0348 (fiche 4.3.1) | fourchettes 40-55 % de G et rotation du taillis = limites (p. 74) ; « couvert voisin de 30 % » = **alternative** (« ou ») au capital de 5 à 13 m²/ha | atomisation : prélèvement, capital ou couvert en alternative, rotation du taillis, plan de balivage (humain) ; « voisin de » ouvert (Q9) |
| R0361 (fiche 7.0) | base de calcul liée à la forêt (fiche 7.0 ; réponse DRAAF), jamais la surface cadastrale totale | dénominateur exact (Q15) ; placement dans les « Compléments techniques » (AMB-01) ; non-intervention imposée par la station (Q15) |

## 3. Toujours bloqués

| Candidat | Ambiguïtés | Motif |
| --- | --- | --- |
| R0305 | AMB-12, AMB-29 | base V ou G (Q16) ; « moduler / station & essences » |
| R0315 | AMB-13 | mixtes de la fiche 1.3 (Q10) ; dépend aussi de l'accroissement (donnée) |
| R0317 | AMB-31 | nature de la dérogation (Q18) ; jamais d'`exception_of` vers la R0316 actuelle, composite |
| R0322 | AMB-31 | idem ; jamais vers la R0321 actuelle |
| R0328 | AMB-06, AMB-11 | phrase hors « ! » et hors « RÈGLES » (Q1) ; bornes 5 / 10 (Q5) |
| R0342 | AMB-29, AMB-30 | portée « futaie et taillis » (Q17) ; reste non transcrite |
| R0343 | AMB-29, AMB-30 | idem ; seule la lettre « 50 % dans le taillis » est établie |
| R0351 | AMB-12, AMB-29 | statut de la valeur unique 25 % (Q9) ; V ou G (Q16) |
| R0369 | AMB-11 | fiche 8.1 sans « ! » ni « RÈGLES » (Q1) |

## 4. Dépendant d'une donnée ou d'un référentiel

| Candidat | Donnée ou référentiel |
| --- | --- |
| R0155 | contiguïté géométrique et dates des tranches (manuelles ; inconnues → NOT_EVALUABLE) |
| R0320 | accroissement mesuré et G du peuplement ; les valeurs de la fiche 3.1 incluent explicitement les mixtes, AMB-13 ne les bloque donc pas |
| R0347 | groupe « essences nobles », non défini par le glossaire (AMB-10, Q8) : référentiel d'essences, groupe BLOCKED |
| R0362 | zonage « aire de protection forte » ou existence d'une convention (AMB-19) ; l'exemption elle-même est textuelle |
| R0370 | groupes de la fiche 8.1 (AMB-10) **et** statut de l'emplacement (AMB-11, Q1) |

## 5. Règles gelées (T1 / T2a / T2b) qui pourraient demander plus tard une NOUVELLE VERSION

**La version gelée n'est jamais modifiée.** Toute évolution passera par une nouvelle version, ou par un nouvel
identifiant ≥ R0381 si le métier change.

| Règle | Lot | Déclencheur éventuel |
| --- | --- | --- |
| R0151, R0152, R0153 | T1 | réponse du CNPF sur les bornes 10 % et 30 % et sur la méthode de mesure de la pente (Q3) ; « d'un seul tenant » (Q4) |
| R0154 | T1 | aucune pour l'instant (procédure argumentée devant le Conseil : conforme au § 7.3) |
| R0316 | T2a | atomisation rotation / prélèvement, préalable obligatoire à tout lien avec R0317 (AMB-31) |
| R0353, R0359 | T2b | réponse sur « avec cloisonnements » (Q19) : la qualification manuelle pourrait devenir une condition objective |
| R0357 | T2b | réponse sur l'italique et sur « selon l'essence » (Q20) ; texte d'ambiguïté corrigé (micro-correction 1), version gelée inchangée |
| Règles T2a / T2b en « V ou G » (R0304, R0306, R0307, R0308, R0373, R0374, R0353, R0359…) | T2a / T2b | réponse sur la base de calcul (Q16) ; la variable manuelle de base (D1) reste le comportement actuel |

## 6. Points d'architecture (non mis en œuvre)

- **AMB-30 confirmée plus tard.**
  - Ne pas coder R0342 / R0343 directement.
  - Préparer une atomisation en nouveaux identifiants ≥ R0381 : prélèvement de la futaie ; prélèvement du taillis ;
    rotation 6 à 15 ans ; exception « première intervention avec ouverture de cloisonnement » visant **seulement** le
    taillis.
  - R0375 et R0376 restent inutilisés.
- **AMB-31 confirmée plus tard.**
  - Ne pas relier R0317 à la R0316 actuelle, ni R0322 à la R0321 actuelle, tant qu'elles combinent rotation et
    prélèvement.
  - Il faut d'abord une atomisation et une nouvelle version, pour qu'une exception de rotation ne neutralise jamais une
    violation du prélèvement.
- **Candidats « ! » (R0319, R0324, R0330 à R0332).** Leur reclassement en recommandation se fera, s'il est décidé, par
  une nouvelle révision d'inventaire. Le marquage BLOCKED actuel reste prudent et cohérent avec la source.
