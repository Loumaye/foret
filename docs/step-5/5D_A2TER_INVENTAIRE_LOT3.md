# 5D-A2 ter — Inventaire documentaire des guides CNPF, lot 3 : peuplier, épicéa de Sitka, pin maritime, noyers, pin d'Alep, sapins, mélèzes, épicéa commun, robinier

Date : 2026-12-09. **Statut : inventorié ; contrôles locaux dans le conteneur PASS (run-5da, run-5b, run-4d,
`evidence/local-5da-a2ter-lot3-2026-12-09/`) ; Docker de l'utilisateur **PASS** le 2026-12-09 (`evidence/docker-5da-a2ter-lot3-2026-12-09/`) : validé pour le
périmètre technique testé, non validé juridiquement.**

## 1. Décision et point de départ

- Suite de la demande de François du 2026-12-09 (inventorier les 15 autres guides CNPF, guide par guide, une campagne
  Docker par lot). Lot 1 validé sous Docker et fusionné sur `main` ; lot 2 commité sur `feat/5da-a2ter-lot2`, Docker de
  François à faire. Cette branche part du lot 2 : elle ne peut être fusionnée qu'après lui.
- Lot 3 = les neuf derniers guides (37 pages). Fichiers verrouillés et validés sous Docker le 2026-12-08 (5D-A1 bis,
  étape A).
- Méthode : celle des lots 1 et 2 (relevés par itinéraire, page, ligne et colonne, extrait exact ≤ 300 caractères
  vérifié dans son cadre, classe, valeurs écrites, dimensions, pictogramme, force telle qu'écrite, répétitions,
  ambiguïtés).

## 2. Choix de conduite (pris par l'assistant, réversibles, signalés ici)

