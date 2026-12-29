# Lot G145 (30/12/2026) : arbres verts ou secs au martelage et à l'inventaire — exécution LOCALE, PAS Docker

Demande de Loumaye (29/12) : « dans la partie martelage et inventaire, j'aimerais bien avoir la possibilité de mettre si c'est des arbres vivants ou morts », puis « vert/sec » pour les mots, puis « supprime Douglas sec […] je veux qu'il soit considéré comme mort ».

- Téléphone (version 19) : interrupteur « Verts / Secs » sur la placette et sur le martelage. Les tiges sèches vont dans une liste à part (`dead`, même forme que `counts`, absente quand il n'y en a pas). Les anciens relevés se lisent comme avant.
- PC, martelage : chaque comptage est vert ou sec ; les lignes sèches portent `dead: true`. Tiges marquées = vertes et sèches, la part sèche dite à côté.
- Règle retenue, dite à Loumaye le 29/12 : tous les chiffres existants (tiges/ha, surface terrière, composition, catégories de grosseur, volume) restent ceux des arbres verts. Le bois sec est donné à part : nombre de tiges, tiges/ha et surface terrière avec la même surface de placette et la même formule. Aucun volume pour le bois sec : NON_EVALUABLE, « aucun tarif validé pour le bois sec ». Aucun seuil, aucun jugement.
- Sans bois sec, la synthèse des placettes est identique à avant, clé pour clé (test).
- « Douglas sec » (décision de Loumaye, 29/12) : retiré de la liste des essences (téléphone, PC, fiche papier). Les comptages déjà faits sous ce nom sont lus comme du Douglas sec sur pied ; les fichiers des relevés ne sont pas modifiés. Aucun relevé gardé dans data/ n'en contenait au 30/12.
- Rubrique 4.3 : une phrase par unité quand du bois sec a été compté, et la phrase finale précise alors que seul l'état sanitaire des arbres verts n'a pas été relevé.
- Relecture croisée (3 relecteurs, 3 vérificateurs) : 7 constats confirmés, corrigés (martelage de bois sec seul qui rendait le volume des verts non évaluable dans les bilans, ligne vide marquée dans placettes.csv, placette de bois sec seul dite « aucune essence », phrase 4.3 à zéro, contradiction avec « état sanitaire non relevé », libellés des bilans, place de la répartition par grosseur).
- Tests : `tests-unitaires.txt`, 361 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Vu dans le navigateur sur des copies, données TEST : interrupteur et comptage au téléphone (placette et martelage), listes, export ; sur le PC la reprise d'un martelage avec tiges sèches, son résultat, l'onglet Inventaire, les placettes reçues, et une placette « Douglas sec » lue comme sèche.
- Non essayé : un vrai iPhone, le passage par OneDrive, le document Word de la rubrique 4.3, les bilans à l'écran.
- Empreintes : `empreintes.sha256`.
