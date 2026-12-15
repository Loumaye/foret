# Lot PSG-G109 (15/12/2026) : habillage de l'écran « Tarifs de cubage » — local, PAS Docker

Demande de François le 15/12/2026 : « en termes de beauté d'interface, tu peux faire quelque chose de plus joli ».

- Cartes d'unité redessinées : code de l'unité en pastille, volume à l'hectare en grand chiffre sur fond vert, barre
  comparant les unités (avec l'erreur type), nombre de placettes et de petites tiges non cubées ; champs plus grands.
- `tarifs_get` renvoie aussi le nombre de placettes par unité (lu dans la synthèse existante, rien de nouveau calculé).
- Tests : 300 OK (`tests-unitaires.txt`), exécution locale, PAS Docker.
