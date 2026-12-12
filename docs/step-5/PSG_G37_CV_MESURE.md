# PSG-G37 — CV mesuré après les premières placettes (2026-12-12, après-midi)

Suite du lot G36 (plan d'inventaire). Étape annoncée dans la proposition acceptée par François (12 h 17 :
« après les premières placettes, elle recalcule le CV réel et te dit s'il en faut plus »), confirmée par son message
de 12 h 22 (« oui je suis d'accord avec ce que tu proposes »). Exécution **locale**, PAS Docker.

## Ce que fait l'appli

- Elle lit les **valeurs par placette déjà produites par le moteur d'inventaire** (`db4c_results.csv`, calcul strict,
  portée « plot », sans essence ni classe) : surface terrière (m²/ha) et tiges/ha. Aucune valeur n'est recalculée à
  partir des comptages ; aucune nouvelle convention (classe, surface de placette) n'est introduite.
- Par strate d'inventaire : nombre de placettes, moyenne, écart-type (n − 1) et CV = écart-type ÷ moyenne, en %.
  Moins de 2 placettes, ou pas de calcul d'inventaire : `NON_EVALUABLE` avec motif.
  Contrôle : sur les Combes, écart-type ÷ √n redonne l'erreur standard publiée par le moteur
  (`srs_mean_of_plot_values`, p. ex. Aulnaie 3,755).
- Lien strate du plan (type de peuplement) ↔ strate d'inventaire : la « Strate d'inventaire » de la feuille
  Peuplements de la fiche si elle est notée, sinon le même libellé (casse, accents, tirets ignorés), sinon rien ;
  l'utilisateur choisit dans une liste. Aucun rapprochement approximatif.
- Écran « Plan d'inventaire » : sous chaque strate, la strate mesurée, le nombre de placettes mesurées, boutons
  « CV G » / « CV N » qui recopient le CV mesuré dans la case CV (choix de l'utilisateur), et après calcul
  « encore k à faire » ou « assez de placettes ». Le lien choisi est gardé dans le plan enregistré (`obs_link`).

## Limites

- Il faut que les placettes aient été reportées dans le classeur d'inventaire puis calculées par le moteur ; les
  relevés du téléphone ne sont pas encore pris directement.
- Pour une forêt créée dans l'appli, sans calcul d'inventaire : « CV mesuré : aucun calcul d'inventaire… ».

## Vérifications (locales)

- Tests `tooling/psg` : 159/159 ([preuves](evidence/local-psg-g37-2026-12-12/README.md)), dont 3 nouveaux.
- Domaine des Combes, en lecture seule (rien d'enregistré) : 9 strates d'inventaire lues, CV G de 10,2 % (Futaie
  douglas adulte, 5 placettes) à 76,3 % (Taillis feuillus, 3) ; Futaie adulte de chêne 28 % sur 23 placettes,
  13 nécessaires à ± 15 % : « assez de placettes ».
