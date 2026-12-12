# PSG-G45 — Échanges téléphone ↔ PC par le Wi-Fi, sans fichier (2026-12-12, fin d'après-midi)

## Demande

François, après 4 placettes réelles sur le Bois d'entraînement V2 : « J'aimerais que les données soient données direct
à l'ordi, que je n'aie pas besoin de faire charger des fichiers en transfert ; je veux que ce soit automatisé. »
Décision d'implémentation laissée à Claude (règle permanente).

Ses 4 placettes (relevé `2026-12-12-mxkmc5gl9tete`, collé dans la conversation) ont d'abord été importées telles
quelles dans le V2 par le chemin existant (`Session.import_releve`) : `releves-terrain/2026-12-12-mxkmc5gl9tete/`,
placettes prévues P8, P7, P10 et P5 comptées faites. Données hors git (`data/`).

## Contrainte technique et choix

L'appli terrain est servie en https (GitHub Pages : obligatoire pour le GPS et le fonctionnement hors connexion). Un
navigateur interdit à une page https d'**appeler** une adresse http du réseau local (contenu mixte). Pas de serveur
relais sur Internet (les données de la forêt ne sortent pas) ; pas de certificat auto-signé (fragile sur iPhone).
Une page https peut en revanche **aller** vers une adresse http (navigation, envoi de formulaire). Les fenêtres
surgissantes (`window.open` + `postMessage`) ont été essayées puis écartées : bloquées sans geste direct et peu sûres
dans l'appli installée sur l'écran d'accueil de l'iPhone.

Retenu, navigation seulement :

- **Relevé, téléphone → PC** : « Envoyer au PC par le Wi-Fi » envoie un formulaire à `http://<PC>:8766/recevoir`
  (code d'appairage, relevé complet, adresse de retour). Le PC garde le relevé et renvoie aussitôt le téléphone vers
  l'appli avec le résultat dans l'adresse (`#recu=<forêt>&p=…`) ; l'appli marque le relevé envoyé.
- **Forêt, PC → téléphone** : « Préparer le téléphone » garde aussi le paquet sur le PC (`telephone-paquet.json`, à
  côté de la fiche). « Forêt ouverte sur le PC » (accueil du téléphone) ou « Mettre à jour cette forêt depuis le PC »
  envoie un formulaire à `/envoyer-foret` ; le PC répond par une page qui renvoie le paquet vers
  `<appli>/recevoir-paquet`, reçu **par le service worker du téléphone** (aucune requête vers Internet), rangé dans
  le cache `psg-recu`, puis ouvert comme un fichier « Ajouter une forêt ».

## Ce qui est ouvert sur le réseau local

Un second serveur (`tooling/psg/reception.py`, port 8766, toutes interfaces) qui ne répond qu'à `POST /recevoir` et
`POST /envoyer-foret`, avec le code d'appairage (24 caractères hexadécimaux, `data/telephone.json`, hors git). Les écrans
de l'appli du PC restent limités au PC (127.0.0.1). `--sans-telephone` coupe la réception ; `--port-telephone` change
le port. Le téléphone n'accepte que des adresses du réseau local (192.168.x.x, 10.x.x.x, 172.16–31.x.x, `.local`).
L'adresse de retour n'est suivie que si elle est en https (ou 127.0.0.1/localhost pour les essais).

## Renvois et doublons

Le téléphone garde un identifiant d'envoi stable par forêt (`R.syncId`) et renvoie **tout** à chaque fois : le dossier
`releves-terrain/<id>` est remplacé, l'ancienne version va dans `releves-terrain/.anciens/` (jamais effacée). Un renvoi
sans changement ne touche à rien (« Le PC avait déjà tout »). Les saisies déjà présentes dans un autre relevé (par
exemple importé avant par fichier) ne sont pas reprises une seconde fois (compte « déjà sur le PC »). Après
« Effacer les relevés » sur le téléphone, un nouvel identifiant est pris.

## Écran Terrain du PC

Encadré « Réception par le Wi-Fi » : adresse(s) et code à donner au téléphone la première fois, cinq derniers relevés
gardés (Wi-Fi ou fichier) avec un lien « relire flore et sol » (même relecture ligne à ligne qu'à l'import d'un
fichier). L'écran vérifie toutes les 10 s s'il est visible et annonce un relevé arrivé. Les fichiers restent possibles
(« Enregistrer aussi le paquet en fichier », « Importer un relevé du téléphone », « Enregistrer plutôt un fichier de
relevé »).

## Téléphone v10

`VERSION` 10, cache `psg-terrain-v10`. Nouvelles commandes : « Forêt ouverte sur le PC » (accueil), « Envoyer au PC par
le Wi-Fi », « Relier au PC », « Mettre à jour cette forêt depuis le PC (Wi-Fi) ».

## Preuves (locales, PAS Docker)

- Tests `tooling/psg` : 175/175 (dont 9 nouveaux dans `test_reception.py`).
- Essai bout à bout dans Chrome sans interface, sur une **copie** du V2 (dossier temporaire, pas les données de
  François) : forêt reçue par le service worker et ajoutée au téléphone ; relevé reçu par le PC (dossier, `recu-wifi.json`,
  CSV) ; relevé marqué envoyé au retour ; renvoi identique → « Le PC avait déjà tout » ; renvoi avec une placette de
  plus → ancienne version dans `.anciens/`, 2 placettes.
- Écran Terrain du PC : encadré affiché avec l'adresse et le code, relevé reçu listé.

## Limites

- Pas encore essayé sur un vrai iPhone : à la première utilisation, Windows peut demander d'autoriser Python sur le
  réseau privé (clic de François), et Chrome sur Android peut avertir d'un « formulaire non sécurisé » (http local).
- Il faut le même Wi-Fi (ou le partage de connexion de l'iPhone) et l'appli du PC ouverte **sur la forêt concernée**.
- L'appli ne calcule toujours rien sur les relevés ; les placettes vont dans `placettes.csv`, la flore et le sol sont
  relus avant ajout. Le module flore reste loin d'être terminé.
