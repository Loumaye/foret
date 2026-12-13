# PSG-G78 — RTG / CBPS (adhésion au CBPS de Bourgogne-Franche-Comté, parcelles pour un RTG)

Demande de François du 13/12/2026 (« Crée-moi la partie et les pages RTG CBPS. Renseigne-toi dessus. Télécharge tous
les documents dont tu as besoin et crée-moi les pages qui en découlent. »). Exécution locale, pas une validation Docker.

## Ce que disent les textes (sources téléchargées hors Git, `data/corpus/`)

- `fr-bfc-cbps-2026/cbps_cnpf_bfc_2026.pdf` : Code des bonnes pratiques sylvicoles de Bourgogne-Franche-Comté, approuvé
  par arrêté préfectoral du 9 avril 2026 (16 pages ; arrêté : `arrete_approbation_cbps_bfc_2026-04.pdf`). Adhésion de
  10 ans auprès du CNPF BFC, réservée aux forêts sans obligation de PSG ; formulaire avec état de la forêt, fiche de
  gestion par type de peuplement, programme de coupes et travaux, plan de situation, carte des peuplements ;
  présomption de garantie de gestion durable (L.124-2) ; Natura 2000 : charte ou contrat en plus. 13 fiches (1.1, 1.2,
  1.3, 2.1, 3.1, 4.1, 4.2, 4.3.2, 5.1, 5.2, 5.3, 5.5.1, 5.5.2), limites du SRGS (coupes rases 2 / 4 / 10 ha,
  diversification 30 % au-delà de 4 ha…), diamètres d'exploitabilité.
- `fr-bfc-cbps-2026/cbps_formulaire_2023-04.pdf` : formulaire d'adhésion du CNPF BFC (modèle national, 1° à 8°) ;
  `cbps_modele_national_programme_coupes_travaux.pdf` : même modèle (OFME).
- RTG : page du CNPF BFC (13/12/2026) : RTG élaborés par des coopératives ou des experts, agréés par le CNPF ; adhésion
  par un OGEC ou un contrat d'expert ; 4 RTG de coopératives agréés en BFC (CFBL, COFORET, FORÊT D'ICI, UNISYLVA). Aucun
  RTG de BFC trouvé en ligne ; `fr-rtg-exemples/formulaire_rtg_rhone_alpes_coforet.pdf` (autre région) sert d'exemple
  de structure du tableau des parcelles.

Relevé des règles (hors Git) : `data/reglementaire-lecture-ia/cbps-bfc-2026.json` (schéma `cbps-reference@1`, lecture IA,
non vérifiée, statut DRAFT, avec la page de chaque règle).

## Ce que fait l'application

- Accueil : le bouton « RTG / CBPS » ouvre l'écran (avant : « à venir »).
- Dossiers gardés sur le PC (`data/cbps/<dossier>/dossier_vN.json`, une version par enregistrement) ; parcelles
  reprises, au choix, d'un PSG du PC (cadastre, surfaces boisées déclarées).
- CBPS : 1° adhésion (année de signature), 2° adhérent (facultatif, reste sur le PC), 3° parcelles (type de peuplement,
  fiche parmi celles que le CBPS donne pour ce type, Natura 2000), 4° objectifs, 5° programme de coupes et travaux
  (nomenclature du formulaire) ; rappel des règles des fiches choisies, des diamètres, des limites, des pièces.
- Contrôles d'après les règles écrites (`cbps.check`) : à corriger / à vérifier / pour information ; ce qui dépend du
  terrain (pente, capital sur pied) est « à vérifier », jamais conclu ; sans relevé des règles : non évaluable.
- Word : demande dans l'ordre du formulaire (pièce jointe « sur papier libre »), notes pour le rédacteur à la fin ;
  RTG : tableau des parcelles à remettre à la coopérative ou à l'expert.
- L'application ne dépose rien.

## Limites

- Relevé du CBPS non vérifié par un humain ; formulaire officiel du CNPF à utiliser pour le dépôt.
- Seuil d'obligation de PSG non codé (à vérifier dans le Code forestier pour la propriété entière).
- Options sylvicoles des RTG non connues (documents des coopératives non publics) : saisies telles que l'organisme les donne.
- Plans de localisation et des peuplements : pas encore produits par cet écran.
