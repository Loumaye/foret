# Lot G147 (30/12/2026) : page d'accueil refaite d'après la maquette de Loumaye — exécution LOCALE, PAS Docker

Demande de Loumaye (30/12) : « j'aimerais une page d'accueil comme ça », avec une maquette, puis deux photos pour les bandeaux.
- Accueil : grand menu vert à gauche (Accueil, Gestion forestière, Création des PSG, Cartographie, Inventaires, Documents, Programme, Terrain), titre « Espace de travail », deux grandes cartes (Gestion forestière ; Création et suivi des PSG) avec bandeau photo, quatre tuiles et un bouton, rangée « Outils », carte « À venir », puis « Mes forêts et PSG » et « Mon parcours ».
- Tout ce que l'ancien accueil montrait est repris (rappels de gestion, à faire, PSG en rédaction et autres PSG, parcours, avis du téléphone). Seul « Bonjour / Que voulez-vous faire aujourd'hui ? » est remplacé.
- Rien d'inventé : « À venir » ne montre que les rappels et tâches réels ; les lignes de chiffres viennent de /api/phases et du tableau de bord, et nomment la forêt ouverte. Recherche réelle sur les forêts et les unités. Pas de pastille « Programmée », pas de nom SILVA, pas de profil.
- Photos : deux images données par Loumaye, recadrées (`tooling/psg/img/`), servies par deux adresses nommées (`/img/accueil-gestion.jpg`, `/img/accueil-psg.jpg`) ; le dessin reste dessous si l'image manque.
- Les autres écrans ne changent pas.
- Relecture croisée (2 relecteurs, 2 vérificateurs) : 10 constats confirmés, corrigés ; un onzième (dessins rognés) est sans objet depuis les photos.
- Tests : `tests-unitaires.txt`, 363 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Vu dans le navigateur sur une copie, données TEST : la page à 1672, 1280 et 375 px de large, la recherche (ouverture, fermeture), les boutons et le menu (instruction, inventaire, interventions), le retour en haut de page. Aucune erreur en console.
- Non essayé : plusieurs forêts sur le PC, un nom de forêt très long, les largeurs entre 720 et 1040 px.
- Empreintes : `empreintes.sha256`.
