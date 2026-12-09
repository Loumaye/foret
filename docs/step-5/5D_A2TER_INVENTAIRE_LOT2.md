# 5D-A2 ter — Inventaire documentaire des guides CNPF, lot 2 : feuillus précieux, pin sylvestre, pins noirs

Date : 2026-12-09. **Statut : commité (`de67902`) ; contrôles locaux PASS dans le conteneur (run-5da, run-5b, run-4d, voir
`evidence/local-5da-a2ter-lot2-2026-12-09/`) ; validé sous Docker par François le 2026-12-09 (run-5da, run-5b ;
`evidence/docker-5da-a2ter-lot2-2026-12-09/`).**

## 1. Décision et point de départ

- Suite de la demande de François du 2026-12-09 (inventorier les 15 autres guides CNPF, guide par guide, une campagne
  Docker par lot). Le lot 1 (cèdre, chêne rouge, châtaignier) est validé sous Docker et fusionné sur `main` (`53cfd92`).
- Lot 2 = feuillus précieux (10 p.), pin sylvestre (10 p.), pin laricio et pin noir (8 p.). Fichiers verrouillés et
  validés sous Docker le 2026-12-08 (5D-A1 bis, étape A).
- Méthode : celle du lot 1 (relevés par itinéraire, page, ligne et colonne, extrait exact ≤ 300 caractères vérifié dans
  son cadre, classe, valeurs écrites, dimensions, pictogramme, force telle qu'écrite, répétitions, ambiguïtés).

## 2. Choix de conduite (pris par l'assistant, réversibles, signalés ici)

1. **Un fichier d'inventaire par guide**, codes document `FP` (feuillus précieux), `PS` (pin sylvestre), `PN` (pin
   laricio et pin noir). Vocabulaire hérité de l'inventaire 5D-A2, jamais redéfini.
2. **Ambiguïtés** : codes existants réutilisés (DA-01, DA-02, DA-07, DA-08, DA-10, DA-11, DA-35) ; DA-35 (contextes A / B
   sans critère mesurable) est étendu aux feuillus précieux (« stations riches » / « stations « moyennes » ») et aux pins
   noirs (« milieux riches » / « milieux pauvres ») ; une nouvelle ambiguïté, **DA-42**.
3. **Feuillus précieux** : groupe d'essences sans nom scientifique écrit ; le taxon reste « Feuillus précieux ». La
   variante d'écriture « Feuilllus précieux » (p. 7) est déclarée par page.
