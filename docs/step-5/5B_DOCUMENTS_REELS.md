# Étape 5B — Premier lot documentaire réel (SRGS applicable en Bourgogne-Franche-Comté)

**DERNIÈRE NON-RÉGRESSION DOCKER (2026-10-05)** : run-5b **290/290 PASS ; 2 BLOCKED (B16, B34 : communes ↔ SER, connus et inchangés) ; 20 INFO ; auto-contrôle 13/13**. Écart avec 2026-10-04 (287/287, 23 INFO) : les trois fichiers du COG 2026 ont été réellement retéléchargés et trouvés identiques, ce qui donne une observation indépendante concordante (`chain_fetch`) et fait passer leurs B01 de INFO à PASS. Ce n'est pas une validation humaine : les empreintes restent `observed`. Preuves : `docs/step-5/evidence/docker-postgis-5da-2026-10-05/5b/`. La ligne suivante est l'historique du 2026-10-04.

**VALIDATION DOCKER (historique, 2026-10-04)** : run-4d 459/459, spatial 21/21, search_path 18/18, spatial étape 4 7/7, Combes 26/26, harnais 4/4 ; run-5b 287/287 PASS, 2 BLOCKED (communes ↔ SER), 23 INFO, auto-contrôle 13/13 ; 19 fichiers VERIFIED, réutilisés sans retéléchargement. 5B est VALIDÉE pour le périmètre testé. Preuves : `docs/step-5/evidence/docker-postgis-5b-2026-10-04/`. Empreintes toujours `observed`.

Statut historique (2026-10-04, avant le retour des résultats Docker ; caduc — état courant : en-tête ci-dessus) : **révision 4 (après le premier passage Docker `run-5b`) — chaîne réelle PASS en local sur les fichiers téléchargés par Docker (287/287) ; à rejouer sous Docker. Non validée tant que les résultats Docker ne sont pas revenus. (Historique : chaîne réelle d'abord BLOCKED_BY_ENVIRONMENT en local, aucun
accès réseau aux sources) ; à exécuter sous Docker. Non validée tant que les résultats Docker ne sont pas revenus.**
5B reste strictement documentaire : aucune règle, aucun seuil, aucun terme, aucun itinéraire sylvicole. 5C, 5D, 5E et
le moteur sylvicole ne sont pas commencés.

Légende des statuts employés dans ce document :
- **VERIFIED** : vérifié sur une source officielle (fichier ou page de l'émetteur, contenu lu) ;
- **OBSERVED** : empreinte ou fait observé par une machine, non validé par un humain ;
- **BLOCKED** : impossible dans l'environnement actuel (source inaccessible ou absente) ;
- **UNKNOWN** : information non disponible.

## 1. Statut du PSG du Domaine des Combes : trois plans à ne jamais confondre

| Plan | Contenu | Où c'est enregistré |
| --- | --- | --- |
| **Fait historique** | Le PSG des Combes **n'a jamais été déposé** au CNPF. Il n'a été ni reçu ni instruit. | `tooling/corpus/pilot-combes.json` (`historical_status`), d'après ta déclaration du 2026-10-04 |
| **Intention** | Un dépôt était **prévu en juin 2026** et n'a pas eu lieu. On ne garde que « dépôt prévu 2026-06 » ; ce n'est jamais une date de dépôt. | même fichier (`historical_status.intention`) |
| **Scénario réglementaire pilote** | Hypothèse d'un dépôt en juin 2026 : quel SRGS aurait été applicable ? Contrôlé au 2026-06-01 et au 2026-06-30. | même fichier (`scenario`) ; contrôles B31 / B32 nommés « scénario » |

Aucune date de dépôt n'existe en base : le modèle n'a pas de champ `deposited_at`, et aucun n'est ajouté. Les données
Combes ne sont pas modifiées : le contrôle B23 vérifie l'empreinte de toutes les tables avant et après le chargement.

**Résultat du scénario.** Pour un dépôt en juin 2026, le SRGS applicable est le SRGS Bourgogne-Franche-Comté approuvé le
4 novembre 2023 et appliqué depuis le 15/04/2024. Les anciens SRGS de Bourgogne et de Franche-Comté ne régissaient que
les PSG déposés avant le 15/04/2024.

## 2. SRGS applicable et date d'application

- Il n'existe pas de « SRGS de Saône-et-Loire ». Le département 71 sert seulement à trouver sa région, par le COG INSEE.
  Le document est rattaché à la région dont le libellé COG est « Bourgogne-Franche-Comté ». Aucun code de région n'est
  écrit dans le code.
- **Document** : *Schéma régional de gestion sylvicole Bourgogne-Franche-Comté* (fichier « Version Web » du CNPF BFC).
- **Acte d'approbation** : *Arrêté du 4 novembre 2023 portant approbation du schéma régional de gestion sylvicole de la
  région Bourgogne-Franche-Comté*, NOR AGRT2326580A, JORF du 14 décembre 2023, texte 35 sur 178.
- **Fondement juridique de l'entrée en vigueur** : le texte publié dit « Le présent arrêté entrera en vigueur 4 mois après
  la date de sa publication ». **VERIFIED** (p. 1 du fichier, reproduction du texte publié).
- **Date opérationnelle : 15/04/2024**, publiée par le CNPF BFC, organisme public rédacteur du SRGS. **VERIFIED** sur deux
  pages officielles du CNPF :
  - « … est entré en application le 15 avril 2024 » (page SRGS) ;
  - « … est rentré en application depuis le 15 avril 2024 » (actualité du 16/04/2024).

  Cette date est enregistrée en `in_force_from` du SRGS et de l'arrêté, avec ses deux fondements (`in_force_basis` du
  manifeste). Ce n'est plus une hypothèse.
