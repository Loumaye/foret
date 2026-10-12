<!-- Fichier GÉNÉRÉ par tooling/corpus/inventory_5c.py render à partir de sources/corpus/inventory/fr-bfc-srgs-2023.5c.json. Ne pas modifier à la main. -->

# Étape 5C — Ambiguïtés, contradictions et points BLOCKED

Fiches ouvertes : contradictions, bornes, renvois, groupes ouverts, temporalité, territoire. Chaque fiche indique les lectures possibles et l'effet sur la transcription ; la décision revient à un humain.

34 fiches, toutes **ouvertes** : aucune n'est tranchée par l'outil ni par l'IA.

## AMB-01 — Force des formulations impératives hors des encadrés « Limites »

- **Nature** : statut normatif
- **Passages** : P-SRGS-008, P-SRGS-009, P-SRGS-010, P-SRGS-027, P-SRGS-029, P-SRGS-115, P-A06-002, P-A06-003, P-SRGS-078, P-SRGS-101, P-SRGS-006, P-SRGS-112, P-SRGS-098, P-SRGS-099, P-SRGS-103, P-SRGS-100, P-SRGS-107
- **Constat** : La partie II se structure en « situation », « recommandations applicables partout » et « limites » encadrées (p. 44). Des phrases des parties « situation » ou « recommandations » sont à l'impératif (« devra toujours être favorisée », « il convient de n'utiliser que », « proscrire », « une justification devra être présentée »). Les « points de vigilance » de l'annexe 6 sont aussi à l'impératif (« sont maintenus », « on veillera »).
- **Lectures possibles** :
  - seuls les encadrés « Limites » sont des règles d'agrément ; le reste est recommandation ou rappel
  - toute formulation impérative est une règle, quel que soit son emplacement
  - rappels de la loi (produits homologués) : règle de la loi, pas du SRGS, hors corpus
