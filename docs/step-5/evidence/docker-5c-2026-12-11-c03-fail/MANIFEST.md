# Docker run-5c de l'utilisateur, 11/12/2026 (vers 9 h 20 Paris) : FAIL C03

Journal copié tel quel depuis `run-5c-2026-12-11.log` (racine du dépôt, PowerShell Tee-Object, UTF-16), non modifié ;
empreinte dans `SHA256SUMS.txt`. HEAD : 6d67b03 (exception 0045 du garde-fou 5C présente, garde-fou franchi).

Résultat : `Statut 5C : FAIL` ; seul C03 échoue, dans T1, T2a, T2b et T2c (« attendu '0', obtenu '1' ») ; empreintes
figées 12/12 PASS. Cause : la décision du gestionnaire DC3-01 (COMBES_GUIDE_STATIONS, famille `manager_decision`,
enregistrée ACTIVE par la chaîne Combes depuis le lot 5D-C3c) était comptée comme règle active. Correctif :
`evidence/local-5c-c03-2026-12-11/`.
