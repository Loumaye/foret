# Preuves locales PSG-G8h (2026-12-10) — exécution locale, PAS une validation Docker

Travaux d'après les fiches du SRGS Bourgogne-Franche-Comté 2023 (`tooling/psg/regles_srgs_bfc_2023.json`,
`tooling/psg/propositions.py`, `tooling/psg/build_psg_docx.py`).

## Relevé : 18 règles et 27 renvois, tous au statut « candidate »

Chaque règle a été relue mot à mot face au PDF (`data/corpus/fr-bfc-srgs-2023/srgs-cnpf-bfc-version-web.pdf`, p. 76 à 100 ;
annexe 8, p. 2). Aucune n'est appliquée tant que le propriétaire ne l'a pas validée. Les 21 règles validées, la matrice et
les corrections de G8g ne changent pas (contrôle dans le script de relevé, qui repart du fichier de HEAD).

- 13 règles de travaux (`kind: works`) : T11 (fiche 1.1, p. 76), T12 (1.2, p. 77), T13 (1.3, p. 78), T21 (2.1, p. 80),
  T31 (3.1, p. 83), T41 et T42 (4.1 et 4.2, p. 86), T431 et T432 (4.3.1 et 4.3.2, p. 87), T51 (5.1, p. 89), T53 (5.3, p. 90),
  T552 (5.5.2, p. 92), T70 (7.0, parcelles en attente, p. 96-97).
- 5 règles pour des fiches qui n'en avaient pas : F21 (populiculture, p. 80), F31 (futaie irrégulière, p. 83), F62 (« < 20 % »
  et « < 30 % avec cloisonnements », limites strictes, p. 94), F65 (taillis après peuplement clair, p. 95), F70 (moindre
  intervention, 10 % de la surface, p. 73 et 97).
- Renvois « voir fiche … » : 16 renvois de toutes les règles, 6 renvois limités à une famille de coupes (seul celui de la
  fiche 3.2, « éclaircies et coupes d'amélioration », sert à dater des passages), 5 renvois limités au renouvellement et aux
  travaux. Fiches 8.1 et 9.0 non relevées (raison écrite dans le relevé).

## Moteur

- Renvois suivis seulement s'ils sont validés. Les fiches de transformation, de populiculture et la fiche 2.3 n'ont pas de
  passage périodique : le brouillon écrit la suite d'opérations de la fiche au lieu de « aucune règle validée de rotation ».
- Travaux : rappel des travaux de chaque fiche (directs ou par renvoi) ; visites diagnostic à inscrire après chaque coupe et
  à mi-rotation entre deux coupes de même nature (fiches 1.3, 3.1, 5.3) ou passage à mi-période (4.3.1), datés d'après les
  coupes saisies, à défaut d'après les passages proposés.
- Alertes : aucune visite au programme (mots « visite », « diagnostic ») ; fiche « travaux à préciser par le rédacteur » sans
  aucune ligne de travaux ; coupe rase, définitive ou unique sans travail de renouvellement repéré dans le délai de la règle
  validée SRGS-F12r (5 ans ; mots listés dans le message) ; moindre intervention au-delà de 10 % de la surface.
- Une ligne de travaux saisie sur une parcelle vaut pour ses unités. Correction : la matrice a une seule colonne « 8.1/8.2 ».

## Résultats

- `unit-tests.txt` : 34/34 (PG33 renvois, PG34 travaux ; PG28 et PG29 complétés).
- `combes-build.txt`, `combes-check.txt`, `combes-manifest.json` : fiche de saisie v7, brouillon conforme, 18 rubriques
  remplies, 6 partielles, 3 à compléter.
- `combes-diff.txt` : avec les règles candidates, le brouillon ne change que par deux phrases (13 règles de travaux non
  validées ; 18 règles sur 39 au statut « candidate ») et le compte de la source (21 sur 39).
- `apercu-statuts-forces-*` : ESSAI avec les statuts forcés dans une copie du relevé, ni brouillon ni validation. 8 passages
  (inchangés), 9 rappels de travaux, visites à inscrire pour 2-T7, 3-T6, 7-T2 et 8-T7 (4 alertes : aucune au programme),
  5 alertes « travaux à préciser » sans travaux (9-T3, 2-T12, 8-T11, 8-T12, 9-T12), 9-T11 replanté en 2031 après la coupe rase
  de 2030 (dans le délai), moindre intervention 1,13 ha soit 4,4 %, non évaluables de 30 à 28.

## À soumettre au propriétaire (document `Regles_SRGS_travaux_a_valider.docx`, hors git)

Les 18 règles et les renvois, plus trois points sur des règles déjà validées : note de G02 (« sauf cas particulier
argumenté », p. 74) ; fiches de G02 (ajouter 2.2 et 3.3, fiches « [transformation] » p. 80 et 84 ; pour 1.2, alerte
seulement si le reboisement change d'essence, annexe 8 p. 2) ; avis « à argumenter » de la moindre intervention (p. 73).

Rectificatif de G8g : le point « libellés du couvert de F431 » n'avait pas à être soumis. Le document validé affichait déjà
« environ » et « inférieur à » ; seuls les noms des clés internes portent `max`, sans effet sur le moteur.
