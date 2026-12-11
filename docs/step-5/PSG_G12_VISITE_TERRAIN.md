# PSG-G12 — Visite de terrain par unité pour les rubriques 2.4 et 5.5 (2026-12-11)

## 1. Décision

Cadrage [PSG_G12_CADRAGE_VISITE_TERRAIN.md](PSG_G12_CADRAGE_VISITE_TERRAIN.md), accepté par François le 2026-12-11 à
12 h 12 (Paris) : « OK pour ta proposition PSG-G12 ». Les rubriques 2.4 (végétation) et 5.5 (stations et essences) du
brouillon des Combes dépendent d'une visite de terrain ; le lot la prépare et en reprend le résultat, sans rien déduire
à la place du rédacteur. L'application ne détermine pas la station et n'interprète pas la flore : le module flore est
très loin d'être terminé.

## 2. Périmètre réalisé

- **Fiche de terrain imprimable** (`tooling/psg/terrain.py`, nouveau) : page de garde avec mode d'emploi, carte des
  peuplements de l'annexe 3, puis une page par unité de gestion : code, type, surface déclarée, hauteur dominante
  approchée du LiDAR (lot G10), station déjà attribuée s'il y en a une ; tableau du sol à la tarière pour trois sondages
  (position, pente, exposition, profondeur atteinte et cause de l'arrêt, cailloux, litière, texture au toucher en surface
  et en profondeur, profondeur d'apparition des taches ocre-rouille et d'une teinte gris-bleu ou noirâtre,
  effervescence) ; espèces à cocher avec abondance ; lignes libres. La liste d'espèces vient d'un fichier fourni, chaque
  liste avec sa source (refusée sans source) ; noms imprimés tels qu'écrits, sans regroupement ; sans liste, seules des
  lignes libres sont imprimées.
- **Fiche de saisie** (`psg_form.py`, version `psg-g12@1`) : feuilles « Flore » (unité, date, observateur, strate,
  espèce telle qu'observée, abondance, observations) et « Sol » (mêmes champs que la fiche de terrain), avec listes
  déroulantes ; une autre valeur reste acceptée telle qu'écrite. Feuille « Vérification guide » quand l'option
  `--station-guide` est donnée : une ligne par unité stationnelle du relevé (intitulé, page, essences par objectif,
  notes) à cocher « oui » ou « non » avec la correction ; l'empreinte sha256 du relevé est inscrite dans l'en-tête et
  les coches d'une fiche précédente ne sont reprises que pour la même empreinte. Une date tapée dans Excel (numéro de
  série) est relue en AAAA-MM-JJ. Une fiche reprise sans `--station-guide` garde sa feuille de vérification telle quelle.
