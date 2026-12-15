# Lot G118 : RTG / CBPS, sept améliorations (demande de François, 15/12)

Exécution **locale** sur le PC, **PAS Docker**.

1. Reprise d'un PSG : types de peuplement rapprochés par les mots du libellé saisi (un seul type par parcelle, sinon rien), fiche seulement si le type n'en a qu'une, objectifs par les mots des souhaits, coupes et travaux recopiés pour les 10 ans de l'engagement (ceux d'après sont laissés). Tout est marqué « repris du PSG, à relire ». Contours dessinés : la référence cadastrale déclarée est reprise.
2. Rotation ÉCRITE dans la fiche (« rotation de A à B ans ») : contrôle « à vérifier » si deux coupes sont plus proches ; à l'écran, années possibles pour une coupe. Aucune rotation supposée quand la fiche n'en écrit pas ; l'année reste le choix de l'utilisateur.
3. Écran « Relire les règles du CBPS » : l'utilisateur marque chaque règle juste ou fausse (fichier hors Git data/reglementaire-lecture-ia/cbps-bfc-2026-verifications.json). Rien n'est coché d'avance ; le relevé lui-même n'est pas modifié.
4. Enregistrement automatique 3 s après la dernière frappe : une version par séance (la version automatique est remplacée), « Figer une version » garde la version.
5. Carte des parcelles : légende des types ajoutée (la carte existait déjà).
6. Calendrier des 10 ans d'engagement dans l'étape Programme ; nombre d'interventions de l'année sur les dossiers de l'accueil.
7. Formulaire officiel du CNPF (PDF d'avril 2023, déjà sur le PC, non remplissable) : identité, parcelles, objectifs, programme et engagements écrits sur les cases ; date et signature à la main ; un autre PDF est refusé.

Essais de l'écran sur un serveur de test dont les données sont dans un dossier temporaire (aucun dossier CBPS du PC modifié).

Tests : `tests-unitaires.txt` (317 tests, OK).