1. **Un fichier d'inventaire par guide**, codes document `PE` (peuplier), `ES` (épicéa de Sitka), `PM` (pin maritime),
   `N` (noyers), `PA` (pin d'Alep), `SP` (sapins), `M` (mélèzes), `EC` (épicéa commun), `R` (robinier). Vocabulaire
   hérité de l'inventaire 5D-A2, jamais redéfini.
2. **Ambiguïtés** : codes existants réutilisés (DA-01, DA-02, DA-07, DA-08, DA-09, DA-10, DA-11, DA-15, DA-16, DA-19) ; DA-35
   (contextes A / B sans critère mesurable) étendu au peuplier et aux mélèzes ; quatorze nouvelles ambiguïtés,
   **DA-43 à DA-56**.
3. **Deux sigles dans un guide (mélèzes)** : « M » (mélèzes hors aire naturelle) et « ME » (mélèze d'Europe dans son
   aire). La fiche « I1 » du sigle ME reçoit la clé `I1E`, avec variante d'écriture déclarée par page (code `I1`) et
   texte de structure (`I1`, `ME`), sur le modèle de `I1H` (châtaignier hybride, lot 1). Même procédé pour la fiche
   « I1b » du robinier (clé `I1B`).
4. **Intitulés sur deux lignes (robinier I1 et I8)** : dans la couche texte, le nom scientifique s'intercale entre les
   deux lignes de l'intitulé ; l'intitulé est relevé sous la forme de sa seconde ligne, la première étant déclarée en
   texte de structure (note de l'itinéraire).
5. **Texte invisible (mélèzes I12, p. 5-6)** : onze zones déclarées (`hidden_text_as_found`), mécanisme du lot 2
   inchangé.
6. **Changement d'outillage (D11)** : la couche texte du peuplier (p. 1) contient un « mot » unique qui renferme des
   espaces (« x  entretiens »). D11 (couverture du texte) découpe désormais un tel mot en ses morceaux avant de chercher
   leur couverture ; un mot sans espace est traité exactement comme avant. Aucune autre vérification modifiée,
   auto-contrôle inchangé (26 altérations).

## 3. Interdits rappelés

Aucune règle, aucun seuil, aucune recommandation transcrits en base ; rien d'ACTIVE ni de validé ; aucune conversion
(t/ha, stères, circonférence → diamètre, kg/ha de graines…) ; aucun territoire rattaché au COG ; aucun itinéraire
rattaché aux Combes ; aucune ambiguïté résolue ; aucune validation sylvicole simulée. Extraits privés (dépôt non
public), PDF hors Git (`data/`).

## 4. Résultat

| Guide | Pages | Itinéraires | Relevés | Valeurs chiffrées | Contrôles D01–D12 (local, mots extraits) |
| --- | ---: | --- | ---: | ---: | --- |
| Peuplier (`PE`) | 2 | I1 | 72 | 28 | 12/12 PASS |
| Épicéa de Sitka (`ES`) | 2 | I1 | 69 | 40 | 12/12 PASS |
| Pin maritime (`PM`) | 2 | I1 | 86 | 55 | 12/12 PASS |
| Noyers (`N`) | 4 | I1, I12 | 127 | 56 | 12/12 PASS |
| Pin d'Alep (`PA`) | 4 | I1, I3 | 104 | 47 | 12/12 PASS |
| Sapins (`SP`) | 4 | I1, I3 | 112 | 66 | 12/12 PASS |
| Mélèzes (`M`) | 6 | I1, I1E, I12 | 157 | 76 | 12/12 PASS |
| Épicéa commun (`EC`) | 6 | I1, I2, I3 | 151 | 58 | 12/12 PASS |
| Robinier (`R`) | 7 | I1, I1B, I5, I8 | 171 | 103 | 12/12 PASS |
| **Total** | **37** | **19** | **1 049** | **529** | |

Contrôles des inventaires des lots 1 et 2 relancés avec l'outil modifié (mots extraits) : 12/12 PASS chacun, résultat
inchangé. Tests locaux du changement D11 : l'outil précédent échoue sur le peuplier (« x  entretiens » non couvert) ;
l'outil modifié le passe ; si l'on retire les relevés qui couvrent ces mots, D11 échoue à nouveau (mots non couverts),
de même que D09 (renvoi devenu orphelin).

Documents de revue générés (ne pas modifier à la main) : une synthèse et un registre par guide
(`5D_A2TER_<GUIDE>_SYNTHESE.md`, `5D_A2TER_<GUIDE>_REGISTRE.md`). Aides de saisie conservées hors Git dans
`data/travail/g/`.

## 5. Ambiguïtés nouvelles ou étendues (aucune n'est résolue)

| Code | Guide | Objet |
| --- | --- | --- |
| DA-35 (étendue) | PE, M | Contextes A / B « station moyenne » / « station productive », sans critère mesurable |
| DA-43 | PE | I1 : circonférences de passage de phase placées sur la seule sous-ligne B |
| DA-44 | ES | I1 : âge de passage Éducation → Amélioration « Env. 15 ans » (p. 1) / « 6-15 ans » (p. 2) |
| DA-45 | PM | I1 : densités d'Installation et d'Éducation dans un encadré unique entre les sous-lignes A et B |
| DA-46 | N | I1 : hauteurs et âges placés entre les sous-lignes A et B |
| DA-47 | N | I12 : rattachement des consignes « Hauteur de la végétation spontanée… » (p. 4) à la situation Accrus ou Reboisement |
| DA-48 | PA | I1 : âge de passage Éducation → Amélioration « 30-50 ans » (p. 1) / « 35-50 ans » (p. 2) |
| DA-49 | SP | Diamètre d'exploitabilité écrit de plusieurs façons (40 cm à 60-65 cm ; 40-45 cm à 60-65 cm ; 40 à 65 cm) |
| DA-50 | M | I1 : densité de Récolte « entre 150 et 200 t/ha » placée entre les sous-lignes A et B |
| DA-51 | M | I1 p. 2 : diamètres de Récolte écrits « 50 m » et « 40 m » |
| DA-52 | M | I1E (ME) : case commune A + B de Récolte différente entre p. 3 et p. 4 |
| DA-53 | EC | Surface terrière visée en futaie irrégulière « entre 20 et 30 » (p. 3, 5) ou « entre 15 et 30 m²/ha après coupe » (p. 4, 6) |
| DA-54 | R | I1, I1b : contextes A / B définis par l'objectif de production (piquets / bois d'œuvre) ; seul critère d'écartement écrit : hauteur < 10 m à 10 ans ou forme défectueuse |
| DA-55 | R | I5, I8 : « milieux pauvres » / « milieux riches », « stations riches » sans critère mesurable |
| DA-56 | R | I8 p. 6 : « tiges/an » (p. 7 « tiges/ha ») et « Diamètre de la futaie de 100 à 150 tiges/ha » |

DA-16 (rappel réglementaire) cité par le peuplier, le pin maritime, les mélèzes et le robinier ; DA-19 (renvoi vers une
fiche absente) par les noyers, les mélèzes et l'épicéa commun.

Particularités notées sans ambiguïté créée (dans la note du relevé) : fautes reproduites telles qu'écrites (mélèzes
« d'ensemensement », épicéa commun « statilisateurs » et « Dans la cas », robinier « reparti », « Veillez ») ; robinier
I1b « Passage de 3 000 à 600 ou 400 tiges/ha » (choix non précisé) ; robinier I8 « de 20 et 25 ans » (p. 6) contre « de
20 à 25 ans » (p. 7) ; robinier « pourriture du pied » (I1, I1b) contre « du cœur » (I8) ; épicéa commun I3 « entre 20 à
25 % » ; renvois « I3_EC » et « I3_M » ; pictogrammes doubles signalés « lecture incertaine » (DA-01).

## 6. Critères d'acceptation

- `inventory_5da.py check` sur chacun des neuf guides : D01–D12 PASS dans le conteneur (poppler du runner) ;
- auto-contrôle de l'inventaire 5D-A2 : **26/26** ; inventaires 5D-A2, hêtre, lots 1 et 2 : 12/12 avec l'outil modifié ;
- non-régression : run-5c (empreintes figées 12/12), 5D-A1 10/10, run-5b 290/290, Combes 26/26, garde dendro ;
- Docker de François PASS (run-5da puis run-5b) avant toute fusion sur `main`, après celle du lot 2.

## 7. Suite

Relecture par François des synthèses et des ambiguïtés DA-43 à DA-56. Fin de l'inventaire des 15 guides : ensuite,
proposition de cadrage pour les nouveaux dossiers « Psg données » (aucun travail avant ton accord).
