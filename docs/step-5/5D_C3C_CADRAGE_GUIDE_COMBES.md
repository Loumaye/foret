# 5D-C3c — Cadrage : enregistrer dans l'application le guide de stations retenu pour les Combes

Statut : proposé le 2026-12-10 ; **accepté** le même jour par la règle permanente de François (« prends toujours les
meilleures décisions et prends-les tout seul », 2026-12-10, 11 h 07 UTC) ; **implémenté et validé pour le périmètre technique
testé sous Docker** (§ 8).

## 1. Point de départ

- Décision DC3-01 de François (2026-12-10, 10 h 59 UTC, « ok morvan ») : guide du Morvan 2015
  (`fr-stations-morvan-2015`) retenu pour les Combes **par analogie, hors de son aire de validité écrite** ;
  Autunois – Pays d'Uchon en comparaison ; mention obligatoire « hors aire de validité » ; aucune unité, règle ni seuil
  validé (`5D_C3A_CADRAGE_GUIDES_STATIONS_BFC.md` § 10).
- Aujourd'hui, cette décision n'existe que dans la documentation : la base ne sait pas quel guide vaut pour quelle
  propriété.

## 2. Ce que la base sait déjà faire (relevé du 2026-12-10, lecture seule)

| Besoin | Existant | Constat |
| --- | --- | --- |
| Décision humaine datée, motivée, liée à une propriété, remplaçable une fois | `corpus.manager_decision`, `corpus.record_manager_decision()`, `corpus.supersede_manager_decision()` (0017) ; RLS par organisation, audit, garde « remplacement seulement » ; tests QM01 à QM05 | **convient** ; la décision devient une règle de famille `manager_decision`, force `manager_choice`, version « decided » ACTIVE |
| Signataire humain en développement | compte « Gestionnaire pilote (décisions) » `local\|pilot-manager` (`setup-dev-db.sh`), distinct du compte technique d'import | **convient** ; c'est le compte prévu pour les décisions humaines transcrites |
| Décisions utilisateur rejouées sur les Combes | `data/combes/decisions-2026-10-03.sql` (INSEE, préfixe), appliqué par `combes-chain.sh` étape 3 | modèle à suivre ; ce fichier est figé par `combes-sources.sha256` et **ne sera pas modifié** |
| Aire officielle d'un document | `corpus.document_territory` (0015), `ref.territory` (genre `sylvoecoregion` prévu, 0014) | **ne convient pas** ici : y inscrire les communes des Combes falsifierait l'aire écrite du guide |
| Unités de stations | `corpus.term` (genre `station`, catalogue obligatoire), `corpus.rule_station`, `ref.typology` | aucune unité chargée ; les inventaires Morvan et Autunois sont des fichiers UNREVIEWED ; **hors périmètre** |
| Diagnostic stationnel, aptitude essence × station | aucun (5D-E, non commencé) | la mention « hors aire de validité » s'appliquera aux résultats de ce futur module |

## 3. Options