- **Effet sur la transcription** : Première passe : seuls les encadrés « Limites », les blocs « Règles à respecter » et les prescriptions d'annexes vertes sont transcrits ; les phrases impératives hors encadré sont inventoriées et exclues ; annexe 6 : transcrites mais marquées. Rattachés aussi (clôture 5C, décision de l'utilisateur du 2026-10-05, après lecture visuelle archivée dans `evidence/visual-checks-5c-cloture/`) : R0205 (partie I, p. 43), R0211 (partie III § 5.2 « Points d'attention », p. 107), R0363, R0364, R0365, R0366 (fiche 7.0, colonne « Description », p. 96), R0372 (fiche 9.0, colonne « Description », p. 100) ; aucune force, aucun effet, aucune classe d'évaluation modifiés ; pour R0365, le motif principal reste « dépend d'une valeur recommandée » (figure 24, colonne « Recommandé »).
- **Traitement dans le lot pilote T1 (sans trancher)** : T1 : seuls les encadrés « Limites » et les blocs « Règles à respecter » alimentent le lot exécutable ; un impératif linguistique hors de ces blocs ne devient jamais une règle.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-02 — Effet d'un dépassement : avis défavorable, pas refus automatique

- **Nature** : effet juridique
- **Passages** : P-SRGS-008, P-SRGS-050, P-SRGS-022
- **Constat** : Les limites déclenchent un avis défavorable de l'instructeur ; le Conseil de Centre décide et peut émettre un avis défavorable même sans dépassement. Un refus d'agrément « pourra » être prononcé (gibier).
- **Lectures possibles** :
  - résultat « NOT_SATISFIED » = proposition d'avis défavorable à soumettre, jamais « non conforme » au sens d'un refus
  - distinguer les effets (avis défavorable, refus possible, avis externe, autorisation)
- **Effet sur la transcription** : Le modèle 5A n'a pas de champ pour l'effet : proposition de colonne breach_effect (5C_MAPPING_MODELE.md, M1).
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-03 — Dérogation générale « en situation de crise grave et avérée »

- **Nature** : exception
- **Passages** : P-SRGS-035
- **Constat** : Phrase de la partie « Situation » des risques (p. 60) : ni définition de la crise, ni autorité de constat, ni règles visées.
- **Lectures possibles** :
  - dérogation à toutes les règles du SRGS
  - dérogation limitée au thème sanitaire
  - simple rappel du régime des coupes d'urgence
- **Effet sur la transcription** : Règle R0145 candidate sans lien d'exception posé ; évaluation humaine.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-04 — Coupes rases : classes de pente et bornes

- **Nature** : seuil
- **Passages** : P-SRGS-040, P-SRGS-041, P-SRGS-042, P-A03-018
- **Constat** : « forte pente (supérieure à 30 %) », « pente modérée (entre 10 % et 30 %) », « plafonnées à 10 ha ». Rien pour une pente < 10 % hors le plafond ; 30 % appartient-il à la classe modérée ? Pente de quoi (moyenne de la coupe, maximale) ? « d'un seul tenant » sur quelle base (plusieurs coupes contiguës la même année) ? Les annexes 3 à 5 reprennent « 10 ha dans les autres cas ».
- **Lectures possibles** :
  - pente < 10 % : seul le plafond de 10 ha
  - 30 % exactement : pente modérée (borne incluse)
  - pente moyenne de la surface coupée
- **Effet sur la transcription** : Paramètres posés tels qu'écrits (borne 30 exclusive pour la forte pente, 10–30 inclusif pour la modérée) ; à confirmer avant toute activation.
- **Traitement dans le lot pilote T1 (sans trancher)** : Décision provisoire de l'utilisateur pour T1 : « supérieure à 30 % » = > 30 % ; « entre 10 % et 30 % » transcrit tel qu'écrit, 30 % appartient à la classe modérée. Restent OUVERTS : borne 10 %, méthode de mesure de la pente (moyenne, maximum…), « d'un seul tenant ». Pente = variable manuelle qualifiée, jamais déduite d'un MNT ; inconnue → NOT_EVALUABLE.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-05 — Coupes rases par tranches et contiguïté

- **Nature** : surface / délai
- **Passages** : P-SRGS-044, P-A07-007
- **Constat** : « Pour les surfaces prévues en coupe rase supérieures aux seuils précédents » : surface totale sur la durée du DGD ou par coupe ? Délai de 4 ans compté depuis la coupe, la reconstitution ou les dégagements ? « non contiguës » : distance minimale ? Annexe 7 : contiguës « et rapprochées de 4 ans ou moins ».
- **Lectures possibles** :
  - seuils = plafonds par coupe ; total programmé au-delà = tranches
  - délai depuis le début de la coupe
- **Effet sur la transcription** : Évaluation partielle ; contiguïté = donnée géométrique ou déclarative.
- **Traitement dans le lot pilote T1 (sans trancher)** : T1 : aucune distance de contiguïté, aucun point de départ du délai inventé ; contiguïté et délai = données manuelles, inconnues → NOT_EVALUABLE ; règle en contrôle humain.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-06 — Seuils de capital (5 et 10 m²/ha) : bases et bornes divergentes

- **Nature** : contradiction
- **Passages** : P-SRGS-045, P-SRGS-046, P-SRGS-047, P-SRGS-051, P-SRGS-052, P-SRGS-053, P-SRGS-082
- **Constat** : p. 65 : « ruinés (G < 5m²/ha) », « Entre 5-10 m²/ha », « Au-delà de 10 m²/ha, la transformation n'est pas possible » (G non qualifiée, sans exception). p. 74 : ruiné = G des arbres de futaie ≤ 5 ; pauvre = G des tiges d'avenir ou de qualité ≤ 10 OU moins de 30 tiges d'avenir ; transformation impossible au-delà « sauf cas particulier argumenté » ; améliorable = capital de qualité entre 5 et 10. Fiches 3.3 et 4.4 : G des arbres d'avenir > 10 « n'ont pas vocation ». Glossaire : ruiné ≤ 5.
- **Lectures possibles** :
  - la définition de la p. 74 précise la limite de la p. 65
  - deux règles distinctes à conserver, relation conflicts_with
  - bornes : < 5 (p. 65) ou ≤ 5 (p. 74, glossaire)
- **Effet sur la transcription** : Règles R0156–R0158, R0202–R0204, R0328 conservées séparément, chacune avec sa citation ; relation de conflit à poser à la transcription, non résolue.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-07 — Diversification d'au moins 30 % au-delà de 4 ha

- **Nature** : seuil
- **Passages** : P-SRGS-032
- **Constat** : « taux de diversification d'au moins 30 % de la surface au-delà de 4 ha » : 4 ha de quoi (projet de reboisement, unité, total sur le DGD) ? « au-delà » strict ? Part de surface ou de tiges ? Comment compter les recrus naturels ?
- **Lectures possibles** :
  - par projet de reboisement de plus de 4 ha
  - cumul des reboisements du DGD
- **Effet sur la transcription** : Évaluation partielle ; variables « surface du projet » et « part diversifiée » à déclarer.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-08 — Part de peuplements monospécifiques non indigènes

- **Nature** : seuil / groupe
- **Passages** : P-SRGS-012, P-SRGS-007
- **Constat** : « Une vigilance sera apportée pour limiter » : force faible. « monospécifique » défini en partie I (IGN, plus des 3/4 du couvert) ; « non indigène » non défini (annexe 1 ? liste nationale IGN 2020 ?). « à terme » : horizon non défini.
- **Lectures possibles** :
  - attention du Conseil, pas une limite stricte
  - définitions IGN p. 40 et annexe 1
- **Effet sur la transcription** : Effet attention_conseil ; groupe BLOCKED.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-09 — Matrice des possibilités : catégories codées par couleur sur deux pages

- **Nature** : tableau
- **Passages** : P-SRGS-055
- **Constat** : Figure 22 (p. 72 et 73, un seul tableau coupé en deux pages) : les catégories ne sont portées que par la couleur des cellules (sauf « R » et « / ») ; la légende associe « Régression, fortement déconseillée » et « Interdit sauf cas très particuliers à argumenter dans le DGD ». Le texte extrait ne restitue pas les catégories.
- **Lectures possibles** :
  - « Régression » = interdiction avec exception argumentée
  - « Régression » = recommandation forte
- **Effet sur la transcription** : Transcription cellule par cellule sur rendu visuel, par un humain, avec provenance de cellule ; aucune catégorie déduite automatiquement.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-10 — Listes d'essences ouvertes ou au rang du genre

- **Nature** : groupe d'essences
- **Passages** : P-SRGS-061, P-SRGS-070, P-SRGS-071, P-SRGS-087, P-SRGS-105
- **Constat** : Les fiches citent des groupes ouverts (« noyers, merisiers… », « douglas, mélèzes, sapin, épicéa... », « feuillus précieux », « essences nobles ») ou au rang du genre (« alisiers », « érables »).
- **Lectures possibles** :
  - fermer chaque liste par décision humaine sourcée
  - laisser BLOCKED et évaluer en contrôle humain
- **Effet sur la transcription** : Groupes BLOCKED ; règles concernées en évaluation partielle.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-11 — Statut des blocs « Travaux et coupes indispensables » des fiches

- **Nature** : statut normatif
- **Passages** : P-SRGS-054, P-SRGS-075, P-SRGS-076, P-SRGS-083, P-SRGS-086, P-SRGS-091, P-SRGS-082, P-SRGS-104, P-SRGS-105, P-SRGS-106
- **Constat** : Les fiches comportent « Travaux et coupes indispensables » (conditions « à réserver à… », « au moins 30 arbres d'avenir ») et « Règles à respecter ». La p. 74 dit que les « points d'attention » sont des recommandations, sans dire ce qu'ils sont dans les fiches.
- **Lectures possibles** :
  - « indispensables » = conditions d'éligibilité normatives
  - seules les « Règles à respecter » sont normatives
- **Effet sur la transcription** : Première passe : conditions chiffrées des blocs « indispensables » retenues comme éligibilité (R0319, R0324, R0330–R0332), marquées. Rattachées aussi (révision documentaire 5C du 2026-10-05) : R0328 (fiches 3.3 / 4.4), R0369 et R0370 (fiche 8.1), dont l'emplacement dans les blocs « Travaux et coupes indispensables » doit être réexaminé ; aucun changement de statut ni de transcription. Rattachée aussi (clôture 5C, décision de l'utilisateur du 2026-10-05, lecture visuelle p. 100) : R0371 (fiche 8.2, bloc « Travaux et coupes indispensables », sans « ! » ni « Règles à respecter ») ; aucune force, aucun effet modifiés.
- **Traitement dans le lot pilote T1 (sans trancher)** : Décision utilisateur : blocs « Travaux et coupes indispensables » NON exécutables ; règles R0319, R0324, R0330, R0331, R0332 marquées BLOCKED (revue humaine), exclues de T1.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-12 — Valeurs indicatives (« généralement », « le plus souvent », « permettant de prélever », « voisin de »)

- **Nature** : seuil
- **Passages** : P-SRGS-064, P-SRGS-088, P-SRGS-089
- **Constat** : Fiche 2.1 : « 156 à 240 tiges/ha généralement », « le plus souvent entre 15 et 20 ans » ; fiche 4.3.1 : « couvert voisin de 30 % » ; fiche 4.3.2 : « rotation de 12 à 20 ans permettant de prélever 25 % ».
- **Lectures possibles** :
  - bornes
  - indications non contraignantes
- **Effet sur la transcription** : Les valeurs « généralement / le plus souvent / voisin de » ne sont pas paramétrées ; 25 % (4.3.2) posé comme maximum à confirmer.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-13 — Capital objectif : « résineux » (fiche 1.3) vs « résineux et mixtes » (fiche 3.1) ; « en évitant de dépasser 5 m²/ha »

- **Nature** : contradiction
- **Passages** : P-SRGS-072, P-SRGS-079, P-SRGS-080
- **Constat** : Les deux fiches donnent les mêmes valeurs, avec un champ différent pour les peuplements mixtes ; « en évitant de dépasser les 5 m²/ha » : limite ou recommandation, par coupe ?
- **Lectures possibles** :
  - mixtes rattachés aux résineux dans les deux cas
  - mixtes non couverts en fiche 1.3
- **Effet sur la transcription** : Paramètres distincts par fiche ; aucune harmonisation.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-14 — Diamètres minimaux : exceptions d'appréciation et lignes de groupes

- **Nature** : seuil / groupe
- **Passages** : P-SRGS-110, P-SRGS-111
- **Constat** : La limite s'applique « en futaie régulière », sur stations où l'essence peut produire du bois d'œuvre, « sauf cas particuliers à justifier », et pas sur stations inadaptées ou à très faible productivité. Lignes au rang du genre ou qualifiées.
- **Lectures possibles** :
  - exception = contrôle humain
  - diamètre moyen du peuplement (définition p. 104)
- **Effet sur la transcription** : R0209 partielle, R0210 humaine ; 9 lignes candidates, 7 BLOCKED.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-15 — Entrée en vigueur des annexes vertes non établie

- **Nature** : temporalité
- **Passages** : P-A03-001, P-A07-001, P-A06-001
- **Constat** : Annexes 3, 6, 7 : arrêtés ministériels du 16 juin 2026 (notices Légifrance, sans date de publication relevée dans le corpus). Annexes 4, 5 : arrêté préfectoral du 24 juillet 2026, publié au recueil n° 127 du 12 août 2026 ; son article 3 prévoit aussi une publication au JORF, non vérifiée ; aucun article d'entrée en vigueur. Le sommaire du SRGS les dit « en attente d'approbation ».
- **Lectures possibles** :
  - entrée en vigueur à la publication (règle générale)
  - à la date de l'arrêté
  - à établir sur pièce
- **Effet sur la transcription** : effective_from laissé VIDE (permis en DRAFT ; l'activation l'exige) ; aucune date supposée.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-16 — Sommaire du SRGS : annexes 2 à 7 « en attente d'approbation »

- **Nature** : temporalité
- **Passages** : P-SRGS-003, P-SRGS-028
- **Constat** : La version web du SRGS (2024) indique les annexes 2 à 7 en attente d'approbation ; les actes de 2026 approuvent les annexes 3 à 7. Le § 4.2 recommande d'appliquer les annexes 2 à 7.
- **Lectures possibles** :
  - les actes d'approbation font foi (position de 5B)
  - le SRGS doit être republié
- **Effet sur la transcription** : Aucune règle de l'annexe 2 ; annexes 3–7 transcrites avec effective_from inconnue (AMB-15).
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-17 — Annexe 3 : renvoi à la « fiche 8.0 » pour l'expérimentation

- **Nature** : renvoi erroné
- **Passages** : P-A03-005
- **Constat** : La fiche « Expérimentation » du SRGS est la 9.0 ; il n'y a pas de fiche 8.0 (8.1, 8.2 = vocation mixte).
- **Lectures possibles** :
  - fiche 9.0 visée
  - fiches 8.x visées
- **Effet sur la transcription** : A03.R0004 vise l'itinéraire « expérimentation » par son nom, sans trancher le numéro.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-18 — Annexes 3 à 5 : rattachement des seuils aux lignes du tableau ; « 200/300 m »

- **Nature** : tableau
- **Passages** : P-A03-015, P-A03-017, P-A03-018, P-A03-019, P-A03-020, P-A03-021
- **Constat** : L'ordre de lecture du texte extrait ne restitue pas les lignes du tableau « opération / prescriptions / limites » (vérifié sur rendu visuel de l'annexe 3 p. 4) ; la valeur « 200/300 m » est double.
- **Lectures possibles** :
  - 200 m
  - 300 m
  - fourchette laissée à l'appréciation
