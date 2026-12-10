# 5D-C3a — Lot IGN : verrouillage des guides et catalogues de stations de la base IGN (10/12/2026)

Statut : **DRAFT / candidate** — verrouillage documentaire seulement. Aucune station, aucune clé, aucune recommandation
d'essence, aucun seuil transcrit ; aucun rattachement aux Combes (question DC3-01 ouverte). Aucune validation humaine.

## Source

Base IGN « Accès aux documents relatifs à la typologie des stations forestières »
(https://inventaire-forestier.ign.fr/typologie_stations/, mise à jour 25/05/2023). Les 23 PDF des guides couvrant la
Bourgogne et ses abords ont été téléchargés par l'assistant le 2026-12-09 (accord de l'utilisateur, 21 h 23) ;
inventaire des notices : [5D_C3A_INVENTAIRE_IGN_BFC.md](5D_C3A_INVENTAIRE_IGN_BFC.md).

## Décisions prises par l'assistant (réversibles, à relire par l'utilisateur)

1. **Lots séparés** `fr-ign-stations-<slug>` (18 lots, 23 fichiers), distincts des copies remises par l'utilisateur
   (`fr-stations-*`) : la provenance diffère.
2. **Vérification `official_copy`** : copie diffusée par un organisme public (IGN) qui n'est pas l'émetteur — même
   usage que la copie CNPF de l'arrêté SRGS. `unknown` est réservé par le lint aux fichiers remis par l'utilisateur.
   Identité avec l'édition originale **non vérifiée** (écrit dans chaque note).
3. **Émetteur et édition** : cités depuis le fichier quand il les porte (couche texte ou lecture visuelle signalée),
   sinon depuis la notice IGN, signalé comme tel. Aucune date de publication déclarée (`publication_date` nul).
4. **Copies doublons** : les copies IGN de Morvan 2015 et d'Autunois-Pays d'Uchon font chacune **256 octets de moins**
   que les copies de l'utilisateur, empreintes différentes. Même document probable, identité **non établie** ; aucun
   lien documentaire déclaré. L'inventaire de référence reste celui des copies de l'utilisateur.
5. **Droits** : même régime que la flore et les guides de l'utilisateur (décision Q5) — usage personnel, non
   diffusable, export bloqué tant qu'aucune autorisation n'est enregistrée.
6. **Fichiers** placés sous `data/corpus/<lot>/` (nouveaux dossiers, hors Git, noms ASCII, empreintes inchangées)
   pour que `run-5da` (sans réseau) les vérifie ; URL et date de récupération au manifeste et au verrou.
7. **Citations** : seulement sur les pages à couche texte (intitulé, ISBN, dépôt légal, version, réalisation) ;
   les scans n'ont aucune citation, sauf la page d'avertissement ajoutée par l'IFN/IGN à la numérisation (3 cas).

## Contenu

| Lot | Fichier(s) | Couche | Émetteur (source) | Édition |
|---|---|---|---|---|
| plateaux-calcaires-bourguignons-1986 | catalogue simplifié | scan + avertissement | CRPF Bourgogne (couverture) | 1986 (notice) |
| plateaux-calcaires-ouest-bourgogne-2006 | guide | scan | CRPF, DRAF, ONF, CFPPA Crogny (notice) | 2006 (notice), ISBN 2-9519407-4-2 (lu) |
| plateaux-calcaires-champagne-bourgogne-2004 | guide + 2 fiches | texte | ONF, CFPPA Crogny, CRPF, DRAF (notice) | DL 4e trim. 2002, parution 2e trim. 2004 |
| pays-othe-2005 | guide + 2 fiches | texte | CRPF Champagne-Ardenne, CFPPA Crogny (notice) | DL 2e trim. 2005 |
| pays-othe-sylviculteur-1992 | guide | texte | CRPF Bourgogne (fichier) | 1992 (notice) |
| milieux-alluviaux-2010 | guide | texte | SRFB, CRPF C-A, CFPPA Crogny (notice) | Version 1 - 2010 |
| morvan-1997 | guide | scan + avertissement | PNR Morvan (notice) | 1997 (notice) |
| mille-etangs-1993 | guide | scan | Maison de l'environnement des Vosges du Sud (notice) | 1993 (notice) |
| sundgau-1989 | guide | scan | CRPF Lorraine-Alsace (p. 2, lu) | 1989 (notice) |
| terres-agricoles-haute-saone-1997 | guide | scan | Société forestière de Franche-Comté (p. 2, lu) | 1997 (notice) |
| champagne-humide-1991 | guide simplifié | scan | DRAF, CRPF, ONF C-A (notice) ; B. Pinel | octobre 1991 (couverture) |
| champagne-humide-parcours | livret | texte | CRPF C-A, SERFOB, CFPPA Crogny (notice) | sans date |
| champagne-humide-2002-fiches | 2 fiches | texte | non relevé | non relevée |
| sologne-bourbonnaise-cle-1995 | clé | scan | Cetef Allier, CRPF Auvergne (notice) | 1995 (notice) |
| cote-chalonnaise-1992 | pré-étude | scan | A.DE.FOR ; J. Vangheluwe (couverture) | décembre 1992 |
| annexes-morvan-1994 | catalogue | scan + avertissement | Région Bourgogne, SRFB, Cellule d'application en écologie (titre, lu) | 1994 |
| autunois-uchon | guide (copie IGN) | scan | DRAF, CRPF, ONF Bourgogne (notice) | 2004 (notice) |
| morvan-2015 | guide (copie IGN) | texte | PNR Morvan (fichier) | réédition mai 2015 |

Total : 23 fichiers, 23 documents, 25 citations vérifiées par `prepare` sur leur page de fichier.

## Contrôles

- `corpus_lot.py lint` : 0 erreur sur 50 lots (32 CNPF/stations + 18 IGN).
- `check_5da.py` A01 étendu : les lots `fr-ign-stations-*` attendent `other_technical` / `catalogue_stations`,
  vérification `official_copy`, URL lue dans le manifeste, date = dernière observation du verrou ; les autres lots
  restent sans URL ni date, vérification `unknown`.
- Preuves locales : [evidence/local-5dc3a-ign-2026-12-10/](evidence/local-5dc3a-ign-2026-12-10/) — contrôles de
  l'assistant dans le conteneur, **pas une validation Docker de l'utilisateur**.

## Reste à faire

- Relecture humaine des décisions 1 à 7 (en particulier `official_copy` et les émetteurs tirés des notices).
- Inventaire des stations de ces guides : **non commencé** ; priorité à définir avec l'utilisateur.
- Validation Docker par l'utilisateur.
