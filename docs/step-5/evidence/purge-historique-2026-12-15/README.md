# Réécriture de l'historique Git (15/12/2026), avec l'accord de l'utilisateur

Demande de François le 15/12/2026 (« je veux que ça disparaisse ») : le nom et le téléphone du propriétaire de la forêt
d'essai, et le nom réel d'une forêt, figuraient dans des versions publiques du dépôt (exemples de code des lots G84 et
G86, compte rendu du lot G78, test du lot G84).

- Outil : `git filter-repo --replace-text` sur une copie miroir du dépôt GitHub ; remplacements par des valeurs fictives
  (« Prénom Nom », « 06 00 00 00 00 », « Bois Vaudrey »). Les chaînes d'origine ne sont pas recopiées ici.
- Branches réécrites et renvoyées en force : `feat/5dc3a-lot-ign` (e7f7575 → bb3b7bb) et `main` (18bee18 → 30f58a4) ;
  les autres branches ne contenaient rien et sont inchangées. Premier commit changé : 3cd73b2 (lot G78, 13/12/2026) ;
  tout ce qui précède garde ses identifiants, donc les preuves Docker antérieures au 13/12 restent valables telles quelles.
- `commit-map.txt` : ancien → nouvel identifiant de chaque commit (pour retrouver les commits cités dans STATUS.md et
  les preuves du 13 au 15/12) ; `ref-map.txt` : branches.
- Copie locale : anciennes branches renommées `avant-purge-2026-12-15/…` (jamais à renvoyer), nouvelles branches suivies.
- Les anciennes versions restent lisibles sur GitHub par leur identifiant tant que le support de GitHub ne les a pas
  purgées : démarche à faire par l'utilisateur.
- Les empreintes SHA-256 des fichiers modifiés notées dans les preuves des lots G78, G84 et G86 décrivent les fichiers
  d'avant la réécriture.
