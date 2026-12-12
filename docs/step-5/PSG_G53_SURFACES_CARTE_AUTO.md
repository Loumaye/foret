# PSG-G53 — Classement des surfaces et carte des peuplements faits par l'application (2026-12-12, soir)

Suite du recadrage du 12/12/2026 : l'application rédige le PSG à partir des données fournies.

## Ce qui change

- `nomenclature.auto()` : classement de chaque unité dans le tableau de la page 10-1 du formulaire CNPF, par règles
  écrites, sans seuil :
  - classe SRGS du peuplement actuel déclarée (feuille « Itinéraires ») → lignes possibles (correspondance G14) ;
  - futaie feuillue ou résineuse d'après les essences des placettes du téléphone (à défaut, le libellé du type) et le
    groupe du référentiel d'essences du projet (`packages/db/reference/species.json`, seed provisoire) ; feuillus et
    résineux mêlés → non classé (le choix « peuplement mixte » n'a pas de seuil écrit) ;
  - mélange futaie-taillis et taillis : conversion d'après le traitement de la fiche choisie (matrice p. 72-73),
    sinon taillis exploitable si une coupe est proposée pendant le PSG, sinon non classé avec motif.
  - `check()` accepte un classement marqué « proposition de l'application » (en plus de « lecture IA ») ; mêmes
    contrôles.
- `build_psg_docx.py` (4.4) : sans fichier de classement, le classement automatique est imprimé avec l'avertissement
  « classement proposé par l'application, à valider » ; motifs imprimés si une unité n'est pas classable.
- `auto_texte.area_gap()` : 4.4-1, explication de l'écart entre la surface de la forêt et celle des unités quand toutes
  les unités sont dessinées dans l'appli (contenances cadastrales et surfaces dessinées nommées).
- `nouveau.refresh_maps()` : plans refaits avec la carte des peuplements (annexe 3) dès que les unités sont dessinées
  (`parcelles_L93.geojson` = réunion des contours des unités par parcelle). Appelé par l'étape « cartes » et après
  « Découper en unités » quand les plans existent déjà (fonds IGN en cache).

## Essai sur Bois d'entraînement V2

Carte des peuplements produite (`milieu/cartes/carte_peuplements.png`, hors Git). Classement : 1-T1 et 3-T3 futaie
feuillue irrégulière, 2-T2 futaie feuillue régulière (classe de hauteur lue sur le LiDAR). Brouillon d'essai : rempli
20, partiel 4, à compléter 3. Restent : canton (1.3), sylvoécorégion officielle et guide (2.1), flore (2.4), programme
enregistré (5.2), essences (5.5), engagements DEFI et fiscaux (annexe 1), accès et cours d'eau (annexe 3).

## Tests

214 tests unitaires OK, en local (pas Docker). Preuves :
[evidence/local-psg-g53-2026-12-12/](evidence/local-psg-g53-2026-12-12/README.md).