- **Brouillon** (`build_psg_docx.py`, générateur `psg-g12@1`) :
  - 2.3 : tableau des sondages saisis, tels qu'écrits ; la question d'interprétation des sols reste posée au rédacteur.
  - 2.4 : espèces par unité et par strate, avec l'abondance, la date et l'observateur ; « remplie » seulement quand
    chaque unité a un relevé ; sinon les unités sans relevé sont listées « À COMPLÉTER ». Un relevé entre novembre et
    février est signalé comme hivernal, donc incomplet pour la strate herbacée. Sans saisie : comportement antérieur.
  - Lignes illisibles (unité inconnue, date illisible, espèce non écrite, nombre négatif ou non numérique) écartées et
    listées dans le brouillon, jamais corrigées.
  - 5.5 : règle G6 inchangée. Les observations saisies sont rappelées par unité (station attribuée, sondages,
    profondeurs, excès d'eau, espèces) pour relire la station avec la clé du guide ; aucune station n'en est déduite.
    Le relevé du guide passe à « vérifié » seulement si toutes ses lignes portent « oui » sans correction dans la
    feuille « Vérification guide », pour la même empreinte ; sinon les écarts sont listés.
  - Manifeste : blocs `flora` et `soil` ; `station_guide` complété (`verified_in_file`, `releve_sha256`,
    `verification_issues`).
- **Écrans de saisie G9** (`saisie.py`, `saisie.html`) : onglets « Flore » et « Sol » (ajout d'une ligne qui reprend
  l'unité, la date et l'observateur de la précédente, tri par unité, suppression annulable) ; lignes illisibles signalées
  avec les mêmes contrôles que le brouillon ; la feuille « Vérification guide » est recopiée telle quelle à chaque
  nouvelle version et vérifiée à la relecture.

## 3. Écarts au cadrage

- Le cadrage annonçait « 13 unités » pour la fiche de terrain : les Combes comptent **27 unités de gestion** (13 est le
  nombre de types de peuplement et d'unités stationnelles du relevé). La fiche compte donc 27 pages d'unité.
- « Carte de situation » : une seule carte des peuplements en tête de fiche, plutôt qu'une vignette par page, pour tenir
  chaque unité sur une page imprimée.
- Liste d'espèces des Combes (`data/stations-lecture-ia/combes-especes-fiche-terrain.json`, hors git) : 32 noms cités
  en exemple des groupes indicateurs à la page 15 du guide du Morvan (lecture IA, non vérifiée ; triés par ordre
  alphabétique, groupes retirés ; la composition complète des groupes est sur le rabat de couverture, non relevée) et les
  3 espèces de la végétation concurrente citées p. 8 de l'ancien PSG. Les 32 noms ont été retrouvés à l'identique dans le
  texte extrait des pages 15 à 17. Aucun texte ni tableau du guide n'est recopié ; régime Q5 (usage personnel).

## 4. Hors périmètre (inchangé)

Pas de détermination de la station, pas d'indice floristique ni pédologique (Bruand, D-19, RP 2008 restent bloqués), pas
de classement des textures, pas de migration ni de table de flore en base (5D-B1 non commencé).

## 5. Résultat (exécution locale, PAS une validation Docker)

- Tests : 72/72 en local (49 générateur dont PG44 à PG49, 11 écrans dont `test_field_observations`, 12 hauteurs) ; les 65
  tests existants passent sans changement de leurs attentes, hormis le dépaquetage de `Session.parse` (5 valeurs au lieu
  de 3) dans deux tests des écrans.
- Combes (hors git) : la fiche v15 reconstruite avec le nouveau code garde 21 / 4 / 2 ; fiche v16 (feuilles Flore, Sol et
  Vérification guide), brouillon v16 conforme (PSG-G1, 21 / 4 / 2, rien de nouveau tant que la visite n'est pas faite),
  fiche de terrain de 29 pages ; trois relances à l'octet près.
- Preuves : [evidence/local-psg-g12-2026-12-11/](evidence/local-psg-g12-2026-12-11/README.md).

## 6. Ce qui reste à François

La visite (de préférence au printemps pour la flore ; une visite d'hiver reste utile pour le sol), la saisie des
feuilles « Flore » et « Sol » (ou à l'écran), le choix de la station de chaque unité avec la clé du guide, la
vérification ligne à ligne du relevé du guide (feuille « Vérification guide »), et les rubriques SIG, 1.1, A1 et 4.4.

## 7. Complément du 2026-12-11 après-midi : relevés papier du 30/03/2024 (local, PAS Docker)

**Données.** François a déposé quatre photos de fiches « diagnostic stationnel » remplies à la main le 30/03/2024 dans
les chênaies des Combes (« Voilà certains relevés que j'ai pu faire sur des parcelles de chêne sur le domaine des
combes »). Photos, empreintes et transcription dans `data/combes/releves-terrain-2024-03-30/` (hors git) ; la
transcription est une **lecture IA, non vérifiée** par François (limites d'horizon lues à ± 5 cm, lectures douteuses
marquées « (?) »). Aucune espèce herbacée n'est nommée sur les fiches : seules les essences et les recouvrements par
strate le sont.

**Rattachement.** Les numéros 7, 9 et 17 sont ceux des feuilles d'inventaire du même jour (section cadastrale H 4).
François ne sait plus dans quelle unité se trouvent les placettes 9 et 17 (« Futaie adulte de chêne » : 1-T3 et 2-T3
sont toutes deux entièrement sur H 4) ni la fiche « parcelle 2 » (sans date ni numéro). Décisions de l'assistant :
- placettes 9 et 17 saisies avec l'unité « 1-T3 ou 2-T3 » ; l'application ne choisit pas ;
- placette 7 saisie en 1-T11 : déduction (inventaire « Taillis feuillus », châtaignier 60 % et charme 30 %, seule unité de
  taillis de H 4), écrite dans chaque ligne comme « non confirmée par le rédacteur » ;
- fiche « parcelle 2 » non saisie : unité et date inconnues ; elle reste dans la transcription ;
- pentes écrites « 15-20 » : laissées vides dans la colonne numérique (aucune valeur choisie), reprises en observation ;
- placette 17 : hydromorphie notée « OUI » à partir de l'horizon 55-72 cm (couleurs « gris blanc orangé bleu ») ; les
  colonnes « taches ocre-rouille » et « teinte gris-bleu » portent 55, avec cette explication dans l'observation (lecture
  IA). Les laisser vides aurait fait écrire « aucune tache notée » au brouillon, ce qui serait faux.

**Code.** Une unité de gestion d'observation peut s'écrire « A ou B » (ou « A / B ») : chaque code doit être connu ; le
texte est normalisé dans l'ordre de la liste des unités ; la ligne n'est comptée pour aucune unité (2.4 reste à faire
pour 1-T3 et 2-T3, manifeste `rows_uncertain_unit`) ; une phrase le signale sous les tableaux 2.3 et 2.4 ; en 5.5 la
ligne « 1-T3 ou 2-T3 » est rappelée sans station. Écrans : la case Unité des onglets Flore et Sol devient un champ texte
avec la liste des unités proposée. Générateur et fiche passent en `psg-g12@2`. Test PG50 ajouté ; `test_field_observations`
enregistre une unité incertaine.

**Combes (hors git).** Fiche v17 (`fiche_v17.py` : 9 lignes de flore, 3 sondages ; rien d'autre ne change), fiche v18
(`fiche_v18.py` : la réponse 2.3-1 disait « Aucun relevé de sol n'est enregistré », phrase remplacée ; rien d'autre ne
change), brouillon v18 conforme (PSG-G1), 21 / 5 / 1 : la rubrique 2.4 passe de « à compléter » à « partiel » (1 unité
sur 27 couverte). `saisie.json` pointe sur la fiche et le manifeste v18. La fiche v16 reconstruite avec le nouveau code
donne le même texte (seul le pied de page change).

**Résultat.** 73/73 tests en local ; relance du brouillon v18 identique à l'octet ; écran Sol contrôlé dans le
navigateur intégré. Preuves : [evidence/local-psg-g12-releves-2026-12-11/](evidence/local-psg-g12-releves-2026-12-11/README.md).

**Reste à François.** Relire la transcription sur les photos ; dire, s'il les retrouve, l'unité des placettes 9 et 17,
celle et la date de la fiche « parcelle 2 », et confirmer ou corriger 1-T11 pour la placette 7.

