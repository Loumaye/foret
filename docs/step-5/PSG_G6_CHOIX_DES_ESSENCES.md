# PSG-G6 — Choix des essences par unité de gestion (guide de stations) — 2026-12-10

**Statut : LOCAL UNIQUEMENT (non intégré à une campagne Docker), brouillon NON VALIDÉ ; relevé du guide NON VÉRIFIÉ.**

Étape 6 de l'ordre validé par François le 2026-12-10. Accord de François (2026-12-10, 17:41) : guide du Morvan conservé
(décision DC3-01) ; relevé des tableaux d'essences par l'assistant ; consultation de ClimEssences.

## 1. Relevé du guide (hors Git)

`data/stations-lecture-ia/morvan-2015-choix-essences.json` : pour les 13 unités stationnelles, essences conseillées, possibles
et à éviter (objectif « production ligneuse ») et conseillées (objectif « valeur patrimoniale »), notes de tableau, page.
Régime du cadrage 5D-C3a (Q4 lecture visuelle, Q5 ouvrage protégé : usage personnel, export bloqué sans autorisation) ;
schéma `unit_species_choice` du § 7 de `5D_C3A_CADRAGE_GUIDES_STATIONS_BFC.md`. À vérifier par François avant usage.

## 2. Saisie et génération

- Fiche de saisie : feuille « Stations », une ligne par unité de gestion (code, type de peuplement, surface préremplis) ;
  le rédacteur y inscrit le n° d'unité stationnelle qu'il attribue (clé du guide, relevés) et l'objectif prépondérant.
- Générateur : rubrique **5.5 « Choix des essences par unité de gestion (complément au formulaire) »** : pour chaque unité
  avec station, les listes du guide telles qu'écrites, les notes, la page, la mention hors aire de validité et « lecture IA,
  NON VÉRIFIÉ ». Refus listés : unité inconnue, n° absent du guide, objectif non reconnu. Rubrique remplie seulement si toutes
  les unités ont une station et si le relevé est marqué vérifié.
- L'application ne détermine pas la station, ne classe pas les essences et ne croise pas encore ces listes avec le milieu
  (relief, roche, climat) : un tel croisement demanderait des règles validées.

## 3. Climat futur

ClimEssences : pas de données téléchargeables repérées, droits réservés (mentions légales) ; non intégré. Avis à saisir par
le rédacteur avec sa source.

## 4. Contrôles

PG01–PG26 : 26/26 en local ; aller-retour Excel. Preuves : `evidence/local-psg-g6-2026-12-10/`.
