# PSG-G91 — deux répétitions de plus retirées (local, PAS Docker)

Suite de la relecture du 14/12 (François absent, relayé par le coordinateur).

Exécution locale : pas une validation Docker. 276 tests OK.

- 4.4 : le tableau des hauteurs LiDAR ne répète plus le type ni la surface (déjà en 4.3) ; le détail reste dans les notes.
- 5.5 : la composition en place (déjà en 4.3) n est plus redite après les essences à favoriser.

**Correction :** `tests-unitaires.txt` (gardé tel quel) montre 1 échec, enregistré par erreur dans le commit ad12154 : un test lisait encore les colonnes retirées. Test corrigé ; `tests-unitaires-2.txt` : 276 tests OK.