- **Effet sur la transcription** : Rattachement à valider sur rendu visuel par un humain ; « 200/300 m » paramètre catégoriel tel qu'écrit.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-19 — Territoire des annexes vertes hors référentiel territorial

- **Nature** : territoire
- **Passages** : P-A03-017, P-A03-019, P-A03-020, P-A03-021, P-A03-022, P-A07-001
- **Constat** : Les sites classés et inscrits sont listés par nom et par département (sans code ni géométrie) ; AMH, SPR, APPB, cœur du PNF et cibles patrimoniales sont des périmètres externes. ref.territory ne connaît que pays, région, département, SER, commune.
- **Lectures possibles** :
  - appartenance déclarée par l'utilisateur ou l'instructeur (variable)
  - nouveau type de territoire « zonage » avec géométrie sourcée
- **Effet sur la transcription** : Applicabilité = futur contexte de zonage ou qualification catégorielle avec état UNKNOWN (UNKNOWN / PRESENT / ABSENT) ; jamais FALSE par défaut ; territoire de la règle = région BFC ; proposition M3.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-20 — Annexe 1 : signe « (X) », noms vernaculaires, nomenclature

- **Nature** : groupe d'essences
- **Passages** : P-A01-001, P-A01-002, P-A03-011, P-A03-012, P-A03-013, P-A07-014
- **Constat** : « (X) » apparaît sans légende ; les essences sont nommées en français seulement ; la source (IGN 2020) n'est pas dans le corpus verrouillé ; la nomenclature du projet (31 taxons, DEV_PROVISIONAL, « non officielle ») ne couvre pas la liste.
- **Lectures possibles** :
  - « (X) » = présence marginale
  - « (X) » = à confirmer