4. **Texte invisible (nouveauté d'outillage)** : la p. 7 du guide pins noirs contient, sous l'illustration d'en-tête, un
   texte vectoriel minuscule (vignettes dupliquées d'autres fiches : pin sylvestre I12, chênes…), invisible à
   l'affichage mais présent dans le texte du PDF. Plutôt que de le recopier, l'itinéraire le **déclare** :
   `hidden_text_as_found: [[7, [189, 112, 365, 222]]]`. `inventory_5da.py` retire alors de toutes les vérifications les
   seuls mots de cette zone dont la plus petite dimension est inférieure à 5 points ; un mot de taille normale n'est
   jamais retiré. D03 échoue si la zone ne contient aucun mot minuscule ou contient un mot de taille normale.
   Deux altérations ajoutées à l'auto-contrôle : **M25** (zone posée sur du texte normal) et **M26** (zone vide), toutes
   deux attendues en échec D03 ; l'auto-contrôle passe donc de 24 à **26** altérations. Aucun autre contrôle modifié.

## 3. Interdits rappelés

Aucune règle, aucun seuil, aucune recommandation transcrits en base ; rien d'ACTIVE ni de validé ; aucune conversion
(t/ha, circonférence → diamètre…) ; aucun territoire rattaché au COG ; aucun itinéraire rattaché aux Combes ; aucune
ambiguïté résolue ; aucune validation sylvicole simulée. Extraits privés (dépôt non public), PDF hors Git (`data/`).

## 4. Résultat

| Guide | Pages | Itinéraires | Relevés | Valeurs chiffrées | Contrôles D01–D12 (local, mots extraits) |
| --- | ---: | --- | ---: | ---: | --- |
| Feuillus précieux (`FP`) | 10 | I1, I3, I9, I10, I12 | 229 | 140 | 12/12 PASS |
| Pin sylvestre (`PS`) | 10 | I1, I1M, I2, I2M, I12 | 220 | 142 | 12/12 PASS |
| Pin laricio et pin noir (`PN`) | 8 | I1, I1M, I2, I12 | 181 | 139 | 12/12 PASS |
| **Total** | **28** | **14** | **630** | **421** | |

Contrôles des inventaires du lot 1 relancés avec l'outil modifié : 12/12 PASS chacun (aucune zone déclarée, résultat
inchangé). Tests négatifs locaux de la zone invisible sur l'inventaire PN : zone retirée → D04 et D11 en échec ; zone
sur toute la page → D03 ; zone vide → D03 ; zone sur une page hors itinéraire → D03.

Documents de revue générés (ne pas modifier à la main) : `5D_A2TER_FEUILLUS_PRECIEUX_SYNTHESE.md`,
`5D_A2TER_FEUILLUS_PRECIEUX_REGISTRE.md`, `5D_A2TER_PIN_SYLVESTRE_SYNTHESE.md`, `5D_A2TER_PIN_SYLVESTRE_REGISTRE.md`,
`5D_A2TER_PINS_NOIRS_SYNTHESE.md`, `5D_A2TER_PINS_NOIRS_REGISTRE.md`. Aides de saisie conservées hors Git dans
`data/travail/g/`.

## 5. Ambiguïtés nouvelles ou étendues (aucune n'est résolue)

| Code | Guide | Objet |
| --- | --- | --- |
| DA-35 (étendue) | FP, PN | Contextes A / B définis par un seul qualificatif (« stations riches » / « moyennes » ; « milieux riches » / « pauvres »), sans critère mesurable |
| DA-42 | PN | I1 (p. 1-2) : densités imprimées entre les sous-lignes A et B ; relevées « A + B » sans trancher leur rattachement |

Particularités notées sans ambiguïté créée (dans la note du relevé) : PS I12 « 8 à 10 000/ha » (lecture 8 000 à
10 000 probable, non tranchée) ; PS I2M « nécessite un suivi très fin.. » ; PS I12 « boisements artificielles … peuvent
être envisagées » ; PN I1M repère « 80-110 » sans unité en p. 3, « 80-110 ans » en p. 4 ; PN I1 densité en « t/ha »
(p. 2, DA-11) contre « tiges/ha » (p. 1) ; PN I1M rotation 7 à 15 ans (zone méditerranéenne) contre 7 à 10 ans (I1) ;
PN I2 « gros gois et gois moyens » ; PN I1 « faciliter la l'installation » (texte du PDF) ; PN I2 rotation « 6
(décapitalisation) - 15 ans (capitalisation) » ; renvois à des fiches absentes du guide (« peuplement(s) mélangé(s) »,
« conversion en peuplement mixte ») ; pictogrammes doubles signalés « lecture incertaine » (DA-01).

## 6. Critères d'acceptation

- `inventory_5da.py check` sur chacun des trois guides : D01–D12 PASS dans le conteneur (poppler du runner) ;
- auto-contrôle de l'inventaire 5D-A2 : **26/26** (M25, M26 comprises) ; inventaires 5D-A2, hêtre et lot 1 : 12/12 ;
- non-régression : run-5c (empreintes figées 12/12), 5D-A1 10/10, run-5b 290/290, Combes 26/26, garde dendro ;
- Docker de François PASS (run-5da puis run-5b) avant toute fusion sur `main`.

## 7. Suite

Relecture par François des synthèses et des ambiguïtés DA-35 (extension) et DA-42. Lot 3 (robiniers, mélèze, épicéa
commun, noyers, pin d'Alep, sapin pectiné, épicéa de Sitka, peuplier, pin maritime) après la campagne Docker du lot 2.
