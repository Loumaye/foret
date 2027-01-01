# PSG-G78 — RTG / CBPS (adhésion au CBPS de Bourgogne-Franche-Comté, parcelles pour un RTG)

Demande de Loumaye du 13/12/2026 (« Crée-moi la partie et les pages RTG CBPS. Renseigne-toi dessus. Télécharge tous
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

## Lot G180 (01/01/2027) : essai de bout en bout sur une copie jetable

Parcours suivi sur une copie du dépôt (port 8791, dossiers fictifs « Bois Essai CBPS », « Bois Essai RTG 2 », repris du PSG
d'entraînement) : création, reprise du PSG, contrôles, Word, formulaire du CNPF, réouverture. Exécution locale, pas Docker.

Textes relus le 01/01/2027 : pages du CNPF BFC sur le CBPS (adhésion de 10 ans, gratuite, forêts sans obligation de PSG,
CBPS approuvé le 9 avril 2026 ; présomption de garantie de gestion durable, art. L.124-2) et sur le RTG (rédigé par une
coopérative forestière ou un expert forestier, agréé par le CNPF BFC ; engagement par adhésion à un OGEC ou contrat avec un
expert ; 4 RTG de coopératives agréés). Ce que l'application dit du RTG y est conforme (aucune mention d'un RTG rédigé par
le propriétaire). Légifrance refuse la lecture automatique : le texte en vigueur des articles du Code forestier (dont le
seuil d'obligation de PSG et le rôle éventuel de l'ONF) n'a pas été relu ; l'application n'en code rien.

Défauts corrigés :
- Natura 2000 : la case n'était jamais cochée d'après le PSG ; elle l'est maintenant quand les enjeux du PSG (IGN API Carto)
  placent la parcelle dans un site Natura 2000 (jamais décochée) ; le contrôle « charte ou contrat Natura 2000 » suit.
- RTG : le Word demandait « un extrait de matrice cadastrale… signature de tous les ayants droit », règle qu'aucune source du
  RTG ne donne : remplacé par « celles que demande la coopérative ou l'expert » ; les notes ne parlent plus des « règles
  écrites du CBPS » ni de l'instruction du CNPF ; le contrôle « moins d'un hectare (note 2 du formulaire) », propre au
  formulaire du CBPS, n'est plus affiché pour un RTG. Carte de l'accueil : « Contrat avec la coopérative ou l'expert ».
- Word du CBPS : assiettes à 4 décimales comme les parcelles (« 0,63 » paraissait plus grand que la parcelle de 0,628 ha).
- Formulaire du CNPF : type de peuplement écrit en clair (« Futaie régulière, fiche 1.1 » au lieu du code « FR ») ; reste du
  « 20_ _ » imprimé sous l'année effacé ; croix Natura 2000 dans la case.

Constats laissés (non tranchés ou hors de ce lot) :
- « En transition » et « En application » ne suivent que les PSG : un CBPS ou un RTG n'y passe pas (envoi au CNPF, numéro
  d'enregistrement, suivi du programme sur 10 ans). Fonction à proposer, pas un défaut de l'existant.
- Lignes du programme reprises telles quelles du PSG : plusieurs natures ne sont pas dans la nomenclature du formulaire
  (« Dégagement de régénération », « Visite diagnostic »…) et sont signalées « à vérifier ».
- Le CBPS n'a pas de fiche de libre évolution : une parcelle laissée sans coupe doit être argumentée (itinéraire du SRGS,
  page 4 du CBPS) ; l'application ne le détecte pas.
- Seuil d'obligation de PSG toujours non codé (texte en vigueur non relu).

## Lot G181 (01/01/2027) : CBPS et RTG dans « En transition » et « En application »

Demande de l'utilisateur du 01/01/2027. Les deux écrans gardent leur dessin ; sous les PSG, une section « CBPS et RTG »
donne une carte par dossier, avec son type (pastille CBPS ou RTG), ses étapes et la prochaine chose à faire ; chaque
dossier a sa page. Le suivi des PSG n'est pas modifié.

- Ce que le propriétaire note est gardé dans `data/cbps/<dossier>/suivi.json`, à côté des versions : aucun
  `dossier_vN.json` n'est écrit ni modifié par ces écrans. L'application ne transmet rien et ne suppose aucun délai.
- CBPS : signature, dépôt au CNPF, accusé de réception, décision (programme approuvé ou refusé : le conseil de centre
  accepte ou refuse le programme de coupes et travaux, CBPS BFC 2026 page 2). Fin de l'engagement : 10 ans à partir de la
  date de signature (1° du formulaire du CNPF) ; sans date de signature, seules les années du programme sont rappelées.
  En application : chaque ligne du programme se note faite, reportée ou abandonnée ; retard = année passée sans suite.
- RTG : tableau remis, contrat signé (adhésion à un organisme de gestion en commun ou contrat avec un expert), parcelles
  enregistrées au CNPF (page du CNPF BFC sur le RTG). Cette page ne donne aucune durée : la fin du contrat est celle que
  le propriétaire note. Pas de programme : il est celui du règlement de l'organisme, que l'application ne connaît pas.
- Tests : `tooling/psg/test_g181.py` (10 tests). Essai dans l'application sur une copie jetable. Local, pas Docker.

## Lot G182 (01/01/2027) : reprise d'un PSG et seuil du PSG obligatoire

- Reprise d'un PSG : le type de peuplement d'une parcelle vient d'abord de la classe du peuplement actuel saisie dans la
  feuille « Itinéraires » du PSG (FRE → FR, FIR → FI, PEU → PEU, MFT → MFT, TAS/TAF → T : mêmes noms au SRGS et au
  CBPS ; ACC et TNU n'ont pas de type au CBPS), puis du nom du type comme avant. La fiche du CBPS est reprise de
  l'itinéraire du PSG quand toutes les unités de la parcelle suivent la même fiche et qu'elle est une fiche du CBPS pour
  ce type ; une unité en moindre intervention (fiche 7.0) reçoit seulement un commentaire, le CBPS n'ayant pas de fiche
  équivalente.
- Seuil : d'après la page du CNPF « Les documents de gestion durable des forêts privées : PSG » (lue le 01/01/2027, elle
  cite l'article L.312-1 du code forestier ; Légifrance refuse la lecture automatique, l'article n'a pas été relu), un PSG
  est obligatoire à partir de 20 ha, en ne comptant que les îlots boisés d'au moins 4 ha de la même commune ou des
  communes limitrophes. La page écrit tantôt « plus de 20 ha », tantôt « 20 ha ou plus » : exactement 20 ha reste « à
  vérifier ». Le contrôle compare la surface du dossier seulement (l'application ne connaît pas toute la propriété) :
  « info » en dessous, « à vérifier » à partir de 20 ha. Constante : tooling/psg/seuils_psg.py.