- **Effet sur la transcription** : Groupes BLOCKED ; choix d'une nomenclature officielle à faire avant toute transcription de groupe.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-21 — Renvois à des actes externes (arrêtés de protection, PPR, zonages)

- **Nature** : renvoi externe
- **Passages** : P-SRGS-026, P-SRGS-037, P-A06-001, P-A06-005
- **Constat** : La règle réelle est dans l'arrêté ou le plan, hors corpus ; l'annexe 6 présente des « mesures généralement prévues ».
- **Lectures possibles** :
  - ajouter les actes au corpus
  - contrôle humain
- **Effet sur la transcription** : Règles non évaluables ; aucune mesure type transcrite comme règle.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-22 — Annexe 7 : tableaux à lire visuellement, stations hors corpus, numérotation

- **Nature** : tableau
- **Passages** : P-A07-013, P-A07-014, P-A07-015, P-A07-024
- **Constat** : Diamètres par classe de station (unités de deux catalogues 2004 et 2021, hors corpus) ; régime des plantations en tableau ; prescriptions numérotées 1, 2, 3, 5, 6… 11 puis 4.
- **Lectures possibles** :
  - transcrire sur rendu visuel avec provenance de cellule
  - reporter
- **Effet sur la transcription** : A07.R0010 et A07.R0011 non évaluables, sans paramètre.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-23 — Règles conditionnées à une information externe

