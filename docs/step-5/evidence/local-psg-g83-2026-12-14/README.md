# Lot G83 — mise en page du Word du PSG resserrée — exécution LOCALE

Exécution locale du 2026-12-14 (pas une validation Docker). Demande de François : « beaucoup trop d'espace entre
certaines pages et entre certains textes ; refais-le complet ».

Constat sur le brouillon du V2 (fiche v38, rendu PDF par Word) : 27 pages, dont 2 presque blanches (dernière ligne
du sommaire seule, page vide avant les notes) et 5 à moitié vides (saut de page avant chaque partie I à V).

- Parties II à V et annexe 5 à la suite, sans saut de page (la page de signature reste seule ; annexes et notes pour
  le rédacteur commencent une page) ; titres gardés avec leur texte (keepNext).
- Espacements réduits : paragraphe 6 pt après (au lieu de 6 pt et interligne 1,1 → 1,05), titres 1/2/3 avant
  16/9/6 pt ; sommaire en style serré (tient sur une page) ; après un tableau un petit espace au lieu d'une ligne vide.
- Images limitées à 19 cm de haut, gardées avec leur légende ; l'échelle annoncée suit la largeur réellement imprimée.
- Contenu inchangé. Résultat sur le V2 : 21 pages.

Tests : `tests-unitaires.txt` (254 tests, OK).
