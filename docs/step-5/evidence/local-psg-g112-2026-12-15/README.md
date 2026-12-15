# Lot G112 : souhaits, stations, alertes SRGS, enregistrement automatique, Word ouvert, référence cadastrale

Exécution **locale** sur le PC (Python 3.13), **PAS Docker**. La validation Docker reste à faire.

- Écran « Mes souhaits » : liste ce qui, dans les souhaits, n'est pas au programme ; le bouton n'ajoute que les lignes manquantes, ne remplace rien ; les coupes différentes sont seulement signalées.
- Écran « Stations » : une carte par unité ; la clé trophique du guide est suivie sur la flore notée (humus et recouvrements non lus, à confirmer) ; choix enregistré dans la rubrique 5.5.
- Alertes SRGS : justification écrite sur place (nouvelle colonne finale facultative « Justification des écarts au SRGS » de la feuille Itinéraires), reprise dans l'argumentaire 5.1 ; visites diagnostic ajoutables depuis l'alerte.
- Enregistrement automatique 10 s après la dernière modification (nouvelle version de la fiche, l'ancienne reste intacte).
- Mon PSG : avertit quand le brouillon est ouvert dans Word (fichier verrou « ~$ »).
- Parcelle dessinée : section, numéro et lieu-dit déclarés par le rédacteur, repris en annexe 1 comme « référence déclarée par le rédacteur » ; la reconstruction précédente est gardée (fichier .N.json).

Tests : `tests-unitaires.txt` (305 tests, OK).
