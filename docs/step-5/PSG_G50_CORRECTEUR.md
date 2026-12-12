# PSG-G50 — Correcteur d'orthographe et de grammaire hors ligne (Grammalecte) (12/12/2026)

Statut : **implémenté, testé localement (201 tests, aucune exécution Docker)**. Accord de François du 12/12/2026
(« on installe Grammalecte »), après la question de la reformulation (lot G49, § 4).

- Grammalecte 2.3.0 (logiciel libre, GPL v3, https://www.grammalecte.net/zip/Grammalecte-fr-v2.3.0.zip, 6 389 026
  octets, sha256 aaa4219704857778038ecc1db18f6a907994c0125b8e762dcecc69130280684f) téléchargé et décompressé
  **hors du dépôt** : `Desktop/Foret2/outils/grammalecte/v2.3.0` (ou dossier donné par PSG_GRAMMALECTE). Tout tourne
  sur le PC, sans réseau.
- `correcteur.py` : corrections de grammaire (cochées par défaut), mots inconnus (montrés, non cochés ; codes
  d'unités et nombres ignorés), typographie laissée à `redaction.py`. Deux mots qui s'accordent l'un avec l'autre :
  une seule correction cochée. Absent : message clair, le reste de l'appli fonctionne.
- Écran Rubriques : bouton « Corriger l'orthographe et la grammaire » sous chaque question (réponse, ou texte corrigé
  en mode « Corrigé à la main ») ; liste des corrections à cocher, choix de la suggestion ; rien n'est enregistré
  sans « Enregistrer ». Route `/api/corriger`.
- Essai sur la réponse 4.2 de V2 (non enregistré) : « afin de laissé » → « laisser », « libre évolutions » →
  « libre évolution », « arbres abattu » → « abattus ». Fautes non vues : « quand t'a elle », « de part ».
- Reformulateur par modèle de langue local : non installé (décision en attente, puis recadrage du 12/12 19 h 09 :
  l'application doit rédiger elle-même le PSG à partir des données).
