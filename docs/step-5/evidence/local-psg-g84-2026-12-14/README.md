# PSG-G84 — le générateur allège et corrige seul le Word du PSG (local, PAS Docker)

Demande de François du 14/12/2026 12h18 : « toutes les choses que tu modifies sur le PSG, ça soit … l'application » qui le fasse.

Exécution **locale** sur le PC (Windows, Python 3.13) : ce n'est pas une validation Docker.

- `tests-unitaires.txt` : 258 tests, OK (4 nouveaux, classe PsgG84).
- `empreintes.sha256` : fichiers modifiés.

Changements (tooling/psg) :
- `build_psg_docx.py` : PSG à déposer et fichier joint « _notes.docx » (sources, notes pour le rédacteur, contrôles,
  corrections faites) ; pied de page « Plan simple de gestion période — forêt » ; propriétaire repris de la réponse 1.1
  (sans téléphone ni courriel) en page de garde, signature et annexe 1 ; surface « 2,24 hectares » ; page de signature
  au texte du formulaire CNPF 2026 (cases à cocher) ; phrases sur l'application sorties du texte (`Doc.meta`) ; tableau
  5.2 des travaux : même travail, même parcelle, même surface sur une ligne, années en périodes (« 2029-2031 ») ;
  règles de culture : renvoi au tableau 5.2 au lieu de la liste des travaux ; parenthèse « lecture IA » de 2.1 mise
  en source ; option `--correction-auto`.
- `auto_texte.py` : 2.3 sans répéter la géologie déjà en tableau (sauf s'il n'y a rien d'autre) ; 4.4 une seule phrase
  sur les surfaces ; 5.5 et 2.4 : la méthode va dans la source.
- `coherence.py` : contrôles « programme » : coupe rase avec un taux écrit inférieur à 100 % ; travaux voisins (même
  premier mot) la même année sur la même unité. Rien n'est fusionné ni corrigé : aucune équivalence inventée.
- `correcteur.py` : `auto_fix` (Grammalecte hors ligne) : grammaire cochée par défaut et orthographe proche (distance
  ≤ 2, même première lettre, minuscules) ; refus des faux positifs connus (participe → infinitif, mot allongé) ;
  réponses en mode « automatique » seulement ; chaque correction listée dans le fichier de notes.
- `saisie.py` / `saisie.html` : le brouillon est produit avec `--correction-auto` ; le fichier de notes apparaît dans
  Documents (« Notes et sources du PSG, à ne pas déposer ») ; libellé du nouveau type de contrôle.

Vérification sur le Bois d'entraînement V2 (fiche v38) : 27 pages avant G83, 21 après G83, 14 après G84 ; brouillon
conforme (check_docx). Ancien brouillon gardé sous le suffixe `_avant-G84`.

Reste humain : les trois zonages « à vérifier » de 3.3 ; les réponses rangées dans une mauvaise rubrique ; les accords
que Grammalecte ne voit pas (« avait été programmés »).
