# PSG-G7 — Enjeux environnementaux et réglementaires d'après les services publics — 2026-12-10

**Statut : LOCAL UNIQUEMENT (non intégré à une campagne Docker), brouillon NON VALIDÉ.**

Demande de François (2026-12-10, 18:01) : que l'application analyse elle-même un maximum d'enjeux. Ordre retenu : enjeux
publics, puis règles de sylviculture pour proposer les coupes, puis écrans de saisie.

- `tooling/psg/enjeux.py` : `fetch` interroge, pour chaque parcelle cadastrale (contour IGN), IGN API Carto « nature » (Natura 2000,
  ZNIEFF 1 et 2, parcs, réserves naturelles) et « GPU » (servitudes d'utilité publique, document et zonage d'urbanisme,
  prescriptions dont espaces boisés classés et zones humides), et Géorisques par commune (rapport de risques, PPRN) ; réponses
  brutes en cache ; `summarize` rejouable hors ligne.
- Générateur : rubrique 3.3, tableau des zonages dans l'ordre du formulaire CNPF avec résultat et source, fiches INPN, urbanisme,
  risques communaux ; avertissement « absence dans une source ≠ absence en droit » ; rubrique 3.5, risque feu de forêt
  Géorisques (sans remplacer l'arrêté de classement L.132-1).
- Non couverts (questions maintenues) : forêt de protection, arrêté de biotope, réglementation des boisements, prise en compte
  dans la gestion, Natura 2000 contractuel, certification.
- Contrôles : PG01–PG27, 27/27 en local. Preuves : `evidence/local-psg-g7-2026-12-10/`.

## Complément G7b (2026-12-11) — LOCAL UNIQUEMENT

Vérification documentaire des points laissés ouverts par G7 pour les Combes, reportée dans la fiche v13 (hors git) :
classement incendie (arrêté du 6 février 2024 modifié les 20 mai 2025 et 13 avril 2026 : Saône-et-Loire ni réputée exposée
au titre de L.133-1, ni dans l'annexe 1 au titre de L.132-1), équipements DFCI, obligations de débroussaillement, arrêtés de
biotope (couches INPN de la Géoplateforme), forêt de protection (aucune servitude publiée). Réglementation des boisements :
non trouvée en ligne, renvoyée au Département. Pas de changement de code. Preuves : `evidence/local-psg-g7b-2026-12-11/`.
