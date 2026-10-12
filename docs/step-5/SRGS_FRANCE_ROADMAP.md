# Intégrer tous les SRGS de France : méthode

Bourgogne-Franche-Comté est le premier jeu réel de validation, pas un cas codé en dur. Ce document décrit comment
ajouter chaque autre SRGS avec les mêmes outils, sans modifier le code.

## 1. Principe : un lot par SRGS régional

Pour un SRGS, on écrit un manifeste `sources/corpus/lots/fr-<region>-srgs-<année d'approbation>.json` (schéma
`corpus-lot-v1`, voir `fr-bfc-srgs-2023.json`). Il contient :

| Élément | Contenu attendu | Où le trouver (sources officielles) |
| --- | --- | --- |
| SRGS en vigueur | fichier PDF, titre et édition tels qu'écrits | site de la délégation régionale du CNPF |
| Acte d'approbation | arrêté ministériel : titre, NOR, date, JORF | Légifrance (JORF) ; copie CNPF ou DRAAF éventuellement |
| Annexes | chacune en document propre, `parent` = SRGS | CNPF régional |
| Annexes vertes (Natura 2000, sites, monuments, etc.) | document propre, statut juridique (`in_force` / `draft_text` si l'approbation est en cours), mention d'approbation citée dans l'annexe | CNPF régional |
| Actes d'approbation des annexes vertes | document `approval_act` propre, avec son fichier, quand l'acte est retrouvé ; lien `approved_by` depuis chaque annexe ; sinon mention seule, sans faux document | arrêtés ministériels : JORF / Légifrance ; arrêtés préfectoraux : recueil des actes administratifs de la préfecture de région (exemple BFC : RAA n° BFC-2026-127) |
| Glossaire | document `glossary` (les termes viennent plus tard, relus) | annexe du SRGS |
| Dates de vigueur | `in_force_from` / `in_force_to` avec leur justification (`date_basis`) | article d'entrée en vigueur de l'arrêté ; communication officielle |
| Versions précédentes | documents `repealed` ou `superseded` ; liens `supersedes` (plusieurs si fusion de régions) | article d'abrogation de l'arrêté ; pages « anciens SRGS » |
| Territoire | `default_territories` résolu dans le COG par le libellé tel qu'écrit | COG INSEE (lot `fr-cog-<année>`) |
| SHA-256 | empreinte **observed** inscrite au verrou ; **validated** seulement après relecture humaine (`validated_by`, `validated_at`) | téléchargement vérifié |
| Statut de vérification de la source | `verified_official_source`, `official_copy` (lien `copy_of` vers l'original), `official_notice` (notice Légifrance / JORF sans fichier), `secondary_official_mention`, `metadata_only` (jamais de fichier, page ou empreinte inventés) | qualification humaine, justifiée en note |
| Provenance | URL, page d'accueil, éditeur, date de récupération, notes | — |
| Citations de métadonnées | texte attendu, unique sur une page du fichier | le fichier lui-même |

## 2. Procédure pour une région

1. **Identifier** le SRGS en vigueur à partir de l'arrêté d'approbation (JORF) et de la page du CNPF régional. Si
   plusieurs versions existent, on les enregistre toutes, on relie les remplacements et on écrit dans le manifeste
   pourquoi l'une est retenue. Aucun choix silencieux.
2. **Vérifier** les dates : approbation, publication, entrée en vigueur, abrogation des anciens SRGS, règle transitoire
   des PSG déjà déposés. Chaque date porte sa justification.
3. **Contrôler le manifeste** hors réseau : `tooling/corpus/corpus_lot.py lint <lots>`.
4. **Récupérer et épingler** chaque fichier : `tooling/corpus/corpus_lot.py fetch <lot> --pin-missing --date AAAA-MM-JJ`,
   ou observation indépendante comme pour BFC. Les empreintes restent `observed` ; le verrou est versionné.
5. **Citer** les métadonnées : on choisit des textes uniques sur une page du fichier (la chaîne refuse 0 ou plusieurs
   pages). Un fichier composite (publication JORF + texte non daté, par exemple) se cite sur la page qui fait foi.
6. **Préparer et charger** : `bash tooling/corpus/run-5b.sh` avec `CORPUS_LOTS="fr-cog-2026 … fr-<region>-srgs-<année>"`.
   Les contrôles B00–B41 et l'auto-contrôle SB01–SB09 doivent être verts.
7. **Valider les empreintes** (humain) : passer chaque entrée relue de `observed` à `validated` dans le verrou.
8. **Relecture humaine** : transcription par un humain réel, puis vérification et validation par une seconde personne
   réelle. Le statut ACTIVE n'arrive qu'après.

## 3. Points nationaux à traiter avant la généralisation

| Point | Pourquoi | Piste |
| --- | --- | --- |
| COG historique (régions d'avant 2016, communes fusionnées) | rattacher les anciens SRGS à leur territoire réel ; appliquer la règle transitoire | fichiers « depuis 1943 » et mouvements de communes du COG INSEE (lot dédié, validités datées) |
| Couche des sylvoécorégions (IGN) | relations SER ↔ communes, en `within` seulement quand l'inclusion est établie, sinon `intersects` sans extension de portée | données géographiques de l'Inventaire forestier (IGN) et contours communaux officiels, calcul sous PostGIS, méthode documentée |
| GRECO | les SRGS les utilisent (annexes par GRECO) ; écart « 10 » / « 12 » à éclaircir | publications IGN et texte de chaque SRGS |
| Outre-mer et Corse | documents de cadrage éventuellement différents | à établir région par région, sans transposer le modèle métropolitain sans preuve |
| Annexes vertes | approuvées par des actes distincts, parfois après le SRGS | un document par annexe, lien `approved_by` vers l'acte quand il est disponible |
| Fichiers rediffusés | un fichier peut changer sans nouvelle édition (cas du SRGS BFC, régénéré en 2026) | l'écart d'empreinte fait échouer la chaîne : enregistrer une nouvelle édition, ne jamais écraser l'ancienne |

## 3 bis. Date de dépôt d'un PSG et choix du SRGS

Le SRGS applicable à un PSG dépend de sa **date de dépôt**, à cause des règles de transition des arrêtés d'approbation.
Il ne dépend pas de sa période d'application. Le système distingue toujours trois choses :

- le **fait** : déposé à telle date, ou non déposé ;
- l'**intention** : un dépôt prévu, jamais enregistré comme un dépôt ;
- le **scénario** : un dépôt hypothétique, servant à tester la sélection.

La fonction `corpus.candidate_documents(lieu, date, …)` est un diagnostic. Appliquer une règle transitoire reste du
ressort de 5E.

## 4. Pistes repérées pendant 5B (non vérifiées, à confirmer)

- Le CNPF annonce la signature de neuf SRGS en 2023 : https://www.cnpf.fr/actualites/signature-de-9-schemas-regionaux-de-gestion-sylvicoles
- Des arrêtés du 4 novembre 2023 existent aussi pour d'autres régions, par exemple les Pays de la Loire
  (https://www.legifrance.gouv.fr/jorf/id/JORFTEXT000048560361) et Auvergne-Rhône-Alpes
  (https://www.legifrance.gouv.fr/jorf/id/JORFTEXT000048560367) d'après les résultats de recherche. Leur contenu n'a pas
  été consulté.
- Grand Est : arrêté du 14 juin 2024 (https://www.legifrance.gouv.fr/jorf/id/JORFTEXT000049765320), d'après les
  résultats de recherche.
- Normandie : page de la DRAAF sur le nouveau SRGS
  (https://draaf.normandie.agriculture.gouv.fr/forets-privees-nouveau-schema-regional-de-gestion-sylvicole-srgs-de-normandie-a3098.html).

Ces liens servent seulement de point de départ. Aucune de ces informations n'est chargée ni considérée comme établie.

## 5. Critères d'acceptation d'un lot régional

- Contrôles `check_5b.py` tous verts, BLOCKED justifiés, INFO relus (empreintes épinglées au premier téléchargement).
- Aucune règle, aucun seuil, aucun terme créé par le lot.
- Non-régression complète : base, spatial, Combes 26/26, harnais 4/4, auto-contrôle 5B 9/9.
- `lint` sans erreur ; empreintes relues et passées en `validated` avant toute activation.
- Documents `SOURCES` et `DOCUMENTS_REELS` du lot rédigés : trouvé, chargé, non vérifié.
