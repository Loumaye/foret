# Docker run-5da de l'utilisateur, 11/12/2026 (vers 10 h 08 Paris) : FAIL au chargement

Journal copié tel quel depuis `run-5da-2026-12-11.log` (racine du dépôt), non modifié ; empreinte dans `SHA256SUMS.txt`.

`prepare : 252 documents, 641 citations` puis `ERROR: new row for relation "source_document" violates check constraint
"source_document_document_code_check"` ; `Statut 5D-A : FAIL — chargement 5D-A refusé par la base`. Cause : 16
documents des lots N38 à N45 avaient un `document_code` hors du motif `[A-Za-z0-9_.-]+` (migration 0015). Correctif :
`evidence/local-5da-doccode-2026-12-11/`.
