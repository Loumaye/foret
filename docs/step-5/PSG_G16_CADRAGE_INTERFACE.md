# PSG-G16 — Interface du PSG : poste de travail local (CADRAGE, 2026-12-11)

**Statut : proposé le 2026-12-11 vers 17 h (Paris), après l'accord de François sur la suite (« vas-y on fait comme tu
dis », 16 h 54 : finir le PSG des Combes, puis l'interface). Maquettes d'abord : aucune ligne de code avant qu'il les ait
vues. Accepté par sa règle permanente (« prends toujours les meilleures décisions et prends-les tout seul ») pour la partie
cadrage et maquettes ; François peut l'arrêter ou le modifier à tout moment.**

## 1. Point de départ

- Ce qui existe déjà à l'écran : le serveur local du lot G9a (`tooling/psg/saisie.py` + `saisie.html`, bibliothèque
  standard, `127.0.0.1` seulement, jeton, nouvelle version de fiche à chaque enregistrement) avec les onglets Itinéraires,
  Coupes, Travaux, Flore, Sol, le panneau des contrôles du SRGS et le bouton « Produire le brouillon ».
- Ce qui passe encore par des commandes ou par Excel : les réponses des 27 rubriques (dont les données personnelles :
  page de signature, 1.1, annexe 1), les stations, l'état d'avancement du PSG, et la production des autres documents
  (tableaux officiels du CNPF du lot G15, fiche de terrain des lots G12-G13).
- La voie retenue au lot G9 reste valable : des écrans simples tout de suite, l'application complète (`apps/web`,
  `apps/api`, base de données, comptes) restant l'horizon de la phase 10. Les écrans lisent la fiche Excel et en écrivent
  une nouvelle version ; les outils existants continuent de la lire.
- Correctif fait au passage (hors git) : `data/combes/psg-2026-12-10/saisie.json` pointait sur la fiche v18 sans
  `--nomenclature` ; un brouillon produit depuis l'écran aurait perdu la 4.4 validée. Il pointe maintenant sur la fiche
  v20, le manifeste v23 et `classement_v3.json`.

## 2. Proposition : trois écrans de plus dans le même serveur

1. **Tableau de bord** (page d'accueil) : les 27 rubriques du formulaire avec leur état lu dans le manifeste du dernier
   brouillon (remplie, partielle, à compléter), ce qui manque pour chacune en une ligne et **qui doit agir** (toi, le
   terrain, l'assistant) ; la version de la fiche et du brouillon ; les validations obtenues (4.4, tableaux CNPF,
   règles du SRGS) et celles qui manquent.
2. **Rubriques** : la question et la réponse de chaque rubrique (feuille « Saisie » de la fiche), avec la source ; saisie
   et correction à l'écran ; les données personnelles s'y tapent et ne quittent pas le poste. Les stations (choix par
   unité) dans le même écran (ancien lot G9b).
3. **Documents** : produire et ouvrir le brouillon Word, les tableaux officiels du CNPF et la fiche de terrain pour la
   version enregistrée ; chaque document indique de quelle version de la fiche il vient, et n'est jamais écrasé.

Les onglets existants (itinéraires, coupes, travaux, flore, sol, contrôles) ne changent pas.

## 3. Garde-fous

- Mêmes protections que G9a : `127.0.0.1`, contrôle de `Host`, jeton, corps limité, aucune ressource externe.
- L'écran ne valide rien : il affiche les états calculés par les outils et les validations écrites dans les fichiers.
- Aucune règle, aucun seuil, aucune formule ne change ; aucune donnée ne quitte le poste.
- L'assistant ne tape jamais les données personnelles : il prépare la case, François la remplit.
- Brouillon et tableaux des Combes identiques octet pour octet tant que la fiche ne change pas.

## 4. Étapes et critères d'acceptation

1. **Maquettes** (ce jour) : tableau de bord, rubriques, documents, sur les données réelles des Combes (fiche v20,
   brouillon v23). Critère : François les a vues et dit ce qu'il garde ou change.
2. **Réalisation** (après son retour) : tests du serveur (état du tableau de bord lu depuis le manifeste, saisie d'une
   réponse écrite dans une nouvelle version sans toucher au reste, documents produits sans écrasement, refus sans jeton) ;
   les 88 tests existants passent ; essai complet sur une copie de la fiche des Combes.
3. Preuves locales dans `docs/step-5/evidence/local-psg-g16-…/` ; exécution locale, PAS une validation Docker.

## 5. Hors périmètre

Carte interactive, comptes et accès à distance, base de données, autres forêts que celle de la configuration, assistant
intégré (côté agent dans l'application) : lots ultérieurs de la phase 10.

## 6. Réalisation (2026-12-11, soirée) — exécution locale, PAS une validation Docker

François a vu les maquettes, a demandé une interface plus professionnelle, puis a approuvé la nouvelle version
(« oui vasy »). Réalisé dans le serveur du lot G9a, sans dépendance nouvelle :

- `tooling/psg/saisie.py` : état du tableau de bord (rubriques et chapitres lus dans le manifeste du brouillon le plus
  récent de la fiche ouverte ou d'une version antérieure, avec mention « à jour » ou non ; ce qui manque et qui doit agir ;
  programme, types de peuplement, validations lues dans les fichiers) ; réponses des rubriques et stations par unité
  enregistrées dans une nouvelle version de la fiche ; production du brouillon, des tableaux du CNPF
  (`tableaux_cnpf.py`) et de la fiche de terrain (`terrain.py`) pour la fiche enregistrée, dans un fichier temporaire
  renommé ensuite, jamais par-dessus un document existant ; liste de tous les documents (dossier de la fiche et dossiers
  « anciens » de la configuration) et ouverture par numéro seulement. Clés de configuration facultatives :
  `manifest_form` (fiche dont vient le manifeste de la configuration) et `documents` (`tableaux`, `terrain`, `anciens`).
- `tooling/psg/saisie.html` : menu latéral (tableau de bord, rubriques, itinéraires, coupes, travaux, flore, sol,
  documents), thème clair et sombre, adresse propre à chaque écran (`#tableau`, `#rubriques`, `#documents`…), toujours
  sans aucune ressource externe. Les cases des données personnelles (SIG-1, 1.1-1) portent la mention « donnée
  personnelle » : François les remplit, l'assistant jamais.
- Tests : `tooling/psg` 94/94 (88 existants, 6 nouveaux : tableau de bord, rubriques, enregistrement des réponses et des
  stations, documents jamais écrasés, reconnaissance des documents, routes HTTP).
- Essai sur une copie de la fiche des Combes : brouillon, tableaux et fiche de terrain produits depuis l'écran identiques
  octet pour octet au brouillon v23, au classeur v2 et à `terrain.py` lancé à la main ; une réponse de test enregistrée
  en v21, la v20 intacte et le reste de la fiche inchangé.

Preuves : [evidence/local-psg-g16-2026-12-11/](evidence/local-psg-g16-2026-12-11/README.md). Reste ouvert : le retour
de François à l'usage ; les données personnelles (SIG, 1.1, annexe 1) et la campagne de terrain (2.4, 5.5).
