# PSG-G9 — Écrans de saisie simples (cadrage, 2026-12-10)

## 1. Décision

Le 10/12 (vers 23 h 45, heure de Paris), le propriétaire demande « mtn on fait quoi », puis « tu penses c'est quoi le mieux ».
Deux voies lui sont présentées pour l'objectif 3 de la feuille de route (phase 10, « Interface », choix technique ouvert) :
des écrans simples tout de suite, ou l'application complète prévue (`apps/web`, `apps/api`, Docker, base de données). La
voie retenue est la première, l'application complète restant l'horizon de la phase 10 (5D-F). Les écrans ne remplacent pas
la fiche Excel : ils la lisent et en écrivent une nouvelle version, que les outils existants continuent de lire.

## 2. Périmètre du lot G9a

- Un serveur local `tooling/psg/saisie.py` (bibliothèque standard de Python seulement, aucune installation), qui écoute
  uniquement sur `127.0.0.1` et sert une page `tooling/psg/saisie.html` (sans ressource externe : ni CDN, ni police, ni
  appel réseau hors du serveur local).
- Trois écrans : **itinéraires** (une ligne par unité de gestion : classe, itinéraire avec l'avis de la matrice du SRGS,
  groupe d'essences, dernière coupe, tiges d'avenir, G, observations), **coupes** et **travaux** (ajout, modification,
  suppression de lignes, listes du lexique CNPF, filtre).
- Un panneau **Contrôles** recalculé à chaque modification, avec exactement les calculs du brouillon (fonction
  `srgs_checks` extraite de `render_propositions`, brouillon des Combes identique octet pour octet avant et après) : lignes
  à corriger (`validate_programme`), écarts aux règles validées, propositions de coupes (avec un bouton pour en faire une
  ligne de coupe, taux laissé à fixer), non évaluables avec leur motif, rotations par unité, visites diagnostic calculées.
- **Enregistrer** écrit une NOUVELLE version de la fiche (`…_vN+1.xlsx`), jamais d'écrasement ; les réponses des
  rubriques et les stations sont recopiées telles quelles ; relecture de contrôle avant de rendre le fichier visible.
- **Produire le brouillon** lance `build_psg_docx.py` puis le contrôle PSG-G1 sur la version enregistrée, avec un nom
  propre à cette version ; un brouillon déjà produit pour une version n'est pas refait.
- Un fichier de configuration par forêt (`data/…/saisie.json`, hors git) donne les chemins ; au démarrage, la dernière
  version de la fiche est ouverte.

## 3. Hors périmètre

Saisie des réponses des rubriques et des stations (lot G9b) ; carte ; comptes, base de données, accès depuis un autre
appareil ; application complète de la phase 10. Aucune règle, aucun seuil ni aucune formule ne change.

## 4. Garde-fous

- Écoute sur `127.0.0.1` seulement ; en-tête `Host` contrôlé (127.0.0.1 ou localhost avec le port du serveur) ; jeton
  aléatoire tiré au démarrage exigé sur chaque appel `/api/` ; corps limité à 5 Mo ; politique de sécurité de contenu
  stricte sur la page.
- Aucune donnée ne quitte le poste ; aucun écrasement de fiche, de brouillon ni de journal.
- Les écrans montrent les contrôles d'après les règles que le propriétaire a validées ; ils ne valident rien eux-mêmes.
- Exécutions locales : jamais présentées comme une validation Docker.

## 5. Critères d'acceptation

1. Les 40 tests existants passent ; brouillon des Combes identique octet pour octet après l'extraction de `srgs_checks`.
2. Nouveaux tests : état lu depuis la fiche ; contrôles (ligne invalide, proposition, écart) ; enregistrement en nouvelle
   version, sans écrasement, contenu relu identique, réponses et stations conservées ; serveur HTTP (jeton absent ou
   `Host` étranger refusés, contrôles servis) ; page sans adresse externe ; brouillon produit puis non refait.
3. Essai sur la fiche v12 des Combes : mêmes nombres d'écarts, de propositions et de non évaluables que le manifeste du
   brouillon v12 ; enregistrement d'une version d'essai hors des données (copie), brouillon conforme.
4. Preuves : `docs/step-5/evidence/local-psg-g9a-2026-12-10/`.

## 6. Utilisation

Depuis la racine du dépôt, dans PowerShell : `python tooling/psg/saisie.py --config data/combes/psg-2026-12-10/saisie.json`.
Le navigateur s'ouvre sur `http://127.0.0.1:8765/` (un autre port libre si celui-ci est pris) ; Ctrl+C dans PowerShell arrête
le serveur. Ctrl+S enregistre une nouvelle version ; la page prévient avant de quitter avec des modifications non enregistrées.

## 7. Résultat du lot G9a (2026-12-10) — LOCAL UNIQUEMENT

Critères 1 à 4 remplis en local : 50/50 tests ; brouillon des Combes identique après l'extraction de `srgs_checks` ; écran et
manifeste du brouillon v12 d'accord sur tous les nombres ; essai complet sur une copie de la fiche v12 (v13 écrite, brouillon
conforme). Preuves : `evidence/local-psg-g9a-2026-12-10/`. Suite prévue : lot G9b (réponses des rubriques et stations à
l'écran).
