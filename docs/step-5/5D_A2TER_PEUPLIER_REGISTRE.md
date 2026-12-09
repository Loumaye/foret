# Étape 5D-A2 ter — Registre des relevés CNPF (peuplier)

Généré par `tooling/corpus/inventory_5da.py render` — ne pas modifier à la main. Document de revue : extraits exacts, privé.

## PE.I1 — Peuplier : en futaie régulière (France entière, p. 1-2)

| Clé | p. | Ligne | Colonne | Classe | Extrait | Valeurs | Dépend de | Picto | Force écrite | Répète | Ambiguïtés | Note |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `PE.I1.D.CTX.A` | 1 | en-tête | page | definition | Contexte A : Conditions productives. |  | station |  |  |  | DA-35 | Contexte A (sous-lignes « A » des valeurs). |
| `PE.I1.D.CTX.B` | 1 | en-tête | page | definition | Contexte […] B : Conditions moyennement productives. |  | station |  |  |  | DA-35 | Contexte B. Caractère de contrôle invisible entre « Contexte » et « B » dans le texte du PDF. |
| `PE.I1.D.CTX.C` | 1 | en-tête | page | definition | Contexte C : Conditions faiblement productives |  | station |  |  |  | DA-35 | Contexte C. |
| `PE.I1.D.CTX.COND` | 1 | en-tête | page | definition | Condition = station (climat) x cultivar x entretiens |  | station, climat, materiel_vegetal, vegetation_concurrente |  |  |  | DA-35 | Aucun critère mesurable. |
| `PE.I1.D.CTX.REF` | 1 | en-tête | page | contexte | Trouver des informations sur les cultivars de peuplier : www.peupliersdefrance.org |  | materiel_vegetal |  |  |  |  | Renvoi vers un site Internet, non consulté. |
| `PE.I1.D.OBJ.INS.1` | 1 | Objectifs | Installation | objectif | Plantation à densité finale, de 156 à 204 tiges/ha. | de 156 à 204 tiges/ha | densite, materiel_vegetal |  |  |  |  |  |
| `PE.I1.D.OBJ.INS.2` | 1 | Objectifs | Installation | objectif | Diversification des cultivars obligatoire, à partir de 3 ha. | à partir de 3 ha | materiel_vegetal, surface_unite |  | obligatoire |  |  |  |
| `PE.I1.D.OBJ.INS.3` | 1 | Objectifs | Installation | objectif | Début de la période de formation de la bille de pied. |  | qualite |  |  |  |  |  |
| `PE.I1.D.OBJ.INS.4` | 1 | Objectifs | Installation | repere_de_phase | Accroissement en circonférence inférieur à 5 cm/an (enracinement du plant). | inférieur à 5 cm/an | diametre_dg, regeneration |  |  |  |  | Circonférence, pas diamètre. |
| `PE.I1.D.OBJ.EDU.1` | 1 | Objectifs | Éducation | repere_de_phase | Période de croissance active, accroissement en circonférence entre 8 et 14 cm/an. | entre 8 et 14 cm/an | diametre_dg |  |  |  |  | Circonférence, pas diamètre. |
| `PE.I1.D.OBJ.EDU.2` | 1 | Objectifs | Éducation | objectif | Période de formation de la bille de pied. |  | qualite |  |  |  |  |  |
| `PE.I1.D.OBJ.EDU.3` | 1 | Objectifs | Éducation | repere_de_phase | Pas de volume bois d’œuvre. |  | volume, objectif |  |  |  |  |  |
| `PE.I1.D.OBJ.MAT.1` | 1 | Objectifs | Maturation | repere_de_phase | Ralentissement de la croissance en circonférence. |  | diametre_dg |  |  |  |  | Circonférence, pas diamètre. |
| `PE.I1.D.OBJ.MAT.2` | 1 | Objectifs | Maturation | repere_de_phase | Croissance maximale en volume bois d’œuvre. |  | volume, objectif |  |  |  |  |  |
| `PE.I1.D.OBJ.REC.1` | 1 | Objectifs | Récolte | repere_de_phase | Ralentissement fort de la croissance en circonférence, moins de 5 cm/an. | moins de 5 cm/an | diametre_dg |  |  |  |  | Circonférence, pas diamètre. |
| `PE.I1.D.OBJ.REC.2` | 1 | Objectifs | Récolte | repere_de_phase | Poursuite de la croissance en volume, mais de moins en moins rapide. |  | volume |  |  |  |  |  |
| `PE.I1.D.VAL.A.INS` | 1 | valeurs — A | Installation | repere_de_phase | De 0 à 2 ans. | De 0 à 2 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.A.EDU` | 1 | valeurs — A | Éducation | repere_de_phase | De 3 à 5 ans. | De 3 à 5 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.A.MAT` | 1 | valeurs — A | Maturation | repere_de_phase | De 6 à 15 ans. | De 6 à 15 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.A.REC` | 1 | valeurs — A | Récolte | repere_de_phase | À partir de 15 ans. | À partir de 15 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.B.INS` | 1 | valeurs — B | Installation | repere_de_phase | De 0 à 3 ans. | De 0 à 3 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.B.EDU` | 1 | valeurs — B | Éducation | repere_de_phase | De 4 à 6 ans. | De 4 à 6 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.B.MAT` | 1 | valeurs — B | Maturation | repere_de_phase | De 7 à 18 ans. | De 7 à 18 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.B.REC` | 1 | valeurs — B | Récolte | repere_de_phase | À partir de 18 ans. | À partir de 18 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.ABC.C1` | 1 | valeurs — A + B + C | Installation → Éducation | repere_de_phase | Circonférence à 1,30 m égale à 30 cm. | égale à 30 cm | diametre_dg |  |  |  | DA-02, DA-35, DA-43 | Circonférence, pas diamètre. Encadré dans la sous-ligne B. |
| `PE.I1.D.VAL.ABC.C2` | 1 | valeurs — A + B + C | Éducation → Maturation | repere_de_phase | Circonférence à 1,30 m égale à 60 cm. | égale à 60 cm | diametre_dg |  |  |  | DA-02, DA-35, DA-43 | Circonférence, pas diamètre. Encadré dans la sous-ligne B. |
| `PE.I1.D.VAL.ABC.C3` | 1 | valeurs — A + B + C | Maturation → Récolte | repere_de_phase | Circonférence à 1,30 m égale à 130 cm. | égale à 130 cm | diametre_dg |  |  |  | DA-02, DA-35, DA-43 | Circonférence, pas diamètre. Encadré dans la sous-ligne B. |
| `PE.I1.D.VAL.C.INS` | 1 | valeurs — C | Installation | repere_de_phase | De 0 à 5 ans. | De 0 à 5 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.C.EDU` | 1 | valeurs — C | Éducation | repere_de_phase | De 6 à 9 ans. | De 6 à 9 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.C.MAT` | 1 | valeurs — C | Maturation | repere_de_phase | De 10 à 22 ans. | De 10 à 22 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.VAL.C.REC` | 1 | valeurs — C | Récolte | repere_de_phase | À partir de 22 ans. | À partir de 22 ans | age |  |  |  | DA-02, DA-35 |  |
| `PE.I1.D.ENJ.INS.1` | 1 | Enjeux | Installation | attention_risque | La réussite de la première année de végétation conditionne la réussite de la plantation. |  | regeneration, vegetation_concurrente | hache |  |  | DA-01 |  |
| `PE.I1.D.ENJ.INS.2` | 1 | Enjeux | Installation | recommandation | Mettre les moyens nécessaires pour la réussite de la reprise des plants en année 1. |  | regeneration, materiel_vegetal | euro | nécessaires |  | DA-01 |  |
| `PE.I1.D.ENJ.EDU.1` | 1 | Enjeux | Éducation | recommandation | Réaliser les élagages au bon moment et éviter les retards en élagage. |  | qualite | hache |  |  | DA-01 | « bon moment » non défini. |
| `PE.I1.D.ENJ.EDU.2` | 1 | Enjeux | Éducation + Maturation | recommandation | Eviter les dépenses inutiles en adaptant des entretiens du sol aux besoins. |  | vegetation_concurrente, objectif | euro |  |  | DA-01 | Cellule commune Éducation et Maturation. |
| `PE.I1.D.ENJ.EDU.3` | 1 | Enjeux | Éducation + Maturation | recommandation | Limiter l’impact sur la flore et la faune par des entretiens du sol raisonnés. |  | milieu_paysage, vegetation_concurrente | oiseau |  |  | DA-01 | Cellule commune Éducation et Maturation. |
| `PE.I1.D.ENJ.REC.1` | 1 | Enjeux | Récolte | recommandation | Rechercher l’optimum économique en surveillant la diminution de croissance en circonférence. |  | objectif, diametre_dg | euro |  |  | DA-01 |  |
| `PE.I1.D.ENJ.REC.2` | 1 | Enjeux | Récolte | attention_risque | Intégrer les notions de risques (dont tempête) dans la décision d’exploiter. |  | climat, objectif | globe_thermometre |  |  | DA-01 | Pictogramme lu comme un globe, lecture incertaine. |
| `PE.I1.R.GES.INS.1` | 2 | Gestion | Installation | consigne_execution | Effectuer un nettoyage et une préparation du terrain avant plantation. |  | vegetation_concurrente, sol |  |  |  |  |  |
| `PE.I1.R.GES.INS.2` | 2 | Gestion | Installation | recommandation | Utiliser des plançons de préférence de catégories A2. |  | materiel_vegetal |  |  |  |  | Catégorie « A2 » de plançons non définie dans le guide. |
| `PE.I1.R.GES.INS.3` | 2 | Gestion | Installation | consigne_execution | Réaliser la plantation à 1 m de profondeur minimum, à la tarière ou à la pelleteuse. | à 1 m de profondeur minimum | materiel_vegetal, sol |  |  |  |  |  |
| `PE.I1.R.GES.INS.4` | 2 | Gestion | Installation | recommandation | Protéger contre les cervidés et les rongeurs. |  | pression_gibier |  |  |  |  |  |
| `PE.I1.R.GES.INS.5` | 2 | Gestion | Installation | consigne_execution | Réaliser les premières tailles de formation. |  | qualite |  |  |  |  |  |
| `PE.I1.R.GES.EDU.1` | 2 | Gestion | Éducation | consigne_execution | Réaliser des tailles de formation. |  | qualite |  |  |  |  |  |
| `PE.I1.R.GES.EDU.2` | 2 | Gestion | Éducation | consigne_execution | Procéder à l’élagage en été en 3 passages jusqu’à 7 m maximum. | en 3 passages jusqu’à 7 m maximum | qualite, saison |  |  |  |  |  |
| `PE.I1.R.GES.EDU.3` | 2 | Gestion | Éducation | recommandation | Réaliser des entretiens du sol à adapter en fonction du risque de stress hydrique au printemps et en été. |  | vegetation_concurrente, eau_hydromorphie, saison |  |  |  |  |  |
| `PE.I1.R.GES.MAT.1` | 2 | Gestion | Maturation | recommandation | Réaliser des entretiens du sol à adapter en fonction du risque de stress hydrique au printemps et en été. |  | vegetation_concurrente, eau_hydromorphie, saison |  |  | PE.I1.R.GES.EDU.3 |  |  |
| `PE.I1.R.GES.MAT.2` | 2 | Gestion | Maturation | methode | Surveiller annuellement le bon état général de la peupleraie. |  | etat_sanitaire |  |  |  |  |  |
| `PE.I1.R.GES.MAT.3` | 2 | Gestion | Maturation | methode | Suivre si possible la croissance par échantillonnage. |  | diametre_dg, volume |  |  |  |  |  |
| `PE.I1.R.GES.REC.1` | 2 | Gestion | Récolte | methode | Réaliser un diagnostic du site avant exploitation pour les choix futurs : poursuite en peuplier (choix des cultivars et entretiens) ou choix d’une autre essence. |  | essence, materiel_vegetal, station |  |  |  |  |  |
| `PE.I1.R.GES.REC.2` | 2 | Gestion | Récolte | methode | Effectuer une estimation de la valeur du lot et la préparation de la mise en vente (dont sortie et stockage des bois). |  | objectif, exploitation_desserte |  |  |  |  |  |
| `PE.I1.R.GES.REC.3` | 2 | Gestion | Récolte | consigne_execution | Récolter la totalité des arbres. |  | stade_structure |  |  |  |  |  |
| `PE.I1.R.VAL.C1` | 2 | valeurs | Installation → Éducation | repere_de_phase | Circonférence à 1,30 m égale à 30 cm. | égale à 30 cm | diametre_dg |  |  | PE.I1.D.VAL.ABC.C1 | DA-02, DA-43 | Circonférence, pas diamètre. |
| `PE.I1.R.VAL.C2` | 2 | valeurs | Éducation → Maturation | repere_de_phase | Circonférence à 1,30 m égale à 60 cm. | égale à 60 cm | diametre_dg |  |  | PE.I1.D.VAL.ABC.C2 | DA-02, DA-43 | Circonférence, pas diamètre. |
| `PE.I1.R.VAL.C3` | 2 | valeurs | Maturation → Récolte | repere_de_phase | Circonférence à 1,30 m égale à 130 cm. | égale à 130 cm | diametre_dg |  |  | PE.I1.D.VAL.ABC.C3 | DA-02, DA-43 | Circonférence, pas diamètre. |
| `PE.I1.R.ATT.INS.1` | 2 | Attentions particulières | Installation | methode | Contrôle de la qualité des plants livrés (rectitude, fraicheur, stockage, calibre…). |  | materiel_vegetal | hache |  |  | DA-01 |  |
| `PE.I1.R.ATT.INS.2` | 2 | Attentions particulières | Installation | consigne_execution | Contrôler la profondeur de plantation qui doit être de 1 m minimum. | de 1 m minimum | materiel_vegetal, sol |  | doit | PE.I1.R.GES.INS.3 |  |  |
| `PE.I1.R.ATT.INS.3` | 2 | Attentions particulières | Installation | consigne_execution | Le tassement du sol autour du plant doit être parfait. |  | sol, materiel_vegetal |  | doit |  |  |  |
| `PE.I1.R.ATT.INS.4` | 2 | Attentions particulières | Installation | consigne_execution | Les entretiens du sol doivent être réalisés en mai – juin, au moment de la plus forte croissance annuelle des arbres. | en mai – juin | vegetation_concurrente, saison |  | doivent |  |  |  |
| `PE.I1.R.ATT.INS.5` | 2 | Attentions particulières | Installation | attention_risque | Vigilance sanitaire surtout en année 1. |  | etat_sanitaire | danger |  |  | DA-01 |  |
| `PE.I1.R.ATT.INS.6` | 2 | Attentions particulières | Installation | rappel_reglementaire | Respect des réglementations et enjeux environnementaux et paysagers, réalisation des démarches nécessaires en cas de nouveau boisement. |  | milieu_paysage | oiseau | nécessaires |  | DA-01, DA-16 | Réglementations non citées. |
| `PE.I1.R.ATT.INS.7` | 2 | Attentions particulières | Installation | rappel_reglementaire | Respect des distances par rapport aux cours d’eau. |  | eau_hydromorphie |  |  |  | DA-16 | Distances non chiffrées. |
| `PE.I1.R.ATT.EDU.1` | 2 | Attentions particulières | Éducation | attention_risque | Les retards en taille et en élagage nuisent à l’objectif de production de bois de qualité. |  | qualite, objectif | hache |  |  | DA-01 |  |
| `PE.I1.R.ATT.EDU.2` | 2 | Attentions particulières | Éducation | recommandation | Penser au broyage des branches après élagage. |  | exploitation_desserte |  |  |  |  |  |
| `PE.I1.R.ATT.EDU.3` | 2 | Attentions particulières | Éducation + Maturation | consigne_execution | Les entretiens du sol, nécessaires en cas de risque de stress, doivent être fait en période de croissance (mai-juin). | (mai-juin) | vegetation_concurrente, eau_hydromorphie, saison | euro | doivent | PE.I1.R.ATT.INS.4 | DA-01 | Cellule commune Éducation et Maturation ; « fait » tel qu’écrit. |
| `PE.I1.R.ATT.EDU.4` | 2 | Attentions particulières | Éducation + Maturation | recommandation | Des entretiens du sol adaptés limitent leur impact sur la flore et la faune. |  | milieu_paysage, vegetation_concurrente | oiseau |  | PE.I1.D.ENJ.EDU.3 | DA-01 | Cellule commune Éducation et Maturation. |
| `PE.I1.R.ATT.EDU.5` | 2 | Attentions particulières | Éducation + Maturation | consigne_execution | Les entretiens de la végétation au sol doivent être réalisés en tenant compte des enjeux environnementaux. |  | vegetation_concurrente, milieu_paysage |  | doivent |  |  | Cellule commune Éducation et Maturation. |
| `PE.I1.R.ATT.REC.1` | 2 | Attentions particulières | Récolte | attention_risque | Les volumes de rémanents restant conditionnent les coût de nettoyage avant plantation. |  | exploitation_desserte, regeneration | euro |  |  | DA-01 | « les coût » tel qu’écrit. |
| `PE.I1.R.ATT.REC.2` | 2 | Attentions particulières | Récolte | recommandation | Réaliser le bilan économique de la production, avant de poursuivre en peuplier. |  | objectif, essence |  |  |  |  |  |
| `PE.I1.R.ATT.REC.3` | 2 | Attentions particulières | Récolte | recommandation | Récolter sans tarder une fois le diamètre d’exploitabilité atteint pour limiter l’exposition aux risques de tempêtes. |  | diametre_dg, climat | danger+globe_thermometre |  |  | DA-01, DA-08 | Pictogramme double, lecture incertaine ; diamètre d’exploitabilité non chiffré. |
| `PE.I1.R.ATT.REC.4` | 2 | Attentions particulières | Récolte | recommandation | Veiller au respect des sols, de la desserte, des voies d’eau et des ripisylves. |  | sol, exploitation_desserte, eau_hydromorphie, milieu_paysage | oiseau |  |  | DA-01 |  |
| `PE.I1.R.ATT.REC.5` | 2 | Attentions particulières | Récolte | consigne_execution | En zone inondable, broyage ou export des rémanents (BI). |  | eau_hydromorphie, exploitation_desserte |  |  |  |  | « (BI) » non expliqué dans le guide. |
