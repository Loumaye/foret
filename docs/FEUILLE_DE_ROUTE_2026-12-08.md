# Feuille de route de l'Appli PSG — 2026-12-08

Demandée par François le 2026-12-08 (« tu penses que le projet sera fini dans combien de temps ? »). Ce document est une
**estimation** de l'assistant, pas un engagement ni une décision : l'ordre des lots reste à valider par François, lot par lot
(CLAUDE.md). Statuts de référence : `docs/step-5/STATUS.md`.

## Hypothèses de l'estimation

- Un lot = environ **une demi-journée** de travail de l'assistant (développement, tests, mutations, campagne locale), plus
  **environ 1 h 10** de campagne Docker de François. Rythme observé du 07 au 08/12 : 2 à 4 lots par jour.
- Les durées ci-dessous sont des **ordres de grandeur** ; elles ne comptent pas les blocages extérieurs (§ « Blocages »), qui
  peuvent arrêter une étape quel que soit le rythme.
- Le module flore est **très loin d'être terminé** ; aucune validation scientifique, juridique ou réglementaire n'est simulée.

## Ce qui est fait (chaîne métier, § A du récapitulatif)

Foncier, parcelles, UG versionnées (D1) ; inventaire au compas, protocoles, cubage complet avec catalogue, écorce, barèmes
personnels, restitution et fichiers Excel (D2a, D2b.1, D2c lots A → H2, validés sous Docker) ; sol (observations, pente,
restitution : C1, C2a, C2b2a, C2c, C2d, C2e) ; corpus réglementaire SRGS BFC en brouillon (5B, 5C) ; références CNPF Douglas
et chênes blancs (5D-A) ; sécurité inter-organisations (S1) ; premiers pas flore (B0).

## Phases restantes

| # | Phase | Contenu | Estimation | Dépend de |
|---|---|---|---|---|
| 1 | **Finir le cubage** | volume dans la fiche de martelage (M2 : martelage et échelle en base, cubage par la méthode choisie) ; groupes de la 0011 en suggestions ; image Docker hors ligne ; échelles de qualité (la sienne + modèles de norme) | 1 à 2 jours | R-08 (François) pour le libellé du volume |
| 2 | **Inventaire complet** (D2b.2 → D2b.5) | relascope, pente, campagnes et placettes permanentes, métriques de peuplement | 3 à 5 jours | décisions de protocole |
| 3 | **Diagnostic des peuplements** (5D-D3) | densité, structure, capital, stade… avec seuils **sourcés** (aucun seuil inventé) ; surface de référence de strate | 3 à 5 jours | sources des seuils ; décisions D-10, D-28 |
| 4 | **Sol et station** (C2b2b, C3) | levée des verrous pédologiques, station diagnostiquée | 3 à 6 jours | **droits** Bruand, D-19, RP 2008 (demandes non envoyées) |
| 5 | **Flore** (B1) | corpus forestier complet (herbacées manquantes), écologie des espèces, indications stationnelles | plusieurs semaines | **licences** TAXREF et CNPF ; données GRECO / SER ; validation botanique humaine |
| 6 | **Références techniques et aptitude** (5D-A3, 5D-E) | schéma des références, aptitude essence × station × peuplement | 1 à 2 semaines | phases 3 à 5 ; sources CNPF |
| 7 | **Contraintes réglementaires et environnementales** | zonages (Natura 2000, sites…), correspondance communes ↔ SER | environ 1 semaine | **couche officielle** SER ↔ communes (B16 / B34) |
| 8 | **Moteur sylvicole** | objectifs du propriétaire, scénarios, itinéraires, coupes et travaux, calendrier | 2 à 3 semaines | phases 3, 6, 7 ; **relecture humaine** des règles SRGS (toutes en brouillon) |
| 9 | **Rédaction du PSG** | document conforme au modèle attendu, pièces, cartes, annexes | 1 à 2 semaines | phase 8 ; modèle de PSG du CRPF BFC |
| 10 | **Interface** (5D-F) | écrans de saisie et de consultation (aujourd'hui : fichiers et lignes de commande) | 2 à 4 semaines | choix technique à décider |
| 11 | Suivi et autres régions | suivi d'exécution du PSG ; un lot par SRGS régional | plus tard | `SRGS_FRANCE_ROADMAP.md` |

**Total (développement seul)** : de l'ordre de **2 à 4 mois** au rythme actuel pour une application complète sur les
Combes ; davantage si les droits, licences et relectures humaines tardent.

## Recommandation : un premier PSG des Combes plus tôt

Viser d'abord un **PSG des Combes de bout en bout**, même incomplet, en restituant clairement « NON ÉVALUABLE » (avec le motif)
ce qui est bloqué par des droits ou des données manquantes (flore, certains calculs de sol), plutôt que de terminer chaque
phase à 100 %. Ordre proposé : phases 1 → 2 (partiel) → 3 → 7 → 8 → 9, puis compléter 4, 5, 6 et 10. Ordre de grandeur :
**4 à 6 semaines** pour un premier PSG brouillon généré par l'application. Ce choix d'ordre est à valider par François.

## Ordre retenu après échange avec François (2026-12-08)

**François a refusé** la restitution de la flore en « NON ÉVALUABLE » : la flore sera faite correctement avant le premier
PSG. Il dispose des scans des pages de fin de l'ouvrage de flore ; usage **personnel, non professionnel** ; il demandera les
autorisations, ouvrage par ouvrage, quand l'application sera à peu près fonctionnelle, en vue d'une éventuelle
commercialisation.

Conséquences :
- la phase 5 (flore) entre dans le chemin du premier PSG, qui s'allonge de quelques semaines ;
- toute donnée tirée d'un ouvrage protégé porte ses droits (usage personnel, non diffusable, non commercialisable, autorisation
  à demander), l'ouvrage, l'édition et la page ; l'export en est bloqué tant que l'autorisation n'est pas enregistrée ; la
  liste des ouvrages à autoriser est produite par l'application ;
- méthode déjà décidée en 5D-B0 (octobre 2026) : l'assistant lit dans les scans les seules informations fonctionnelles
  (écogramme, groupes écologiques…), sans recopier ni texte ni dessins, et François vérifie ; corpus propre à l'application ;
- l'ordre exact des autres phases reste à valider par François.

## Blocages extérieurs connus (indépendants du temps de développement)

- Droits sur des sources : pédologie (Bruand, D-19, RP 2008), flore (TAXREF, CNPF), statut des droits Schaeffer.
- Données officielles manquantes : correspondance SER ↔ communes (B16 / B34).
- Relecture humaine habilitée des règles SRGS et CNPF (toutes DRAFT / candidate).
- Décisions métier de François : R-08 (nature du volume) et celles des phases suivantes.
