# Réécriture de l'historique Git (15/12/2026), avec l'accord de l'utilisateur

Demande de Loumaye le 15/12/2026 (« je veux que ça disparaisse ») : le nom et le téléphone du propriétaire de la forêt
d'essai, et le nom réel d'une forêt, figuraient dans des versions publiques du dépôt (exemples de code des lots G84 et
G86, compte rendu du lot G78, test du lot G84).

- Outil : `git filter-repo --replace-text` sur une copie miroir du dépôt GitHub ; remplacements par des valeurs fictives
  (« Prénom Nom », « 06 00 00 00 00 », « Bois Vaudrey »). Les chaînes d'origine ne sont pas recopiées ici.
- Branches réécrites et renvoyées en force : `feat/5dc3a-lot-ign` et `main`, à partir du lot G78 (13/12/2026).
- Les tables de correspondance des identifiants (`commit-map.txt`, `ref-map.txt`) ont été retirées du dépôt et de son
  historique le 01/01/2027 (voir `../reecriture-historique-2027-01-01/README.md`).
- Copie locale : anciennes branches renommées `avant-purge-2026-12-15/…` (jamais à renvoyer), nouvelles branches suivies.
- Les anciennes versions restent lisibles sur GitHub par leur identifiant tant que le support de GitHub ne les a pas
  purgées : démarche à faire par l'utilisateur.
- Les empreintes SHA-256 des fichiers modifiés notées dans les preuves des lots G78, G84 et G86 décrivent les fichiers
  d'avant la réécriture.