| Option | Contenu | Avis |
| --- | --- | --- |
| **A. Décision du gestionnaire existante** | appel de `corpus.record_manager_decision()` pour la propriété « Domaine des Combes », signé par le gestionnaire pilote, avec l'énoncé et le motif de DC3-01 ; aucune migration | **recommandée** : mécanisme déjà testé, traçable (auteur, date, motif, audit), remplaçable par un avis du CRPF |
| B. Nouvelle table structurée (migration 0044) | lien propriété → document (`catalogue_stations`), rôle (référence / comparaison), applicabilité (dans l'aire / par analogie) | **reportée** au lot du diagnostic stationnel, qui en sera le premier utilisateur ; aujourd'hui ce serait une structure sans lecteur |
| C. Rattachement par commune ou territoire | `document_territory` Combes → Morvan | **écartée** : fausse l'aire écrite du guide ; les communes débordent de l'enclave G23 (le village de Sainte-Hélène est en C20) |

## 4. Ce que le lot livrerait (option A)

1. `tooling/e2e/combes-decision-dc301.sql` (versionné : aucune donnée personnelle) : chemin applicatif
   (`SET LOCAL ROLE foret_app`, contexte du gestionnaire pilote, RLS, audit), un appel à
   `corpus.record_manager_decision()` :
   - code `COMBES_GUIDE_STATIONS` ; date d'effet 2026-12-10 ;
   - énoncé : guide du Morvan 2015 (`fr-stations-morvan-2015`) retenu par analogie, hors aire de validité écrite ;
     Autunois – Pays d'Uchon (`fr-stations-autunois-uchon`) en comparaison ; mention « hors aire de validité du guide
     (analogie, décision DC3-01 du 2026-12-10) » obligatoire sur tout résultat qui en découle ; aucune unité, règle ni
     seuil validé ;
   - motif : décision de François du 2026-12-10 ; parcelles dans une enclave SER G23 (couche IGN) sur substrat acide ;
     aucun guide ne couvre l'enclave.
2. `combes-chain.sh` : nouvelle étape finale, **après** tous les exports et calculs existants, pour ne rien changer aux
   résultats 4B / 4C ni à l'empreinte dorée. `rebuild-combes-dev.sh` : même appel, pour la base de développement.
3. Contrôles (dans `check_e2e.py` ou un contrôleur dédié), avec tests négatifs :

| # | Contrôle |
| --- | --- |
| GS01 | exactement une décision `COMBES_GUIDE_STATIONS` non remplacée pour la propriété ; version ACTIVE, « decided », famille `manager_decision` |
| GS02 | énoncé contenant `fr-stations-morvan-2015` et « hors aire de validité » ; motif non vide ; date d'effet 2026-12-10 |
| GS03 | signataire = gestionnaire pilote (jamais le compte technique d'import) ; événement d'audit présent |
| GS04 | le code de lot cité correspond à un manifeste `fr-stations-*` du corpus (vérification sur les fichiers du dépôt) |
| GS05 | aucune unité de station, aucune règle `rule_station`, aucun terme `station` créé par le lot |
| GS06 | résultats 4B / 4C et empreinte dorée inchangés ; empreintes 5C figées 12/12 |
| GN01 | altération : énoncé sans la mention → GS02 échoue |
| GN02 | altération : décision signée par le compte d'import → GS03 échoue |

4. Campagne locale complète, preuves `evidence/local-5dc3c-…`, puis commandes Docker pour François, une à la fois
   (chaîne Combes de bout en bout, puis run-5b et run-5c pour la non-régression).

## 5. Critères d'acceptation

- Aucune migration ajoutée ni modifiée ; `data/` intact (aucun fichier existant touché) ; `combes-sources.sha256`
  inchangé.
- GS01 à GS06 PASS, GN01 et GN02 détectés, sous Docker chez François.
- Statut final au mieux « VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER » ; jamais de validation stationnelle,
  pédologique ou botanique.

## 6. Hors périmètre

Chargement des unités de stations en base ; évaluation de la clé ; diagnostic stationnel ; aptitude essence × station ;
toute règle ou tout seuil ; avis du CRPF (s'il arrive, il remplacera la décision par
`corpus.supersede_manager_decision()` puis une nouvelle décision datée).

## 7. Question à François (une seule)

| # | Question | Recommandation |
| --- | --- | --- |
| Q1 | Enregistrer DC3-01 comme décision du gestionnaire (option A), sans nouvelle table, la structure dédiée attendant le diagnostic stationnel ? | **Oui.** |

## 8. Réalisation (2026-12-10)

- `tooling/e2e/combes-decision-dc301.sql` : décision DC3-01 enregistrée par `corpus.record_manager_decision()`, code
  `COMBES_GUIDE_STATIONS`, date d'effet 2026-12-10, rôle `foret_app`, contexte du gestionnaire pilote.
- `tooling/e2e/combes-decision-dc301-observe.sql` : observation JSON sans identifiant ni horodatage.
- `tooling/e2e/combes-chain.sh` : étape 7 après tous les exports et calculs ; `rebuild-combes-dev.sh` en hérite.
- `tooling/e2e/check_e2e.py` : GS01 à GS06 et GN01, GN02 (altérations de l'observation) ; référence dorée non régénérée.
- Aucune migration, aucun fichier de `data/` modifié, `combes-sources.sha256` inchangé.
- Essai préalable sur une base jetable (propriété seule) : décision enregistrée, audit présent.
- Contrôle local (conteneur lancé par l'assistant, **pas une validation Docker**) : `run-combes-e2e` **34/34 PASS**
  (CE01 à CE21 et CE90 à CE94 inchangés, GS01 à GS06, GN01, GN02), auto-contrôle du harnais **4/4 PASS** ; preuves
  `evidence/local-5dc3c-2026-12-10/`.
- **Docker de l'utilisateur** (2026-12-10, fin 11:23:56Z, commit `661de72`) : `run-combes-e2e` **34/34 PASS**, harnais
  **4/4 PASS** ; preuves `evidence/docker-postgis-5dc3c-2026-12-10/`. Statut : VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ
  SOUS DOCKER.
