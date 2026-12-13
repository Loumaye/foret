# PSG-G65 et G66 : souhaits, itinéraires SRGS et propositions ; interface (2026-12-13)

Statut : **exécution locale uniquement, PAS une validation Docker.** Aucune règle, aucun seuil, aucun taux nouveau.

## G65 : souhaits, itinéraire et propositions qui se parlent

- `propositions.check_cuts` : quand une coupe dépasse le taux maximal de l'itinéraire et que sa nature est une coupe de
  renouvellement (mots déjà reconnus `FINAL_CUT_WORDS` + « régénération », « ensemencement », « secondaire »,
  « transformation »), le message explique que l'écart vient de l'itinéraire, pas du taux, et liste les autres
  itinéraires « conseillé » ou « possible » de la matrice validée pour la classe (fonction `matrix_choices`, reprise de
  `propose`). Simple indication à vérifier, pas une décision.
- `psg_form.decided_units` : unités dont le gestionnaire a fixé les coupes (lignes « coupe » de la feuille « Souhaits
  programme », ou « aucune » coupe dans la feuille « Souhaits »).
- Écran : les passages calculés pour ces unités sont rangés à part (« Écartés par vos choix », visibles sur demande) et
  ne sont plus comptés ni ajoutés par le bouton groupé. `/api/check` reçoit les souhaits de la page.
- Brouillon (5.2) : ces passages ne sont pas proposés ; une phrase dit que les coupes de ces unités sont fixées par le
  propriétaire. Le mot « souhaits » n'apparaît pas dans le PSG (règle de l'utilisateur du 13/12).
- `auto_texte.programme` : une ligne de travaux souhaités sans date ne fait plus planter le brouillon (« date non précisée »).

## G66 : interface

- Après une relance de l'application, la page reprend d'elle-même le nouveau jeton (plus de « contrôles en échec » ni
  de F5 obligatoire) ; les saisies non enregistrées restent dans la page.
- Écrans Itinéraires, Flore et Sol : même présentation de tableau que Coupes et Travaux ; panneau de droite à 330 px.

## Preuves

`evidence/local-psg-g65-2026-12-13/` : `tests-unitaires.txt` (225 tests), `empreintes.sha256`. Vérification à l'écran
sur la fiche V2 (v28) sans enregistrer : 9 passages calculés pour 2-T2 et 3-T3, tous rangés à part ; message de
renouvellement sur la coupe rase de 2-T2 en 2027 ; jeton repris après relance.
