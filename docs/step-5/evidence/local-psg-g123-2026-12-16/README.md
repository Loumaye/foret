# Lot G123 : sauvegarder le dossier d'une forêt (demande de François, 16/12)

Exécution **locale** sur le PC, **PAS Docker**.

- Mon PSG, nouvelle carte repliée « Sauvegarder mon dossier » : un seul .zip dans data/sauvegardes (hors Git), jamais écrasé (nom daté, suffixe si besoin).
- « Sauvegarder maintenant » : fiche en cours et ses documents, fichiers nommés par la configuration, tous les autres fichiers du dossier (relevés, cartes, milieu, suivi…), sans les anciennes versions ni les copies de sécurité. « Tout » : le dossier entier.
- Les fichiers de référence lus par le PSG hors du dossier (stations, règles SRGS) sont copiés à part dans _references.
- Rien n'est effacé ni modifié dans le dossier de la forêt. Pas de restauration automatique (elle remplacerait des fichiers) : le LISEZMOI du .zip dit comment faire.
- Essai sur un serveur de test (sauvegarde écrite dans un dossier temporaire, puis supprimée) : 390 fichiers, 21,7 Mo, archive intègre.

Tests : `tests-unitaires.txt` (323 tests, OK).
