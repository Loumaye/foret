# PSG-G49 — Réponses rédigées dans le PSG (automatique, manuel, corrigé) et rubrique 2.1 rédigée par l'application (12/12/2026)

Statut : **implémenté, testé localement (196 tests, aucune exécution Docker)**. Demande de François du 12/12/2026
(« toutes mes réponses soient reprises, reformulées et correctement écrites dans le PSG … un mode automatique … ou bien
un mode manuel … modifiable à n'importe quel moment … la partie sylvoécorégion … directement rédigée par l'application »).

## 1. Texte de chaque réponse dans le PSG

- Avant : le brouillon imprimait chaque question en gras puis la réponse brute.
- Désormais : le brouillon imprime un texte rédigé, sans la question. Trois modes par réponse, choisis dans l'écran
  Rubriques (boutons « Automatique », « Manuel », « Corrigé à la main ») et gardés dans la fiche (feuille « Saisie »,
  nouvelles colonnes E « Mode dans le PSG » et F « Texte pour le PSG ») : ils suivent les versions de la fiche.
  - **Automatique** (par défaut, `redaction.py`) : mise en forme déterministe, hors ligne. Majuscules de début de
    phrase, point final, espaces de la typographie française, « % » et « ha » espacés, apostrophes manquantes
    (« d oeuvre » → « d'œuvre »), « oeuvre » → « œuvre », lignes en tirets ou courtes → liste, paragraphes gardés.
    Réponse courte : phrase d'introduction tirée de la question (« Plan de chasse : … »). Réponse négative
    (« aucun », « sans objet »…) : phrase négative prévue pour la question. **Aucun mot de la réponse n'est retiré,
    aucune information ajoutée** (test `test_nothing_added_nothing_removed`). L'orthographe et le style ne sont pas
    corrigés : il faudrait pour cela un modèle de langue (voir § 4).
  - **Manuel** : la réponse va dans le PSG telle qu'écrite.
  - **Corrigé à la main** : le texte de la colonne F va dans le PSG ; il est pré-rempli avec le texte automatique et
    modifiable à tout moment. Un texte corrigé vide est refusé à l'enregistrement.
- La source sous chaque rubrique dit le mode : « mise en forme par l'application », « reprise telle quelle » ou
  « texte corrigé par le rédacteur ».
- Écran : sous chaque question, le texte qui ira dans le PSG, recalculé pendant la frappe (`/api/rediger`).
- Les réponses brutes restent utilisées telles quelles par les calculs et contrôles (aucun changement).
- Une ancienne fiche sans colonnes E et F est lue : toutes ses réponses sont en mode automatique.

## 2. Rubrique 2.1 rédigée par l'application

`region_forestiere.py` assemble la rubrique à partir de trois sources citées dans le brouillon :

1. **Grande région écologique de chaque commune** : annexe 11 du SRGS BFC 2023 (corpus, lecture seule), relue
   mécaniquement par `srgs_communes.py` → `tooling/psg/srgs_bfc_2023_communes_greco.json` (3 645 communes, 8
   départements, empreinte du PDF gardée). Contrôles : Granges → Domaine semi-continental ; Châtel-Moron,
   Sainte-Hélène, Autun → Massif central. Commune introuvable : « À COMPLÉTER » avec motif.
2. **Sylvoécorégion de la forêt** : fichier `milieu/localisation_ser.json` de la forêt (hors Git), relevé par
   l'assistant sur la couche officielle LANDCOVER.SYLVOECOREGIONS de la Géoplateforme (lecture visuelle des tuiles,
   **lecture IA, non vérifiée**). La Géoplateforme ne sert que des tuiles d'image pour cette couche (pas de WFS, pas
   d'interrogation ponctuelle) : l'application ne sait donc pas localiser seule une nouvelle forêt ; elle le dit.
   - Bois d'entraînement V2 (Granges) : **C51 « Saône, Bresse et Dombes »**, environ 2 km à l'est de la limite avec C20.
   - Domaine des Combes : **G23 « Morvan et Autunois »** (enclave, note DC3-01 du 10/12), région forestière IFN
     « Clunisois » (PSG existant).
   - Une SER dont la lettre ne correspond pas à la grande région de la commune est signalée.
3. **Présentation du secteur** : résumé par l'assistant du SRGS 2023, partie I, § 1.2 (page citée), pour G23
   (§ 1.2.4.1, p. 30), C51 (§ 1.2.2.2 c, p. 25-26), C20 (§ 1.2.2.1 f, p. 24) et B92 (§ 1.2.1.5, p. 20), marqué
   « lecture IA, à relire ». Autre SER : présentation « À COMPLÉTER ».

Région forestière nationale (IFN) : aucune liste des communes par région forestière dans les documents fournis ; elle
reste « À COMPLÉTER » sauf si la localisation la donne (Combes).

Branchement : argument `--region` de `build_psg_docx.py` ; ajouté (avec sauvegarde `saisie.N.json`) aux
configurations de V2 et des Combes ; nouvelle étape « Région forestière (rubrique 2.1) » dans la préparation d'une
forêt créée dans l'appli (`nouveau.py`), relançable depuis le tableau de bord. Le texte s'affiche aussi en tête de
la rubrique 2.1 de l'écran Rubriques ; les réponses de l'utilisateur à 2.1 s'y ajoutent.

## 3. Vérifications

- 196 tests unitaires (12 nouveaux dans `test_redaction.py`, `test_pg09` étendu aux trois modes).
- Brouillons de V2 (fiche v18) et des Combes (fiche v49) produits dans un dossier temporaire : 2.1 rédigée avec ses
  sources ; réponses en phrases. Correction faite après relecture : une ligne de source vide en 2.1 quand seule la
  rubrique rédigée par l'application était présente.
- Écran Rubriques sur V2 : texte 2.1, aperçu automatique de 4.2, passage en « Corrigé à la main » pré-rempli ; rien
  n'a été enregistré dans la fiche de François.

## 4. Limites et suite possible

- Le mode automatique ne corrige ni l'orthographe ni la grammaire (exemple réel : « quand t'a elle », « laissé
  place »). Une vraie reformulation demanderait un modèle de langue (Claude par l'API Anthropic) : texte des réponses
  envoyé hors du PC, clé d'accès, coût par rédaction. Question posée à François ; rien n'est branché.
- Les localisations SER sont des lectures IA à relire ; la description des SER se limite aux quatre secteurs
  ci-dessus.