- **Nature** : donnée inconnue
- **Passages** : P-A07-006, P-A07-008, P-A07-009, P-A07-011, P-A07-020, P-A07-025, P-A07-026, P-A07-033, P-A07-034
- **Constat** : Cibles patrimoniales, nids, secteurs paysagers, vestiges : le PNF informe le propriétaire. Sans cette information, l'appartenance est INCONNUE, pas fausse.
- **Lectures possibles** :
  - variable déclarée « inconnue » → NOT_EVALUABLE
- **Effet sur la transcription** : Conditions sur variables manual_input ; jamais de valeur par défaut.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-24 — Définition de la coupe rase

- **Nature** : définition
- **Passages** : P-SRGS-039, P-A09-001
- **Constat** : Glossaire : « récolte de tous les arbres d'une parcelle » ; p. 64 : « l'intégralité du peuplement est récoltée » ; fiche 1.1 : « sauf éventuelles sur-réserves ou arbres bios ».
- **Lectures possibles** :
  - définition p. 64
  - définition du glossaire
- **Effet sur la transcription** : Terme à transcrire avec ses deux citations, sans choisir.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-25 — Champ procédural des règles

- **Nature** : portée
- **Passages** : P-SRGS-002
- **Constat** : Les annexes vertes valent pour l'agrément L. 122-7 (PSG, avenants, coupes extraordinaires, RTG), pas pour les autres DGD ni les autorisations de coupe ; le corps du SRGS sert aussi aux DDT. Le modèle n'a pas de champ « procédure ».
- **Lectures possibles** :
  - variable de contexte « procédure »
  - colonne de portée procédurale
