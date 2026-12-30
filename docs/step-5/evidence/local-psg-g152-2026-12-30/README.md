# Lot G152 (30/12/2026) : interface de l'appli du téléphone refaite (version 21) — exécution LOCALE, PAS Docker

Demande de Loumaye (30/12) : « j'aimerais que tu me refasses toute l'interface de l'application mobile parce que c'est très moche et pas facile à utiliser ».

- Même famille visuelle que l'appli du PC : bandeau vert foncé, fond clair, grandes cartes blanches, photos sur l'accueil et sur l'envoi (`foret.jpg`, `grumes.jpg`, ajoutées aux fichiers gardés hors réseau).
- Usage en forêt : boutons d'au moins 44 px, bouton principal de chaque écran fixe en bas, champs en 16 px ou plus, pastille du GPS colorée (sans seuil de précision : verte dès qu'une position récente est reçue, la précision reste écrite en clair).
- Placette et martelage : le même comptage, total toujours visible, essences en pastilles sur trois colonnes, bascule Verts / Secs, une tuile par classe de diamètre (un appui ajoute une tige, le bouton − à sa droite en retire une), pas de barre d'onglets sur ces deux écrans pour laisser la place.
- Rien ne change dans ce qui est enregistré, dans le fichier envoyé au PC, dans le GPS ni dans les règles de réseau. `sw.js` : seuls le nom du cache (v21) et la liste des fichiers changent.
- Relecture croisée (trois relecteurs, un vérificateur chacun) : 19 constats, 15 corrigés (strates de la flore qui se chevauchaient, comptage trop tassé, double appui sur un raccourci qui créait deux placettes, bouton « Continuer » ambigu avec plusieurs forêts, pastille « Vers le PC » qui restait après l'envoi, couleur du GPS fondée sur un seuil repris d'ailleurs, accords « 1 verts », etc.). Laissés tels quels, déjà présents avant : le retour d'une placette ouverte depuis Relevés mène à la carte ; les messages disent « gardé sur le téléphone ».
- Essai dans le navigateur sur une copie, à 375 x 812 et 320 x 568 : les onze écrans s'ouvrent, rien ne déborde en largeur, aucun bouton sous 44 px, aucun champ sous 16 px ; comptage vert et sec, retrait d'une tige, strates de la flore sur deux lignes. Pas essayé sur un vrai iPhone (clavier, zones sûres, plein soleil).
- Tests : `tests-unitaires.txt`, 363 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Empreintes : `empreintes.sha256`.
