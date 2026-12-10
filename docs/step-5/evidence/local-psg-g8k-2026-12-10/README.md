# Preuves locales PSG-G8k (2026-12-10) — exécution locale, PAS une validation Docker

## Validation par le propriétaire

Message du propriétaire du 2026-12-10 à 22:34 (heure de Paris) : « et ok dans l'ensemble ça a l'air bien », en réponse à la
demande de relecture du document `Regles_SRGS_travaux_a_valider.docx` (« répondre « ok », ou corriger une règle par son
numéro » ; trois points à trancher par oui ou non, recommandation « oui »). Lu par l'assistant comme l'accord demandé et comme
oui aux trois points ; lecture annoncée au propriétaire à 22:39. Appliqué par `validate.py` (hors dépôt), avec contrôles :

- les 18 règles candidates (13 de travaux, fiches 2.1, 3.1, 6.2, 6.5 et 7.0) et les renvois entre fiches passent au statut
  `validated` (`validated_by`, `validated_at`, `validation_ref`) ; valeurs inchangées ;
- SRGS-G02 : note « sauf cas particulier argumenté » (p. 74) ; fiches 2.2 et 3.3 ajoutées ; fiche 1.2 : alerte « si le
  reboisement change d'essence » ; seuil (10 m²/ha) inchangé ;
- matrice : avis « possible, à argumenter » de la moindre intervention confirmé ;
- trace dans `corrections` (question, réponse, lecture). `regles-statuts.txt` : 39 règles validées sur 39.

## Dernière coupe : borne et « jamais »

Réponse du propriétaire (22:39) : « La dernière gestion forestière qui avait été faite sur cette forêt date de 2015 » ; le PSG
précédent, achevé alors, n'est pas disponible. La colonne « Année de la dernière coupe » accepte maintenant « 2015 au plus
tard » (ou « ≤ 2015 ») et « jamais » (`last_cut` dans `propositions.py`) :
- borne : fenêtre calculée depuis la borne, marquée « au plus tard » ; pas de contrôle de rotation minimale depuis une borne ;
- « jamais » : NON_EVALUABLE avec motif (la 1re intervention se date d'après le stade du peuplement, non relevé) ;
- texte illisible : NON_EVALUABLE avec le texte saisi.
Libellés du tableau : « déjà possible » (rotation minimale atteinte avant le début du PSG) et « en retard » (rotation maximale
dépassée), au lieu de « en retard » dans les deux cas.

Fiche v9 (hors git, `data/combes/psg-2026-12-10/fiche_v9.py`, sha256 du fichier produit 0d35d591988f…) : seule cette colonne
change (et les observations des lignes concernées) : « jamais » pour 8 jeunes peuplements dont le PSG existant 2026-2045
programme la 1re éclaircie (3-T5, 3-T6, 4-T4, 5-T8, 5-T9, 6-T8, 7-T1, 8-T8) ; « 2015 au plus tard » pour 12 unités ; 2-T7 (2015)
et 7-T3 (2000) inchangés ; friches vides. Le PSG existant (p. 7) date aussi une coupe rase en 2017 (parcelle 4) et en 2019
(parcelle 5) : écart avec la réponse du propriétaire noté en observation, sans effet sur le calcul (unités en « jamais »).

## Résultats

- `unit-tests.txt` : 38/38 (PG37, PG38 nouveaux).
- `combes-v8-*` : fiche v8, règles validées ; `combes-v8-diff-validation.txt` (par rapport à G8j) : travaux appliqués
  (rappels 9, visites 4, renouvellement 1, alertes 9), suites d'opérations pour 9-T11 et 9-T13, note 6-T13 (4,4 %).
- `combes-v9-*` : fiche v9 ; propositions 8 → 58, non évaluables 28 → 17 ; une seule coupe « en retard » (7-T3, dernière
  coupe 2000) ; `combes-v9-diff-derniere-coupe.txt` (lignes d'empreinte de la fiche retirées). Brouillons conformes (PSG-G1).