- **Transition** (art. 3) : les PSG déposés avant l'entrée en vigueur restent régis par l'ancien SRGS. C'est la date de
  dépôt d'un PSG, non sa période d'application, qui choisit le SRGS.

## 3. Source officielle de l'arrêté de 2023

| Élément | Valeur | Statut |
| --- | --- | --- |
| Titre exact | Arrêté du 4 novembre 2023 portant approbation du schéma régional de gestion sylvicole de la région Bourgogne-Franche-Comté | **VERIFIED** (notice Légifrance ; p. 1 de la copie CNPF ; visa de l'arrêté préfectoral N° DRAAF/SREAF-2026-11) |
| Journal officiel | JORF n° 0289 du 14 décembre 2023, texte n° 35 | **VERIFIED** (notice Légifrance ; pied de page JORF reproduit p. 1 de la copie CNPF) |
| NOR | AGRT2326580A | **VERIFIED** |
| Identifiant Légifrance | JORFTEXT000048560346 — https://www.legifrance.gouv.fr/jorf/id/JORFTEXT000048560346 | **VERIFIED par l'utilisateur** le 2026-10-04 depuis un autre accès ; Légifrance reste inaccessible à l'environnement de travail (refus 403) |
| Fichier Légifrance / PDF authentifié du JO | — | **non téléchargé** : aucun fichier, aucune empreinte |

Deux documents distincts sont chargés :

1. **`FR-BFC.SRGS.2023.ARRETE`** — l'acte officiel, enregistré en `official_notice`.
   - Provenance : la notice Légifrance (URL en `url`, identifiant, JORF n° 0289, texte n° 35, NOR).
   - **Aucun fichier, aucune empreinte.**
   - C'est l'acte visé par le lien `approved_by` du SRGS.
2. **`FR-BFC.SRGS.2023.ARRETE.COPIE-CNPF`** — la copie diffusée par le CNPF, enregistrée en `official_copy`.
   - Fichier de 3 pages, avec son SHA-256 observé.
   - Lien `copy_of` vers l'acte officiel.
   - Seule la p. 1 (reproduction du texte publié au JORF) est citable : le manifeste le déclare (`citable_file_pages = [1]`)
     et la préparation refuse toute citation résolue sur une autre page (contrôles B12P, SB12). Les pp. 2-3, texte sans date
     ni signature, ne sont citées nulle part.
   - Citations vérifiées sur ce fichier, à la p. 1 : pied de page du JORF, titre, NOR, phrase d'approbation, phrase d'entrée
     en vigueur (« … chambres d'agriculture de la région. Le présent arrêté entrera en vigueur 4 mois après la date de sa
     publication. »). Toutes ont été retrouvées par pdftotext sur la seule p. 1 lors du passage Docker.
3. **Entrée en vigueur et abrogation des anciens SRGS** : citées sur la **notice officielle** (`arrete-2023-notice-vigueur`,
   `arrete-2023-notice-abrogation`). Ce sont des citations par localisateur seul : aucune page, aucun extrait, aucun fichier,
   aucune empreinte (contrôle B12N).

**Pourquoi l'ancienne citation `arrete-abrogation` a échoué sous Docker.**

- La disposition d'abrogation **figure bien à la p. 1** (texte publié au JORF par extrait). Elle ne provient pas des
  pp. 2-3 : le texte attendu commençait par « antérieurement applicable. L'arrêté du 25 avril 2006 », forme propre à la p. 1.
  Aux pp. 2-3, « Article 4 » s'intercale entre les deux.
- À la p. 1, une coupure de ligne tombe sur le trait d'union de « Franche-/Comté ». pdftotext en mode lecture recolle les
  deux morceaux sans le trait d'union (« FrancheComté »), donc le texte attendu n'est plus retrouvé.
- Conformément à ta consigne, la recherche n'a pas été rendue plus tolérante. La citation sur fichier est supprimée, et
  l'abrogation est citée sur la notice officielle.



## 4. Annexes vertes et actes d'approbation

| Annexe | Mention dans le fichier de l'annexe (p. 1) | Acte d'approbation | Statut |
| --- | --- | --- | --- |
| 2 — Natura 2000 | « approuvée par arrêté du Ministre de la Transition Écologique du **xx/xx/xxxx** » ; le CNPF la dit « en cours d'approbation ministérielle » | aucun | `legal_status = draft_text` ; **non approuvée** ; aucun lien `approved_by` (contrôles B51 et lint) |
| 3 — Sites classés et inscrits | « … du Ministre de la Transition Écologique du 16/06/2026 » | *Arrêté du 16 juin 2026 portant approbation de l'annexe … relative aux sites classés et inscrits*, **JORFTEXT000054283717** | VERIFIED (notice Légifrance, vérifiée par l'utilisateur) ; lien `approved_by` |
| 4 — Abords de monuments historiques | « … par arrêté préfectoral du 24/07/2026 » | Arrêté N° DRAAF/SREAF-2026-11 (RAA BFC-2026-127, pp. 202-203) | VERIFIED (fichier téléchargé) ; lien `approved_by` |
| 5 — Sites patrimoniaux remarquables | « … par arrêté préfectoral du 24/07/2026 » | même arrêté préfectoral | VERIFIED ; lien `approved_by` |
| 6 — Arrêtés préfectoraux de protection | « … du Ministre de la Transition Écologique du 16/06/2026 » | *Arrêté du 16 juin 2026 portant approbation de l'annexe … relative aux arrêtés préfectoraux de protection de biotopes, des sites d'intérêt géologique et des habitats naturels*, **JORFTEXT000054283693** | VERIFIED (notice) ; lien `approved_by` |
| 7 — Parc national de forêts | « … du Ministre de la Transition Écologique du 16/06/2026 » | *Arrêté du 16 juin 2026 portant approbation de l'annexe … relative au Parc national de forêts*, **JORFTEXT000054283704** | VERIFIED (notice) ; lien `approved_by` |