- **Effet sur la transcription** : Proposition M2.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-26 — Contenu du PSG cité du Code forestier

- **Nature** : source primaire
- **Passages** : P-SRGS-021
- **Constat** : Le SRGS reproduit l'article R. 312-4 ; l'article lui-même n'est pas dans le corpus (Légifrance inaccessible depuis l'environnement).
- **Lectures possibles** :
  - citer le SRGS seulement
  - ajouter l'article au corpus
- **Effet sur la transcription** : R0115 citée sur le SRGS, note « reprise du Code forestier ».
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-27 — Moindre intervention : base de la limite de 10 % et exceptions

- **Nature** : seuil / exception
- **Passages** : P-SRGS-101
- **Constat** : Fiche 7.0 : « 10 % de la surface forestière du DGD » ; figure 22 : « 10 % de la surface du document de gestion ». Exceptions par renvoi à la SNAP 2030 et à une convention.
- **Lectures possibles** :
  - surface forestière
  - surface totale du document
- **Effet sur la transcription** : Paramètre unique cité sur la fiche ; exception R0362 en évaluation partielle.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-28 — Règles pour les forêts sans PSG

- **Nature** : portée
- **Passages** : P-SRGS-048, P-A07-035
- **Constat** : Seuils d'autorisation du Parc national pour les forêts sans PSG agréé au titre de l'annexe.
- **Lectures possibles** :
  - hors périmètre PSG
  - à garder pour les RTG/CBPS
