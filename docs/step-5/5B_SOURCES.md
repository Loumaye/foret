# Étape 5B — Provenance des sources officielles

**Passage Docker du 2026-10-04 (chez l'utilisateur).** Les 16 fichiers déjà épinglés ont été retéléchargés et sont
identiques (observation `docker_chain_fetch` ajoutée). Les 3 fichiers du COG 2026 ont été observés pour la première fois
(`docker_first_fetch`) ; leurs empreintes figurent maintenant dans le verrou du dépôt, toujours `observed`. Ces fichiers,
recopiés dans l'environnement de travail, ont permis d'exécuter localement la chaîne réelle.

**Passage Docker du 2026-10-05 (chez l'utilisateur).** Les trois CSV du COG 2026 ont été hachés, mis de côté, puis
réellement retéléchargés par `run-5b` depuis leur URL INSEE, et trouvés strictement identiques (SHA-256
`d903566d9c0d263389d279baea6761917b7460749a07bec8ba37dd8f2ff7d98a`, `513900ca23edc682ef9b912d7bfc317129eac3a7d71ff19bc22b40ea4838e6eb`,
`7be1153de3a63df48fa0ca77f8490c8a0c5c9c4eb12f5cec1ca7f70b0237b1d3`) ; les copies mises de côté ont ensuite été supprimées.
La chaîne a ajouté une observation `chain_fetch` (2026-10-05) dans la **copie** du verrou produite en résultat
(`evidence/docker-postgis-5da-2026-10-05/5b/sources.lock.after-fetch.json`). Le verrou canonique `sources/corpus/sources.lock.json` a ensuite été mis à jour (décision de l'utilisateur, 2026-10-05) : l'observation `chain_fetch` du 2026-10-05, recopiée telle quelle depuis la copie du verrou du passage Docker, a été ajoutée aux seules entrées `cog-2026-region`, `cog-2026-departement`, `cog-2026-commune` ; SHA-256, tailles, URL et statut (`observed`) inchangés ; aucune validation humaine (`validated_by`, `validated_at` restent vides). Cette mise à jour persiste une
observation réellement obtenue ; elle ne fabrique aucune preuve. Une observation concordante n'est pas une validation humaine.

**Empreintes.** Toutes les empreintes du verrou `sources/corpus/sources.lock.json` (schéma v2) sont **OBSERVED** :
- calculées le 2026-10-04 sur les octets téléchargés depuis l'URL indiquée, dans le navigateur du poste de
  l'utilisateur (`fetch` puis SHA-256 WebCrypto) ;
- l'environnement de travail n'a aucun accès réseau à ces sites ;
- **aucune n'est VALIDATED** : seul un humain fait passer une entrée à `validated` (`validated_by`, `validated_at`), à la
  main, dans le verrou.

**Re-téléchargement.** La chaîne Docker télécharge de nouveau chaque fichier et refuse tout écart de taille ou de SHA-256.
Pour une observation concordante, elle ajoute une ligne `chain_fetch` au verrou recopié en résultat, sans changer le
statut. Les fichiers du COG, sans empreinte préalable, y sont ajoutés en `observed` (`first_fetch`).

**Conservation.** Les fichiers ne sont pas versionnés : ils restent dans `data/corpus/<lot>/` (hors git).

### Lot `fr-bfc-srgs-2023`

| Clé | Fichier | Éditeur | URL | Octets | SHA-256 | Last-Modified | Observation | Référence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bfc-arrete-2023 | arrete-srgs-bfc-joe-2023-12-14.pdf | CNPF Bourgogne-Franche-Comté (copie de la publication au JORF) | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2024-05/Arr%C3%AAt%C3%A9%20SRGS-JOE%20du%2014%20d%C3%A9cembre%202023.pdf | 146482 | `d54586e37fa861141270636e146544a287c65cdc455d1e998782a61c4cce0398` | Thu, 02 May 2024 12:26:09 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-srgs-2023 | srgs-cnpf-bfc-version-web.pdf | CNPF Bourgogne-Franche-Comté | https://cloud.cnpf.fr/index.php/s/zSoRJy2foXArkwz/download | 31407210 | `6484747ad4bc1377cd93e227372197c6da161d911a0bde10824ca5c19aace37d` | Mon, 10 Aug 2026 07:10:15 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-01 | annexe-01-greco-essences.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-08/Annexe%201%20GRECO%20et%20leurs%20essences.pdf | 400709 | `3e3b012a967c1fb1fbdc45a0dda04eb84b7827b176aeaa87ba9dd6c453251a33` | Wed, 05 Aug 2026 11:17:33 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-02 | annexe-02-verte-natura-2000.pdf | CNPF Bourgogne-Franche-Comté | https://cloud.cnpf.fr/index.php/s/jPpMDqwSkjjigdN/download | 1984196 | `76b0eed32724c70453e8f8d998ee6fc17871fbc415693b997bb18f01c2379048` | Fri, 31 Jul 2026 07:38:56 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-03 | annexe-03-verte-si-sc.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-07/Annexe%20Verte%20SI-SC%20-%20WEB.pdf | 2318892 | `ba6aae59728a6d31d2956fb7aef7f2330894caea321e4f0ca777cbea6131a2bf` | Fri, 24 Jul 2026 07:59:14 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-04 | annexe-04-verte-amh.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-08/Annexe%20Verte%20AMH%20-%20%20WEB.pdf | 1145364 | `dc11d81d5dea65b7dc361708215f568924d85cf175d2a7284213ae9e8b69bb75` | Mon, 24 Aug 2026 09:16:47 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-05 | annexe-05-verte-spr.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-08/Annexe%20Verte%20SPR%20-%20%20WEB.pdf | 1097640 | `755b0449e34bf8a1afea06fc112b4f1052a8fdbe2ddf3b10404dc9b06b7dd5d4` | Mon, 24 Aug 2026 09:23:28 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-06 | annexe-06-verte-app.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-07/Annexe%20Verte%20APP%20-%20%20WEB.pdf | 1560683 | `34c810fa0e68b0ea52b630e4eac854bce7b4f62cc0e030939a2beb8236ecffce` | Thu, 23 Jul 2026 09:34:05 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-07 | annexe-07-verte-pnf.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-07/Annexe%20Verte%20PNF%20-%20WEB_0.pdf | 1944647 | `d238837dcf5996f818ac09292cb8ab982ee984021ffada465a24938c58f2bc9f` | Fri, 24 Jul 2026 07:40:42 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-08 | annexe-08-traitements-sylvicoles.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-08/Annexe%208%20Traitements%20Sylvicoles.pdf | 1086168 | `bce687a377a78114ddda3343c08b4d0a5cc11350de5a006e0713339c0b9e41c0` | Wed, 05 Aug 2026 11:15:21 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-09 | annexe-09-glossaire.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-08/Annexe%209%20Glossaire.pdf | 380829 | `7fe5adf587ac0ac73a5a417342a272a111ba1fecfab9af1534cdbda9cbbd5ae1` | Wed, 05 Aug 2026 11:13:44 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-10 | annexe-10-organismes.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-08/Annexe%2010%20Organismes%20de%20r%C3%A9f%C3%A9rences%20et%20partenaires.pdf | 953064 | `6afadefc623f205205ad037feaca3a4cc06dd091dc7080aeac3ffbe6e92e1b1d` | Wed, 05 Aug 2026 11:11:28 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-11 | annexe-11-communes-par-greco.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-08/Annexe%2011%20Liste%20des%20communes%20par%20GRECO.pdf | 1003897 | `b1860c7737d599f3b4edf7cb38e94364c83341b1527aa7ae9f91aa595dcb01aa` | Wed, 05 Aug 2026 11:09:30 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-annexe-12 | annexe-12-bilan-anciens-srgs.pdf | CNPF Bourgogne-Franche-Comté | https://bourgognefranchecomte.cnpf.fr/sites/bourgognefranchecomte/files/2026-08/Annexe%2012%20Bilan%20d%27application%20anciens%20SRGS.pdf | 791656 | `2312e3c51f62f65504c840dd48401e731215b5a9cc07c00684529ef635cd974c` | Wed, 05 Aug 2026 11:07:13 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |
| bfc-raa-2026-127 | recueil-bfc-2026-127-recueil-des-actes-administratifs.pdf | Préfecture de la région Bourgogne-Franche-Comté (recueil des actes administratifs) | https://www.prefectures-regions.gouv.fr/bourgogne-franche-comte/bourgogne-franche-comte/irecontenu/telechargement/140189/1020950/file/recueil-bfc-2026-127-recueil-des-actes-administratifs.pdf | 10850418 | `315f66b3a7d1195dcbd530acef005eb5c6d5f52a490b6f6f71bc03548e1d9770` | — | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |

### Lot `fr-ign-ser-2011`

| Clé | Fichier | Éditeur | URL | Octets | SHA-256 | Last-Modified | Observation | Référence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| ign-if26-ser | IF_SER_web.pdf | IGN — Inventaire forestier | https://inventaire-forestier.ign.fr/IMG/pdf/IF_SER_web.pdf | 7851133 | `fecf4de4152ddf9239b2e1ee54f7638eb852e3642020c29d9a446b115b4bfb5e` | Wed, 06 Nov 2024 09:25:40 GMT | browser_webcrypto, 2026-10-04 | **OBSERVED** (non validée) |

### Lot `fr-cog-2026`

| Clé | Fichier | Éditeur | URL | Octets | SHA-256 | Last-Modified | Observation | Référence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| cog-2026-region | v_region_2026.csv | INSEE | https://www.insee.fr/fr/statistiques/fichier/8740222/v_region_2026.csv | — | — | — | aucune | à observer au premier téléchargement Docker |
| cog-2026-departement | v_departement_2026.csv | INSEE | https://www.insee.fr/fr/statistiques/fichier/8740222/v_departement_2026.csv | — | — | — | aucune | à observer au premier téléchargement Docker |
| cog-2026-commune | v_commune_2026.csv | INSEE | https://www.insee.fr/fr/statistiques/fichier/8740222/v_commune_2026.csv | — | — | — | aucune | à observer au premier téléchargement Docker |

### Empreintes COG 2026 observées par le passage Docker

| Clé | Octets | SHA-256 | Observations | Statut |
| --- | --- | --- | --- | --- |
| cog-2026-region | 1245 | `d903566d9c0d263389d279baea6761917b7460749a07bec8ba37dd8f2ff7d98a` | docker_first_fetch | observed |
| cog-2026-departement | 6076 | `513900ca23edc682ef9b912d7bfc317129eac3a7d71ff19bc22b40ea4838e6eb` | docker_first_fetch | observed |
| cog-2026-commune | 3565935 | `7be1153de3a63df48fa0ca77f8490c8a0c5c9c4eb12f5cec1ca7f70b0237b1d3` | docker_first_fetch | observed |

## Pages officielles consultées (texte)

| Page | Ce qui en est tiré | Date |
| --- | --- | --- |
| https://bourgognefranchecomte.cnpf.fr/gestion-durable-des-forets/la-reglementation/le-schema-regional-de-gestion-sylvicole-srgs | liste et liens des annexes ; « approuvé par le ministre l'agriculture le 4 novembre 2023, est entré en application le 15 avril 2024 » ; statut annoncé des annexes vertes | 2026-10-04 |
| https://bourgognefranchecomte.cnpf.fr/actualites/le-nouveau-srgs-bfc-desormais-applicable | « rentré en application depuis le 15 avril 2024 » (actualité du 16/04/2024) | 2026-10-04 |
| https://bourgognefranchecomte.cnpf.fr/les-annexes-vertes | annexe Natura 2000 « en cours d'approbation » ; autres annexes vertes approuvées (sans référence d'acte) | 2026-10-04 |
| https://bourgognefranchecomte.cnpf.fr/gestion-durable-des-forets/la-reglementation/les-anciens-srgs-de-bourgogne-et-de-franche-comte | existence des anciens SRGS et de leurs fichiers (non inventoriés) | 2026-10-04 |
| https://www.prefectures-regions.gouv.fr/bourgogne-franche-comte/bourgogne-franche-comte/Documents-publications/Recueils-des-actes-administratifs/Recueils-des-actes-administratifs-Bourgogne-Franche-Comte-2026 | liste des recueils ; recueils n° 112, 116, 119, 120, 122, 125, 126, 127, 129, 130, 135 parcourus ; **acte trouvé au n° 127** | 2026-10-04 |
| https://www.insee.fr/fr/information/8740222 | COG au 1er janvier 2026 (publié le 24/02/2026), URL des fichiers | 2026-10-04 |

## Notices officielles Légifrance (sans fichier)

Ces notices ont été vérifiées **par l'utilisateur, le 2026-10-04, depuis un autre accès**. L'environnement de travail
reçoit toujours un refus (403) de Légifrance. Aucun fichier n'a été téléchargé et aucune empreinte n'existe pour ces
documents (`source_verification = official_notice`).

| Document | Identifiant | URL | Données vérifiées |
| --- | --- | --- | --- |
| Arrêté du 4 novembre 2023 portant approbation du schéma régional de gestion sylvicole de la région Bourgogne-Franche-Comté | JORFTEXT000048560346 | https://www.legifrance.gouv.fr/jorf/id/JORFTEXT000048560346 | JORF n° 0289 du 14/12/2023, texte n° 35, NOR AGRT2326580A |
| Arrêté du 16 juin 2026 portant approbation de l'annexe au schéma régional de gestion sylvicole des forêts privées de la région Bourgogne-Franche-Comté relative aux sites classés et inscrits | JORFTEXT000054283717 | https://www.legifrance.gouv.fr/jorf/id/JORFTEXT000054283717 | titre, date |
| Arrêté du 16 juin 2026 portant approbation de l'annexe au schéma régional de gestion sylvicole des forêts privées de la région Bourgogne-Franche-Comté relative aux arrêtés préfectoraux de protection de biotopes, des sites d'intérêt géologique et des habitats naturels | JORFTEXT000054283693 | https://www.legifrance.gouv.fr/jorf/id/JORFTEXT000054283693 | titre, date |
| Arrêté du 16 juin 2026 portant approbation de l'annexe au schéma régional de gestion sylvicole des forêts privées de la région Bourgogne-Franche-Comté relative au Parc national de forêts | JORFTEXT000054283704 | https://www.legifrance.gouv.fr/jorf/id/JORFTEXT000054283704 | titre, date |

Le fichier `bfc-arrete-2023` (copie CNPF) reste conservé avec son SHA-256, comme document distinct
(`FR-BFC.SRGS.2023.ARRETE.COPIE-CNPF`, `copy_of` vers la notice officielle).

## Accès refusés à l'environnement de travail (aucun contournement tenté)

- Légifrance (notices et PDF du JO) : les notices ci-dessus sont vérifiées par l'utilisateur, pas par l'environnement.
- Fichiers CSV du COG sur insee.fr : refusés à l'outil de lecture ; ils seront téléchargés par la chaîne Docker.
- Pages DRAAF Bourgogne-Franche-Comté et préfectures départementales.

## Contenu vérifié dans les fichiers (navigateur, pdf.js 4.0.379), avant la chaîne

| Fichier | Vérification | Résultat |
| --- | --- | --- |
| bfc-arrete-2023 (3 p.) | structure | p. 1 = reproduction du texte publié au JORF du 14/12/2023 (texte 35 sur 178) ; pp. 2-3 = texte non daté, non signé |
| bfc-arrete-2023 | 5 citations de métadonnées (pied de page JORF, titre, NOR, approbation, entrée en vigueur) | toutes sur la seule p. 1, retrouvées par pdf.js puis par pdftotext (passage Docker) ; p. 1 seule déclarée citable |
| bfc-arrete-2023 | disposition d'abrogation des arrêtés de 2006 | présente p. 1, mais non citée sur fichier : coupure « Franche-/Comté » non restituée à l'identique par pdftotext ; citée sur la notice Légifrance |
| bfc-srgs-2023 (112 p.) | approbation | p. 1 seule ; empreinte identique sur deux téléchargements (2026-10-04) |
| bfc-annexe-02 (16 p.) | statut | p. 1 : « approuvée par arrêté du Ministre de la Transition Écologique du xx/xx/xxxx » |
| bfc-annexe-03, -06, -07 | mention d'approbation | p. 1 : « … du Ministre de la Transition Écologique du 16/06/2026 » |
| bfc-annexe-04, -05 | mention d'approbation | p. 1 : « … par arrêté préfectoral du 24/07/2026 » |
| bfc-annexe-11 (30 p.) | communes du cas pilote | p. 25 (page imprimée 25), sous « Massif central » |
| bfc-raa-2026-127 (210 p.) | arrêté N° DRAAF/SREAF-2026-11 | p. 1 : « RECUEIL DES ACTES ADMINISTRATIFS N°BFC-2026-127 PUBLIÉ LE 12 AOÛT 2026 » ; p. 202 : page de titre ; p. 203 : texte, visa de l'arrêté du 4/11/2023, art. 1er, « Fait à Dijon, le 24/07/2026 Original signé » |
| ign-if26-ser (8 p.) | SER du PSG | p. 5 : « G23 », « Morvan et Autunois » |
