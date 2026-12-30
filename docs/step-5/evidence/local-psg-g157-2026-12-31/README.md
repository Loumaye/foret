# Lot G157 (31/12/2026) : relectures IA à l'aveugle montrées dans l'écran de relecture du guide — exécution LOCALE, PAS Docker

Demande de Loumaye (30/12) : refaire assez de relectures pour être sûr de la lecture du guide de stations.

## Ce que fait le lot

- L'écran « Relire mes lectures du guide avec le livre » montre, sous chaque élément, ce que d'autres lectures IA du même livre ont lu autrement. Ces lectures ont été faites à l'aveugle (sans voir le relevé), puis comparées au relevé par l'assistant. Le fichier qui les porte est posé à côté du relevé, hors Git (`…groupes-indicateurs.relectures-ia.json`, forme `psg-relectures-ia@2`).
- Ce ne sont PAS des vérifications. Rien n'est coché, rien n'est enregistré, et le compte « éléments relus » ne vient toujours que des coches du propriétaire. L'état de la flore ne lit pas ces relectures.
- L'écran les dit avec des mots prudents : « retrouvé ailleurs dans le livre », « caractère peu net sur l'image du livre », « coquille probable du livre », « faute corrigée par l'assistant dans cette copie du relevé ». La note de fin dit que les qualifications et les remarques sont l'avis de l'assistant.
- En-tête et onglets : nombre d'éléments sans écart de mots, avec au moins un écart, avec une faute du relevé ; à part, les éléments à regarder (caractère peu net, remarque sur le livre, faute corrigée par l'assistant).
- Les relectures ne sont montrées que si elles portent sur le relevé et la clé tels qu'ils sont aujourd'hui (empreintes). Sinon la raison est dite et rien n'est montré. Sans fichier, l'écran est exactement comme avant.
- Un élément n'est dit « sans écart » que si le fichier le dit lui-même et ne donne aucun point ; ce que l'application ne comprend pas est dit tel, jamais pris pour un accord.
- Serveur : lecture seule (`_rlx_second` dans `saisie.py`), ajoutée à la réponse de `/api/relecture`. Aucune route nouvelle, aucune écriture.

## Vérifications

- Relecture contradictoire par deux relecteurs indépendants (code et tests ; règles du projet et textes). Constats confirmés et corrigés : deux pannes possibles sur un fichier abîmé (JSON très imbriqué, demi-caractère isolé) qui fermaient l'écran de relecture et l'état de la flore ; une clé disparue n'était plus comparée ; aucun test n'exécutait le code de la page ; un écart illisible passait pour un accord ; plusieurs libellés en disaient trop (« confirmé »). Points jugés sains par les deux : rien n'est écrit ni coché, pas d'injection de HTML, écran identique sans le fichier.
- Tests : `tests-unitaires.txt`, 421 tests OK sur le PC de l'utilisateur (11 nouveaux, `test_relectures_ia.py`). Un des nouveaux tests exécute `rlxOpen`, `rlxSecond` et `rlxSave` sous node avec un faux document (sauté si node est absent). Ce n'est pas une validation Docker.
- 22 fautes plantées exprès une à une dans une copie jetable (11 côté serveur, 11 côté page, dont une qui cochait « Conforme » à la place du propriétaire) : les 22 font échouer les nouveaux tests.
- Essai dans le navigateur sur une copie et des données d'essai : en-tête, onglets, blocs, note de fin, aucune barre de défilement horizontale à 375 px.
- Empreintes : `empreintes.sha256`.

## Ce que le lot ne fait pas

- Il ne vérifie pas la lecture du guide : les 77 éléments restent à relire et à cocher par le propriétaire.
- Les données (relevés, relectures, pages du livre) restent hors Git ; le dépôt ne contient que du code et des données d'essai inventées.
- Le module flore n'est pas terminé.