- **Effet sur la transcription** : Inventoriées, non transcrites.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-29 — Base de calcul des taux de prélèvement : « V ou G »

- **Nature** : base de calcul
- **Passages** : P-SRGS-063, P-SRGS-064, P-SRGS-070, P-SRGS-081, P-SRGS-084, P-SRGS-085, P-SRGS-089, P-SRGS-090, P-SRGS-092, P-SRGS-093, P-SRGS-096
- **Constat** : Les fiches expriment de nombreux taux de prélèvement « de V ou G » (volume ou surface terrière) sans dire laquelle des deux bases s'impose, ni ce qui vaut si le document donne les deux, ni si l'une peut se déduire de l'autre.
- **Lectures possibles** :
  - la base déclarée par le gestionnaire dans son document
  - les deux bases, si le document donne les deux
  - une base imposée par l'instructeur
- **Effet sur la transcription** : Variable manuelle « base de calcul » (V | G), inconnue → NOT_EVALUABLE ; l'outil ne choisit jamais la base, ne convertit jamais V ↔ G et ne cherche pas la base que le gestionnaire « aurait voulu » utiliser. Ajoutée à l'inventaire par décision humaine D1 (2026-10-04).
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-30 — Portée de « prélèvement < 25 % de V ou G de la futaie et du taillis » (fiche 4.1)

- **Nature** : portée d'une limite
- **Passages** : P-SRGS-084
- **Constat** : Fiche 4.1, Règles à respecter (p. 86) : « Coupe de préparation à la conversion : prélèvement < 25 % de V ou G de la futaie et du taillis. Pour la première intervention avec cloisonnement, prélèvement dans le taillis jusqu’à 50 % de V ou G. Rotations : 6 à 15 ans. » La phrase est en prose, hors tableau : la mise en page ne sépare pas la futaie du taillis (lecture visuelle archivée). La fiche 4.2, sur la même page, distingue explicitement « futaie : prélèvement < 25 % » et « taillis : … jusqu’à 50 %, les suivantes moins de 25 % » ; l’exception de la première intervention ne vise que le taillis. Ce sont des indices, pas une preuve.
- **Lectures possibles** :
  - 25 % pour chacun des deux compartiments (futaie d’une part, taillis d’autre part)
  - 25 % sur l’ensemble futaie + taillis (taux global)
  - autre lecture à établir par l’instructeur
- **Effet sur la transcription** : R0342 et R0343 restent candidates et non transcrites. Aucun découpage n’est figé. R0375 et R0376 sont never_assigned : ils n'ont jamais été attribués et sont définitivement inutilisés. Aucun backfill n'est autorisé.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-31 — Nature de la dérogation de rotation justifiée

