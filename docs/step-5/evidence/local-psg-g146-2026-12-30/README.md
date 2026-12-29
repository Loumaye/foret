# Lot G146 (30/12/2026) : finitions du martelage et du carnet, bois sec dans les bilans et le tableau 4.3 — exécution LOCALE, PAS Docker

Accord de Loumaye (30/12, « vasy ») sur la suite proposée (points 1 et 2).
- PC, lisibilité : les boutons actifs des contrôles à deux états et des pastilles d'essence étaient vert foncé sur vert (une règle de la page d'accueil l'emportait) ; ils sont blancs sur couleur. « Arbres secs » actif est brun, comme au téléphone. Les deux états sont côte à côte.
- PC, saisies écartées : une observation ou un martelage du téléphone écarté par « Ne pas reprendre », ou repris puis supprimé du registre, reste listé dans une ligne repliée avec un bouton « Reproposer » (requête `restore` sur /api/gestion/telephone).
- Téléphone (version 20) : les observations du carnet qui ont une position sont dessinées sur la carte (losange « C ») et s'ouvrent au toucher ; décalées quand elles sont au même endroit qu'une placette ou un sondage.
- Bilans : colonne « dont sèches » par unité dans le tableau et lignes dans le CSV, seulement quand du bois sec a été martelé.
- Document Word, tableau de la rubrique 4.3 : une colonne « Bois sec sur pied (tiges/ha ; m²/ha) » quand une unité en a, avec une phrase qui dit que c'est une moyenne sans erreur type et sans volume. Sans bois sec, le tableau est identique à avant (test, et comparaison du document entier avec la version précédente faite pendant l'écriture).
- Aucune formule nouvelle, aucun seuil, aucun volume pour le bois sec.
- Relecture croisée (3 relecteurs, 3 vérificateurs) : 9 constats confirmés, corrigés (marqueur de test resté en v19, losange caché sous une placette, accords et libellés, message de réussite à tort, liste qui se rouvrait seule, contrôles trop larges sur écran étroit, erreur type non dite dans le tableau).
- Tests : `tests-unitaires.txt`, 363 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Vu dans le navigateur sur des copies, données TEST : couleurs des boutons, écarter puis reproposer une observation, colonne « dont sèches » des bilans, losanges du carnet sur la carte du téléphone et ouverture au toucher.
- Non essayé : un vrai iPhone, le document Word ouvert dans Word (colonnes à 7 colonnes quand il y a aussi des volumes), le CSV des bilans, un écran étroit.
- Empreintes : `empreintes.sha256`.
