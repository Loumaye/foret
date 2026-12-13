# Docker run-psg de l'utilisateur (2026-12-13, quatrième campagne) : ÉCHEC

Lancé par François sur le code 3142efa (lots G77 à G80). 253 tests : 1 erreur, 2 sautés (Grammalecte absent du
conteneur). Statut run-psg : FAIL (code 1).

Erreur : `test_corbeille.TravauxEtCarteG80.test_geom_and_map`, `ModuleNotFoundError: No module named 'PIL'` : la carte
des parcelles du Word CBPS (lot G80) demande Pillow, absent du conteneur. Corrigé par le lot G81 (carte facultative :
sans Pillow, pas de carte et le Word le dit ; test adapté aux deux cas).

Journal `run-psg.log` gardé tel quel (écrit par Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
