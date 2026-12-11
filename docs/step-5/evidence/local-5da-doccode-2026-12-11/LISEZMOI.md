# Correctifs run-5da (11/12/2026) : codes de documents, puis A10

1. Le Docker run-5da de l'utilisateur (`evidence/docker-5da-2026-12-11-doccode-fail/`) était refusé au chargement :
   16 `document_code` (lots N38 à N45, dont DEPERIS, loi 2023-580, instructions MAA) contenaient espaces, « / » ou « ; ».
   Codes réécrits dans le motif de la contrainte 0015 (par exemple `DGPE-SDFCB-2015-450_NOR-AGRT1509624J`), sans autre
   changement des fiches. `corpus_lot.py lint` refuse désormais un code hors motif (essai négatif : 4 erreurs sur
   l'ancienne version du lot DEPERIS).
2. [`run-5da-assistant-1-A10.txt`](run-5da-assistant-1-A10.txt) : chargement accepté ; seul A10 échoue, la décision
   du gestionnaire DC3-01 (ACTIVE, chaîne Combes) étant comptée comme règle hors DRAFT. `check_5da.py` : A10 exclut
   la famille `manager_decision`, nouveau A10b (INFO), comme C03/C03b en 5C.
3. [`run-5da-assistant-2.txt`](run-5da-assistant-2.txt) : A10b plantait (sortie non JSON) ; requête corrigée.
4. [`run-5da-assistant-3.txt`](run-5da-assistant-3.txt) : `Statut 5D-A : PASS` — run-5c PASS, contrôles 5D-A1 10/10
   (INFO 1), tous les inventaires et auto-contrôles PASS, empreintes figées 12/12 après chargement.

Exécutions de l'assistant dans le conteneur, résultats écrits hors dépôt : PAS une validation Docker de l'utilisateur.
