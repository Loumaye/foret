# PSG-G18 — Écran « Relevé de terrain » (flore par unité, liste de référence)

Date : 2026-12-11. Exécution locale seulement, PAS une validation Docker. Le module flore n'est pas terminé : cet écran
range les espèces notées par le rédacteur ; il n'en déduit ni station, ni diagnostic, ni indicateur.

## 1. Demande

François (2026-12-11), à la proposition d'ajouter à l'écran Flore une recherche d'espèce lue dans data/ et jamais
versée dans Git : « vasy chaud on fais ça j'aimerai bien pouvoir finir la partie flore une bonne fois pour toutes ».

## 2. Ce que l'écran fait

- Menu « Terrain » → « Relevé de terrain » (adresse `#releve`) : liste des unités de gestion avec le nombre d'espèces
  déjà notées ; pour l'unité choisie, date du relevé (obligatoire avant toute coche) et observateur, repris du dernier
  relevé de l'unité.
- Liste à cocher : groupes indicateurs du guide de l'Autunois et du Pays d'Uchon (espèces caractéristiques en gras,
  les autres sur demande) et végétation concurrente citée par l'ancien PSG des Combes (liste `--especes` dont la source
  le dit). Cocher ajoute une ligne à la feuille Flore (unité, date, observateur, espèce, nom latin) ; décocher la retire,
  avec « Annuler ».
- Recherche dans la liste de référence : mots du nom français, du nom latin ou d'un synonyme, sans accents ni casse
  (« luzule bois », « Carex ») ; un nom absent s'ajoute « tel quel », sans nom latin.
- Tableau « Espèces notées » de l'unité et de la date : strate, abondance et observations modifiables sur place.
- Questions de flore du pré-diagnostic à distance pour l'unité (`--prediag`), en lecture seule, marquées « lecture IA,
  non vérifiée » : c'est le rédacteur qui choisit la station.

## 3. Données

- `tooling/psg/flore_ref.py` (nouveau, bibliothèque standard) : liste de référence de 859 espèces (569 fiches
  herbacées, 290 arbres, arbustes, fougères et mousses), noms relevés par l'assistant sur les photos de la Flore
  forestière française, tome 1 : nom latin tel qu'écrit, synonymes, noms français, famille, page. Lectures IA non
  vérifiées, ouvrage protégé : les fichiers restent dans data/ (hors Git), seuls les noms sont repris. Rapprochement
  d'un nom de la liste à cocher seulement s'il désigne exactement une espèce (nom français, ou nom latin sans auteur) ;
  sinon pas de nom latin, jamais de choix arbitraire. Fichiers absents : l'écran garde la saisie libre.
- Fiche de saisie (`psg_form.py`) : colonne « Nom latin (liste de référence) » ajoutée à la feuille Flore après
  l'espèce ; une fiche antérieure (sans cette colonne) se relit, nom latin vide.
- Serveur (`saisie.py`) : données de l'écran dans `state()["flore"]` ; clé facultative « flore » de la configuration
  pour changer les chemins.
- Brouillon (`build_psg_docx.py`) : en 2.4, nom latin entre crochets après le nom noté quand il existe, avec une phrase
  disant qu'il ne remplace pas le nom noté et ne vaut pas détermination ; clé de manifeste `flora.rows_with_latin_name`
  seulement si au moins une ligne en a un. Sans nom latin, brouillon identique octet pour octet (v20 → v23 vérifié).

## 4. Reste ouvert

- Quatre noms de la liste à cocher sans nom latin : chèvrefeuille, baldingère (plusieurs espèces possibles ou nom plus
  court que celui de la flore), sphaignes (groupe), bouleau pubescent (absent des photos lues). Ils se cochent tels quels.
- Deux lignes de noms français lues partiellement (pages 1843 et 1913) ; liste de référence non vérifiée par François.
- Relevés de terrain réels (printemps), vérification de la liste de l'Autunois, choix des stations : François.
- Le module flore reste loin d'être terminé (aucune interprétation des relevés).

Preuves : [evidence/local-psg-g18-2026-12-11/](evidence/local-psg-g18-2026-12-11/README.md).