Les trois arrêtés ministériels du 16 juin 2026 sont chargés comme `approval_act` en `official_notice` :

- URL Légifrance, titre exact, date d'approbation 2026-06-16 ;
- **aucun fichier ni SHA-256**, car Légifrance reste inaccessible depuis l'environnement ;
- le numéro et la date du JORF ne sont pas relevés (**UNKNOWN**).

L'arrêté préfectoral N° DRAAF/SREAF-2026-11 a, lui, été téléchargé : recueil des actes administratifs n° BFC-2026-127
du 12/08/2026, texte signé à la p. 203.

## 5. Ce que charge la chaîne (sous Docker)

| Objet | Contenu | Statut de relecture |
| --- | --- | --- |
| `ref.territory` / `ref.territory_relation` (lot `fr-cog-2026`) | toutes les régions, départements et communes (`TYPECOM = COM`) du COG au 1er janvier 2026 ; inclusions commune → département → région sourcées (URL, SHA-256) | référentiel |
| `ref.territory` (lot `fr-ign-ser-2011`) | SER G23 « Morvan et Autunois », vérifiée p. 5 de la publication IGN ; **aucune relation SER ↔ commune** | référentiel |
| `corpus.source_document` (lot `fr-bfc-srgs-2023`) | **21 documents** : SRGS ; annexes 1 à 12 (annexe 9 = glossaire, annexe 11 = communes par GRECO) ; arrêté de 2023 (notice officielle) et sa copie CNPF ; 3 arrêtés ministériels du 16/06/2026 (notices) ; arrêté préfectoral du 24/07/2026 ; anciens SRGS de Bourgogne et de Franche-Comté (métadonnées seules) | **DRAFT / candidate** |
| `source_verification` (0018) | `official_notice` (4 notices Légifrance, sans fichier) ; `official_copy` (copie CNPF de l'arrêté de 2023) ; `verified_official_source` (SRGS, 12 annexes, arrêté préfectoral) ; `metadata_only` (2 anciens SRGS) | — |
| `core.attachment` | **15 fichiers** (SHA-256 observé, taille, URL), publics ; aucun pour les 4 notices ni pour les anciens SRGS | — |
| `corpus.document_link` | SRGS `approved_by` arrêté de 2023 ; copie CNPF `copy_of` arrêté de 2023 ; SRGS `supersedes` les deux anciens SRGS ; annexes 3, 6, 7 `approved_by` leur arrêté ministériel ; annexes 4 et 5 `approved_by` l'arrêté préfectoral (**9 liens**) | — |
| `corpus.citation` | **21 citations** : **19 sur fichier**, sur une page unique résolue mécaniquement (page imprimée quand elle est vérifiable : 25 pour l'annexe 11, 203 pour le recueil), méthode `pdf_text` ; **2 sur notice officielle**, localisateur seul, sans page ni extrait, méthode `manual_transcription` | **DRAFT / candidate** |
| `corpus.reviewer_grant` | transcription du compte humain pilote seulement | — |

Relecture : un seul humain réel. Rien n'est déclaré transcrit, vérifié ou validé par l'outil, et aucun second lecteur ni
validateur n'est simulé. Les données réelles restent en DRAFT / candidate (contrôles B07, B18, B19, B20). Les comptes
synthétiques n'existent que dans les tests.

## 6. Anciens SRGS (chaîne historique)

- *SRGS de la région Bourgogne*, approuvé par l'arrêté du 10 juillet 2006.
- *SRGS de la région Franche-Comté*, approuvé par l'arrêté du 25 avril 2006.

Les deux sont abrogés à compter de l'entrée en vigueur de l'arrêté de 2023 et restent applicables aux PSG déposés avant
le 15/04/2024.

- **Provenance** : la notice officielle Légifrance JORFTEXT000048560346, via la citation de notice
  `arrete-2023-notice-abrogation`.
- La même disposition est lisible à la p. 1 de la copie CNPF, mais elle n'y est **pas** citée mécaniquement (voir § 3).
- Enregistrés en `metadata_only` : aucun fichier, aucune page, aucune empreinte, aucun territoire.
- Le nouveau SRGS porte deux liens `supersedes` vers eux.

## 7. Territoires et SER

- **Codes INSEE du cas pilote** (chaîne réelle exécutée en local sur les fichiers du passage Docker) :
  - le COG 2026 donne 71426 = « Sainte-Hélène » et 71115 = « Châtel-Moron », identiques aux libellés que tu avais
    déclarés (contrôle B30) ;
  - les données Combes ne sont pas modifiées : la décision d'origine reste enregistrée telle quelle.

- **Annexe 11** : Sainte-Hélène et Châtel-Moron (dpt 71) figurent p. 25, sous l'intitulé « Massif central ». VERIFIED.
- **SER G23** « Morvan et Autunois » : chargée d'après la publication IGN de 2011. VERIFIED.
- **Appartenance des communes à la SER G23 : BLOCKED.** Aucune relation commune → SER n'est créée : il faudrait la couche
  géographique officielle de l'IGN. Le PSG l'affirme, mais il ne fait pas autorité.
- Sémantique 5A respectée : `within`, `intersects`, contraintes ET/OU ; `intersects` n'élargit jamais une portée.
  La fonction `corpus.candidate_documents` n'utilise que l'inclusion (testée en QS04).

## 8. Généricité

Rien de propre à une région n'est dans le code SQL ou Python : codes, libellés et dates sont dans les manifestes
`sources/corpus/lots/*.json`, le cas pilote dans `tooling/corpus/pilot-combes.json`. Ajouter un SRGS régional demande
un manifeste ; la commande `corpus_lot.py lint` en contrôle la cohérence avant tout téléchargement.

## 9. Restant

| Point | Statut |
| --- | --- |
| Fichiers Légifrance (arrêté 2023, arrêtés du 16/06/2026) | non téléchargés (Légifrance inaccessible à l'environnement) : notices seules, sans empreinte |
| Numéro et date du JORF des arrêtés du 16/06/2026 ; dates d'effet des actes de 2026 | UNKNOWN |
| Publication au JORF de l'arrêté préfectoral du 24/07/2026 (prévue par son art. 3) | UNKNOWN |
| Annexe 2 (Natura 2000) | en cours d'approbation : non approuvée |
| Empreintes : toutes OBSERVED, aucune VALIDATED (validation humaine dans `sources.lock.json`) | OBSERVED |
| COG 2026 : empreintes observées au premier passage Docker (`docker_first_fetch`), reprises dans le verrou | OBSERVED (à valider par toi) |
| Communes ↔ SER G23 | **BLOCKED** |
| Fichiers et territoire des anciens SRGS ; COG historique | non chargés |
| Termes du glossaire | non chargés (avec 5C, après relecture humaine) |
| Écart « 10 » / « 12 » GRECO entre le SRGS et la publication IGN | relevé, hors périmètre |
