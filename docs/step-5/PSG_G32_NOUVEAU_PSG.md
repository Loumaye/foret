# PSG-G32 — Écran « Nouveau PSG » et plusieurs PSG sur le PC (2026-12-12, nuit)

Demande de François le 12/12 vers 2 h 10 : faire d'abord la page « Nouveau PSG », puis s'entraîner sur environ
2,5 ha de chênes. Maquette 8 (quatre étapes) ; accord le 12/12 à 2 h 16 (« bah vas-y alors »). Exécution **locale**,
PAS Docker.

## Changements

- **Accueil** : la tuile « Nouveau PSG » ouvre l'écran de création ; la carte « PSG en rédaction » liste tous les PSG
  du PC (`data/psg-liste.json`, hors git) avec un bouton « Ouvrir » ; la page demande avant de quitter des changements
  non enregistrés.
- **Étape 1, la forêt** : nom, case « entraînement », propriétaire laissé anonyme.
- **Étape 2, les parcelles** : commune cherchée par son nom ou son code INSEE (geo.api.gouv.fr, nom tapé seulement),
  parcelle par section et numéro ou par un clic sur la carte (IGN, API Carto cadastre) ; carte sur photo aérienne, avec
  cadastre ou plan IGN au choix (tuiles gardées dans `data/fonds-nouveau`) ; surface boisée reprise de la contenance,
  corrigeable par l'utilisateur (sa déclaration).
- **Étape 3** : première et dernière année, méthode d'inventaire (placettes, comptage en plein, description à vue),
  choisies par l'utilisateur ; l'appli ne fixe ni la durée ni la méthode.
- **Étape 4, préparation** (`tooling/psg/nouveau.py`) : dossier `data/<forêt>/psg-<date>/` jamais écrasé ; parcelles
  telles que reçues de l'IGN ; reconstruction minimale ; **une seule unité de gestion** (toute la forêt), sans type de
  peuplement ; puis, étape par étape avec les outils existants : relief, plans, géologie et climat (si les données du
  département sont sur le PC, sinon « à compléter » avec motif), enjeux, hauteurs LiDAR, brouillon et fiche v1 vides,
  `saisie.json`. Une étape qui échoue est marquée « à compléter » ; rien n'est inventé.
- **Brouillon sans inventaire** (`build_psg_docx.py`) : `--inventory` devient facultatif ; sans lui, « Inventaire : pas
  encore fait » ; unités sans type : « Types de peuplement : pas encore distingués ». Le brouillon des Combes est
  produit par le même code qu'avant (bloc seulement mis en retrait).
- Écran Peuplements : message clair quand la forêt n'a encore aucun type.

## Limites connues

- Le découpage en unités et la liste des types de peuplement ne se font pas encore dans l'appli.
- Règles du SRGS : celles de Bourgogne-Franche-Comté seulement (autre région signalée « à compléter »).
- Données de référence départementales (géologie BRGM, fiches Météo-France) : seulement celles déjà sur le PC (71).

## Vérifications (locales)

- Tests `tooling/psg` : 145/145 ([preuves](evidence/local-psg-g32-2026-12-12/README.md)), dont 11 nouveaux
  (`test_nouveau.py`, services publics simulés).
- Essai complet à l'écran, dossier de données d'essai : commune Sainte-Hélène, parcelles A 7 et A 12 par référence,
  A 11 par un clic sur la photo aérienne, surface boisée corrigée, période 2027-2046, placettes ; les sept étapes de
  préparation faites (réseau réel), ouverture du nouveau PSG, tous les écrans ouverts, brouillon refait depuis
  l'appli, retour aux Combes par la liste.
