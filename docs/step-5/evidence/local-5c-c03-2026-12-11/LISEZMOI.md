# Correctif du contrôle C03 de run-5c (11/12/2026)

Le Docker run-5c de l'utilisateur (`evidence/docker-5c-2026-12-11-c03-fail/`) échouait à C03 dans les quatre lots :
la décision DC3-01 de l'utilisateur, enregistrée par la chaîne Combes comme décision du gestionnaire (famille
`manager_decision`, statut ACTIVE), était comptée comme « objet réel ACTIVE ». Même faux positif que B17/B19 en 5B
(lot PSG-G8e).

`tooling/corpus/check_5c.py` : C03 exclut les versions de la famille `manager_decision` ; nouveau C03b (INFO) qui liste
les décisions du gestionnaire présentes. Aucune autre règle, variable, citation ni document n'est exclu.

[`run-5c-assistant-apres-correctif.txt`](run-5c-assistant-apres-correctif.txt) : run-5c lancé par l'assistant dans le
conteneur (PAS une validation Docker de l'utilisateur) : `Statut 5C : PASS`, T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52,
INFO 1 par lot (C03b), empreintes figées 12/12.
