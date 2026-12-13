# PSG-G60 — Coupes et travaux souhaités en lignes structurées (2026-12-13)

Retour du propriétaire sur G59 : le texte libre des souhaits était mal analysé et remplissait mal les tableaux.
Remplacement par des lignes structurées, d'où l'application tire le calendrier sans interpréter de phrase.

- Feuille facultative « Souhaits programme » : unité, coupe ou travaux, nature (listes CNPF de la fiche, autre nature
  acceptée), première année, ou nombre d'années après chaque coupe souhaitée, pendant (années de suite), puis tous les
  N ans, taux (%), observations. Relue après écriture.
- `psg_form.wish_schedule()` : calendrier exact ; une valeur non entière ou un délai sans coupe est signalé, jamais deviné.
- Écran « À vous » : tableau de lignes par unité (+ coupe, + travaux). Les cases libres « coupes / travaux / quand » de
  G59 ne sont plus proposées ; la case « Façon de conduire les coupes » reste (rédaction 5.1).
- Programme (calendrier et liste) : bouton « Appliquer vos souhaits » ; les coupes des unités concernées sont remplacées
  après confirmation ; les travaux sont ajoutés sans doublon ; rien n'est écrit avant Enregistrer. Les contrôles SRGS
  s'appliquent au résultat (essai V2 : « taux 60 % supérieur au maximum de 30 % de l'itinéraire 1.2 »).
- Rédaction 5.3-1 « Autres travaux retenus » : tirée des lignes, plus du texte libre.

Essai sans enregistrement sur la fiche V2 v25 (panneau navigateur). 224 tests unitaires OK, en local (pas Docker) :
[evidence/local-psg-g60-2026-12-13/](evidence/local-psg-g60-2026-12-13/README.md).
