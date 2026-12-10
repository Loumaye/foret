# 5D-B0f — Herbacées : seconde lecture IA et candidats TAXREF (2026-12-10)

Statut : **TRAVAIL EN COURS — NON VALIDÉ BOTANIQUEMENT NI JURIDIQUEMENT.** Le module flore n'est pas terminé.
Aucune relecture humaine ; aucun rattachement `MATCHED` ; données hors Git (`data/flore/`, droits `RIGHTS_REVIEW_REQUIRED`).

## A. Périmètre

569 fiches d'herbacées de la *Flore forestière française*, tome 1 (scans de l'utilisateur, `Plante1` à `Plante24`,
folios impairs 1005 à 2335), déjà transcrites en première passe le 2026-12-08 (`data/flore/herbacees-premiere-passe/`).
Ce document ne reproduit aucune valeur des fiches : seulement des effectifs et des numéros d'enregistrement.

## B. Seconde lecture (AI_SECOND_PASS)

Méthode : relecture de chaque page sur image (tuiles de quatre pages ; pages photographiées en paysage relues après
rotation), comparée champ par champ à la première passe (cycle, type biologique, lumière, humus, eau, caractère
indicateur) ; grille 8 × 6 relue soit par mesure automatique concordante (204), soit visuellement (365).

| Contrôle | Concordant | Corrigé | Remarque seule | Première passe conservée |
|---|---|---|---|---|
| Textes (569), version 1 | 492 | 19 | 54 | 4 |
| Textes (569), version 2 (après vérification ciblée) | 472 | 42 | 52 | 3 |
| Grilles (569) | 563 | 6 | — | — |

- Textes corrigés : surtout des champs laissés vides ou tronqués en première passe alors qu'ils étaient lisibles
  (enregistrements 7, 18, 19, 21, 22, 155, 213, 214, 250, 372, 392, 398, 399, 408, 468, 486), une coquille (97) et
  deux mentions de stations chaudes omises (76, 568).
- Première passe conservée (20, 23, 28, 31) : la seconde lecture abrégeait ; la page donne raison à la première.
- Grilles corrigées : 0, 1, 76, 95, 413, 535 ; la fiche 76 (bloc décalé à l'impression) a été confirmée à fort
  grossissement, l'anomalie `SHADE_BLOCK_MISREGISTERED` est maintenue.
- Remarques sans correction : mentions de la page non reprises dans les champs (pionnière, dioïque, hémiparasite,
  plante sociale, optimum montagnard…), cycle non imprimé, deux coquilles probables de l'ouvrage gardées telles quelles.

### Vérification ciblée des mentions de station et de climat (10/12)

Les deux passes avaient parfois omis une ligne placée avant la ligne de lumière (« souvent en stations chaudes »,
« espèce thermophile », « stations à humidité atmosphérique élevée », « régions à hivers doux »…). Les 569 fiches ont
été relues sur une planche recadrée sur les données autécologiques ; les mentions d'altitude (« optimum à l'étage
montagnard ») sont hors champ, comme les « Nota » de bas de fiche.

| Résultat | Fiches |
|---|---|
| Mention relevée | 92 |
| déjà présente dans le champ lumière | 68 |
| ajoutée en tête du champ lumière (version 2) | 24 : 2, 4, 14, 19, 23, 29, 30, 32, 33, 48, 59, 68, 70, 73, 74, 84, 150, 152, 234, 519, 553, 555, 557, 567 |
| écartée (ligne de comportement régional, pas une mention de station) | 1 : 240 |

Les omissions se concentrent sur les 90 premières fiches ; au-delà, la première passe les avait presque toutes
reprises. Lectures incertaines signalées dans la note de la fiche : 338 (début de ligne coupé), 519 (ligne
« espèce bimodale » reprise telle quelle). La fiche 23 passe de « première passe conservée » à « corrigé ». Aucune
grille n'est modifiée. Ces ajouts restent une lecture IA (`UNREVIEWED`), sans valeur de règle.

Fichiers (hors Git) :
- version 1 : `data/flore/herbacees-seconde-passe/` (inchangée) ;
- version 2 : `data/flore/herbacees-seconde-passe-v2/` (`seconde-passe-textes.jsonl`, `seconde-passe-grilles.jsonl`,
  `ecarts.json`, `build_second.py`, `verification-stations-mentions.jsonl`, `SHA256SUMS.txt`) ; c'est la version à
  utiliser. La première passe est inchangée.

## C. Candidats TAXREF 18.0

Outil existant `data/flore/validation/5D_B0B_taxref_match.py`, non modifié (il ne produit jamais `MATCHED`).
Préalable : les fiches herbacées n'avaient pas de nom découpé (`parse_status = UNPARSED`), d'où 468 `NOT_FOUND` au
premier essai. Une découpe mécanique a été ajoutée (`data/travail/flore-taxref/derive_parsed.py`) : elle réutilise la
fonction de découpe de l'outil, ne réécrit jamais le nom écrit, marque `parse_status = PARTIAL` et traite « groupe »
comme un agrégat et « s.l. » comme *sensu lato*.

| Statut | Effectif |
|---|---|
| PENDING_REVIEW (candidat unique) | 562, dont 303 sans motif de vérification |
| AMBIGUOUS | 5 |
| NOT_FOUND | 2 (agrégats « groupe », absents de TAXREF comme concepts) |
| MATCHED | 0 |

Motifs de vérification les plus fréquents : rang infraspécifique (142), genre abrégé dans un synonyme (131), conflit de
synonyme (44), nom de la fiche synonyme dans TAXREF (39), rang différent (21), autorité discordante (20).

Fichiers (hors Git) : `data/flore/matches/taxref-18.0-herbacees/` (`fiches_nom_decoupe.jsonl`,
`herbacees_matches.jsonl`, `SHA256SUMS.txt`). Les appariements pilotes `taxref-18.0/` sont inchangés.

## D. Reste à faire

1. Revue humaine des candidats TAXREF (aucune n'est simulée), en commençant par les 7 AMBIGUOUS / NOT_FOUND.
2. Revue humaine des 569 fiches (statut `UNREVIEWED` partout), y compris les 24 mentions ajoutées.
3. Droits de l'ouvrage : usage personnel ; autorisations à demander avant toute diffusion.

Feuilles de revue préparées le 10/12 (hors Git, nouveau dossier `data/flore/revue-humaine-2026-12-10/`, aucune
décision prise, colonnes de décision vides) : `revue-taxref.csv` (569 fiches triées : 7 ambiguës ou introuvables,
259 avec motif de vérification, 303 sans motif) et `revue-seconde-lecture.csv` (97 fiches modifiées ou annotées par la
seconde lecture IA). Ouverture dans Excel, séparateur « ; ». Le module flore reste loin d'être terminé.
