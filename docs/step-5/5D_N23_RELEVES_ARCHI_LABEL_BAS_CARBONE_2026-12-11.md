# 5D-N23 — Relevés : guide de la méthode ARCHI et méthode boisement du Label bas-carbone

## Décision

Deux documents publics téléchargés la nuit du 11/12 (lots 5D-N1b), relevés tels qu'écrits : UNREVIEWED, activation
NONE ; rien n'est appliqué aux Combes.

| Fichier (`sources/corpus/inventory/`) | Document | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-web-cnpf-archi-guide-vitalite.statements.json` | Évaluer la vitalité des arbres, guide de la méthode ARCHI (CNPF) | 4 | 2 |
| `fr-web-cnpf-label-bas-carbone-boisement-2025.statements.json` | Label bas-carbone, méthode boisement, version 3bis (CNPF, 21/07/2025) | 6 | 1 |

- **ARCHI** : la méthode est surtout visuelle ; seuls ses repères chiffrés sont relevés (délai de 2 à 3 ans après une
  perturbation, chicot au-delà de 3 cm, 20 arbres dominants par placette, très gros bois au-delà de 67,5 cm). Aucune
  classe de vitalité n'est attribuée ; les clés d'une page restent hors relevé (limite de l'auto-contrôle notée en
  5D-N7).
- **Label bas-carbone** : définitions et conditions d'une méthode de certification volontaire pour le boisement de
  terres non boisées (10 ans au moins sans forêt, 0,5 ha au moins, 30 ans d'engagement, conditions de mélange selon la
  surface, résineux à plus de 10 m d'un cours d'eau). Ni règle de gestion ni condition réglementaire (AMB-L) ; calculs
  de carbone non relevés.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n23-2026-12-11/controles-locaux.txt`](evidence/local-5d-n23-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les deux relevés (14/14) ; auto-contrôle 18/18 sur chacun. Non exécuté dans `run-5da` (N1-Q4).
