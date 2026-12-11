# 5D-N14 — Relevés contrôlés : documents de gestion durable, estimer et vendre ses bois (CNPF IFC, nuit du 11/12/2026)

## Décision

Fiches techniques Gestion 3 et 21 du CNPF Île-de-France Centre-Val de Loire (2023). **UNREVIEWED, activation NONE** ;
aucune conclusion juridique ; aucun montant fiscal, aucune cotisation ni aucun prix relevé (fiches 1 et 21) ; le tarif
Chaudé n'est cité que par son nom, sans aucune table (consigne du lot H). Les fiches 1 et 2 (premiers pas,
présentation de la délégation) n'apportent pas d'énoncé utile au-delà de ceux de la fiche 3 : non relevées.

| Fichier (`sources/corpus/inventory/`) | Fiche | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-web-ifc-documents-gestion-durable.statements.json` | 3, les documents de gestion durable | 8 | 2 |
| `fr-web-ifc-estimer-vendre.statements.json` | 21, estimer et vendre ses bois | 8 | 3 |

Points à relire :

- **Seuils du PSG** : la fiche écrit le PSG obligatoire à partir de 20 ha (d'un seul tenant, ou en cumul des parcelles de
  plus de 4 ha d'une même commune et des communes limitrophes) et le PSG volontaire à partir de 10 ha ; mais son tableau
  de la page 1 garde « Entre 10 et 25 ha » pour le RTG et le CBPS (AMB-S, borne 25 ha probablement héritée de l'ancien
  seuil). Non tranché : relire le texte en vigueur.
- **Mètre cube apparent** : les coefficients (0,6 à 0,8 m³ réel par stère de bûches de 1 m ; 1,25 et 1,43 stère pour
  50 et 33 cm) sont relevés tels qu'écrits, sans facteur de conversion activé (AMB-V).

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n14-2026-12-11/controles-locaux.txt`](evidence/local-5d-n14-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les deux relevés (14/14) ; auto-contrôle 18/18 sur chacun. Non exécuté dans `run-5da` (N1-Q4).