- **Nature** : nature d'une dérogation
- **Passages** : P-SRGS-073, P-SRGS-080
- **Constat** : Fiches 1.3 (p. 78) et 3.1 (p. 83) : « Possibilité de réduire la rotation jusqu’à 3 ans pour des peuplements à fort accroissement et d’augmenter au-delà de 12 ans pour des peuplements à faible accroissement et/ou pauvres. Ces exceptions devront faire l’objet de justifications. » La réduction ou l’allongement de la rotation avec justification est-il une véritable exception à la fourchette de rotation, ou une procédure de demande argumentée qui appelle encore une décision humaine ?
- **Lectures possibles** :
  - vraie exception objective à la règle de rotation
  - procédure de dérogation argumentée nécessitant une validation humaine
  - autre lecture à établir
- **Effet sur la transcription** : R0317 et R0322 restent candidates et reportées à un lot ultérieur ; aucune relation exception_of exécutable n’est créée tant que l’ambiguïté n’est pas tranchée.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-32 — Portée de « avec cloisonnements » (fiches 5.1 et 6.2)

- **Nature** : portée d'une variante de seuil
- **Passages** : P-SRGS-090, P-SRGS-096
- **Constat** : Fiche 5.1 (p. 89) : « prélèvement < 30 % de V ou G total (< 50 % avec cloisonnements) » ; fiche 6.2 (p. 94) : « < 20 % … (< 30 % avec cloisonnements) ». Le texte ne dit pas si la variante vise la coupe qui OUVRE des cloisonnements, ou toute coupe dans un peuplement déjà cloisonné. Ailleurs : fiche 5.3 « 1ère intervention (dont cloisonnements) », fiche 4.1 « première intervention avec cloisonnement ».
- **Lectures possibles** :
  - coupe qui ouvre les cloisonnements
  - coupe dans un peuplement déjà cloisonné
  - autre lecture à établir
- **Effet sur la transcription** : R0353 et R0359 transcrites avec une qualification MANUELLE (terme de la source « avec cloisonnements ») ; l'outil ne déduit jamais le sens ; qualification inconnue → NOT_EVALUABLE.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-33 — Applicabilité de « selon l'essence » (fiche 5.5.2, avance de la première coupe)

- **Nature** : condition non définie
- **Passages** : P-SRGS-095
- **Constat** : Fiche 5.5.2 (p. 92) : « Dans le cas d'une plantation destinée à être traitée en taillis et selon l'essence, possibilité d'avancer la première coupe à partir de 6 ans ». Aucune liste ni aucun critère d'essence n'est donné dans le corpus.
- **Lectures possibles** :
  - qualification au cas par cas par l'instructeur
  - liste d'essences à établir par une source officielle
  - autre lecture à établir
- **Effet sur la transcription** : R0357 : variable manuelle de qualification humaine de l'applicabilité « selon l'essence », SANS liste d'essences ; inconnue → EXCEPTION_UNKNOWN (R0356 jamais levée par supposition).
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

## AMB-34 — Statut normatif d'une phrase en italique sous « Travaux » dans un bloc « Règles à respecter » (fiche 5.5.2)

- **Nature** : statut normatif
- **Passages** : P-SRGS-095
- **Constat** : Fiche 5.5.2 (p. 92, lecture visuelle) : la phrase « Dans le cas d'une plantation destinée à être traitée en taillis … (puis rotation de coupe normale) » est en ITALIQUE, sous la puce « Travaux » et non sous « Coupes », à l'intérieur du bloc « RÈGLES À RESPECTER ». Le SRGS ne définit pas le statut d'une phrase en italique.
- **Lectures possibles** :
  - dérogation normative à la rotation des coupes
  - remarque explicative sans portée normative
  - autre lecture à établir
- **Effet sur la transcription** : R0357 transcrite comme exception (DRAFT / candidate) avec une hypothèse de transcription candidate : elle ne rend jamais une règle SATISFIED, produit au plus EXCEPTION_APPLIES (effet non établi), et reste à confirmer par décision humaine.
- **Qui tranche** : humain : juriste ou instructeur du CNPF BFC (aucun arbitrage par l'outil)
- **Statut** : open

