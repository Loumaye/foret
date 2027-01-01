# Réécriture de l'historique Git (01/01/2027), à la demande de l'utilisateur

Demande de l'utilisateur le 01/01/2027 : retirer ses informations personnelles du dépôt public.

## Ce qui a été changé, dans tous les commits de toutes les branches et des deux tags

- Auteur, committer et auteur des tags : remplacés par le pseudonyme du compte et son adresse « noreply » de GitHub.
- Prénom de l'utilisateur dans les fichiers, les journaux (UTF-8 et UTF-16) et les messages de commit : remplacé par le
  pseudonyme. Les chaînes d'origine ne sont pas recopiées ici.
- Nom de session Windows dans les chemins des journaux : remplacé par `local` (même longueur, tailles de fichiers
  inchangées).
- `commit-map.txt` et `ref-map.txt` de la réécriture du 15/12/2026 : retirés (ils donnaient les identifiants des
  anciennes versions).
- Tous les identifiants de commits changent. Ceux cités dans les fichiers, les journaux et les messages ont été
  transposés vers les nouveaux (y compris ceux d'avant le 15/12/2026) ; six noms de fichiers qui contiennent un ancien
  identifiant abrégé gardent leur nom. Les empreintes SHA-256 citées pour un fichier modifié ont été recalculées.
- La branche `gh-pages` (appli du téléphone) : contenu identique, seuls l'auteur et les identifiants changent.

## Conséquences pour les preuves

- Les journaux Docker et locaux ne sont plus octet pour octet ceux produits à l'époque : prénom, chemin, identifiants de
  commits et empreintes y ont été transposés, rien d'autre. Un « code : … » lu dans un journal désigne le commit
  réécrit correspondant.
- Contrôles faits sur une copie avant application : aucune occurrence restante du prénom, de l'adresse ou du chemin dans
  les objets atteignables ; lignes d'empreintes justes avant la réécriture toutes justes après (1553) ; tests de
  `tooling/psg` : 512 OK en local (9 sautés) sur l'arbre d'avant comme sur celui d'après. Pas de passage Docker après la
  réécriture.
- La correspondance ancien → nouvel identifiant est gardée hors du dépôt, chez l'utilisateur.
- Les anciennes versions restent lisibles sur GitHub par leur identifiant exact tant que le support de GitHub ne les a
  pas purgées : démarche faite par l'utilisateur.
