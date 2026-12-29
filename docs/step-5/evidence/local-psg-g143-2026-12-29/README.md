# Lot G143 (29/12/2026) : carnet et martelage sur le téléphone, repris sur le PC — exécution LOCALE, PAS Docker

Accord de Loumaye (29/12, « vasy ») sur la suite proposée.
- Appli du téléphone (version 18) : deux écrans de plus, « Carnet » (type, unité, date, texte, jusqu'à 20 photos) et « Martelage » (unité, date, marteleur, note, comptage par essence et classe de 5 cm). Tout reste sur le téléphone, hors réseau, et part avec le relevé (même format `psg-terrain-releve/1`, deux listes facultatives `journal` et `marks`).
- PC : le relevé garde ces deux listes ; les images du carnet sont écrites en fichiers dans le dossier du relevé, après contrôle de leur signature JPEG ou PNG.
- Rien n'entre dans `gestion.json` sans le choix du propriétaire : les pages Carnet et Martelage proposent « Ajouter » ou « Ne pas reprendre ». Mêmes contrôles que la saisie sur le PC ; une saisie refusée est nommée et rien n'est écrit.
- Une saisie reprise ou écartée puis modifiée au téléphone est proposée de nouveau, marquée comme modifiée, et remplace l'ancienne (le lien d'un martelage vers une ligne du programme est gardé).
- Aucune formule, aucun seuil, aucun tarif : des comptages et des textes déclarés, recopiés tels quels.
- Relecture croisée (3 relecteurs, 3 vérificateurs) : 8 constats confirmés, corrigés (photo ajoutée non reprise au renvoi, saisie modifiée jamais reproposée, message de retour du téléphone sans carnet ni martelage, image non contrôlée, identifiant hors forme, photo effacée après deux annulations, relevé marqué modifié à tort, enregistrement de la page pendant une reprise).
- Tests : `tests-unitaires.txt`, 353 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Vu dans le navigateur, sur des copies et avec des données TEST : les deux écrans du téléphone à la taille d'un téléphone, l'export, puis sur le PC l'ajout au carnet avec ses photos, un refus nommé, « Ne pas reprendre », l'ajout d'un martelage et son remplacement après modification.
- Non essayé : un vrai iPhone, l'appareil photo, le passage par OneDrive, l'envoi par Wi-Fi.
- Empreintes : `empreintes.sha256`.
