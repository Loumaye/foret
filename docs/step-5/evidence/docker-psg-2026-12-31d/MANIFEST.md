# Docker run-psg de l'utilisateur (31/12/2026 à 14h57, heure de Paris) : FAIL

Lancé par Loumaye. Le journal donne « code : 6adc3ec » (lot G164), « Ran 241 tests in 22.690s », « FAILED (errors=14, skipped=3) », « Statut run-psg : FAIL (code 1) ».

- Cause unique des 14 erreurs : `tooling/psg/saisie.py` ligne 1040, écrite au lot G164, met des guillemets doubles à l'intérieur d'une f-string entre guillemets doubles. Python 3.13 (essais locaux) l'accepte, Python 3.11 (conteneur) le refuse : `SyntaxError: f-string: unmatched '('`. Treize fichiers de tests n'ont donc pas pu être chargés, et un test de `test_g163.py` a échoué à l'import.
- Les 435 tests locaux du lot G164 étaient passés : ils ne pouvaient pas voir cette faute. Le lot G164 n'était PAS valide dans le conteneur.
- Pendant ce passage, des fichiers d'un lot suivant (forme des phrases du PSG Word), copiés dans le dépôt à 14h55 et non commités, étaient présents : ce passage a donc tourné sur un mélange. Ils ne sont pas la cause des erreurs.
- Journal `run-psg.log` gardé tel quel (Tee-Object, UTF-16). Empreinte dans `SHA256SUMS.txt`.
- Correction : les quatre lignes de ce genre de `saisie.py` passent en guillemets simples ; tous les fichiers Python de `tooling/psg` ont ensuite été relus par le Python 3.11 du conteneur (analyse de syntaxe seule, sans erreur). Ce contrôle n'est pas une validation Docker : un nouveau passage complet reste à faire.
