# Lot 4C-D6 — composition par essence des Combes (2026-12-10)

Statut : **VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER (2026-12-10)** : `run-db-tests` (2049/2049, 41 auto-contrôles) et `run-combes-e2e` (34/34, 4C 39/39) de l'utilisateur ; preuves `evidence/docker-postgis-4cd5-4cd6-db-2026-12-10/` et `evidence/docker-postgis-4cd6-e2e-2026-12-10/`.

## 1. Décision D5 de l'utilisateur (2026-12-10)

Questions posées dans le fil du projet (13:21 et 13:24 UTC), réponses de l'utilisateur :

- 13:23 UTC : « 1/2/3/4 oui 5 oui mais laisse a part 6 BE =bois energie plaquette bois de chauffage quoi et BO= bois
  d'oeuvre grumes quoi de plus il existe aussi BI= bois d'industrie palette osb contrecollé etc » ;
- 13:26 UTC : « 6 oui 7 on précise quand c'est connu 8 oui feuillus divers c'est style tremble bouleaut aulne etc »,
  puis « pour ce cas la c'est bouleau verruqueux aulne glutineux et frenes commun ».

| Libellé(s) tels qu'écrits | Essence retenue | Fondement |
|---|---|---|
| Doulgas, Douglas | Douglas (`pseudotsuga_menziesii`) | réponse 1 |
| BOULOT, Bouleau | Bouleau verruqueux (`betula_pendula`) | réponses 2 et « bouleau verruqueux » |
| Meurisier, Merisier, Merisier BE, Merisier BO | Merisier (`prunus_avium`) | réponses 3 et 6 (BE, BO : qualité, non utilisée ici) |
| Chataigner | Châtaignier (`castanea_sativa`) | réponse 4 |
| Douglas sec | Douglas, **mort sur pied, laissé à part** | réponse 5 |
| Chêne | Chêne sans préciser (`quercus_spp`, genre) | réponse 7 (espèce non connue ici) |
| Feuillus divers | groupe « Feuillus divers » (`broadleaf_misc`) | réponse 8 |
| Aulne | Aulne glutineux (`alnus_glutinosa`) | « aulne glutineux » |
| Frêne | Frêne commun (`fraxinus_excelsior`) | « frênes commun » |
| Charme, Hêtre, Robinier | Charme, Hêtre, Robinier faux-acacia | nom courant, une seule essence de ce nom dans le référentiel ; liste soumise sans objection |

Transcription : `tooling/inventory/combes-species-decisions.sql` (interprétations confirmées, compte humain pilote,
après la concordance 4B ; arrêt si un libellé imprimé n'a pas de décision). Les interprétations candidates de l'import
restent intactes.

## 2. Référentiel d'essences : migration 0045

Trois entrées ajoutées à la nomenclature provisoire `DEV_PROVISIONAL` (aucune entrée existante modifiée) :
`alnus_glutinosa` (espèce), `quercus_spp` (genre), `broadleaf_misc` (groupe, pas un taxon). Tests mis à jour en
conséquence : R57 (34 essences) et SP07 (rangs). Les auto-contrôles par mutations des lots antérieurs excluent 0045 de
leur état préalable.

## 3. Moteur 4c.5 : morts sur pied laissés à part

Un libellé confirmé « mort sur pied » (`stem_state = dead_standing`) n'est jamais attribué à une essence dans la
composition, même si son essence est confirmée ; il ne bloque pas le calcul. Le dénominateur reste toutes les tiges de
la strate (aucune renormalisation) : Σ parts par essence + part du libellé mort = 1. Test IE32b ; IE41 (16 variantes).

## 4. Résultats (politique strict, estimateur du rapport, part en nombre de tiges)

**Aulnaie** : Aulne glutineux 88,3 % ; Charme 6,6 % ; Bouleau verruqueux 1,5 % ; Châtaignier 1,5 % ; Hêtre 0,7 % ; Merisier 0,7 % ; Chêne (sans préciser) 0,7 %.

**Futaie adulte de chêne** : Chêne (sans préciser) 32,6 % ; Châtaignier 26,5 % ; Charme 25,6 % ; Hêtre 6,5 % ; Merisier 3,2 % ; Aulne glutineux 2,3 % ; Frêne commun 1,9 % ; Bouleau verruqueux 0,7 % ; Feuillus divers 0,7 %.

**Futaie douglas adulte** : Douglas 83,9 % ; Chêne (sans préciser) 4,0 % ; Feuillus divers 3,4 % ; Charme 0,6 % ; Douglas sec (morts, à part) 8,0 %.

**Haut-perchis de robinier** : Robinier 97,2 % ; Châtaignier 2,6 % ; Frêne commun 0,2 %.

**Jeune futaie de chêne** : Merisier 43,6 % ; Chêne (sans préciser) 40,0 % ; Châtaignier 9,1 % ; Frêne commun 5,5 % ; Charme 1,8 %.

**Jeune futaie de chêne chetif** : Chêne (sans préciser) 31,7 % ; Merisier 24,9 % ; Charme 20,1 % ; Châtaignier 14,1 % ; Robinier 5,2 % ; Frêne commun 4,0 %.

**Jeune futaie de frêne** : Frêne commun 94,9 % ; Merisier 3,4 % ; Chêne (sans préciser) 1,7 %.

**Jeune futaie douglas** : Bouleau verruqueux 37,0 % ; Douglas 30,9 % ; Châtaignier 12,6 % ; Charme 11,7 % ; Chêne (sans préciser) 5,0 % ; Merisier 1,4 % ; Frêne commun 0,7 % ; Hêtre 0,4 % ; Douglas sec (morts, à part) 0,4 %.

**Taillis feuillus** : Merisier 64,3 % ; Chêne (sans préciser) 20,4 % ; Châtaignier 12,2 % ; Frêne commun 3,1 %.

Part en nombre de tiges, sur toutes les tiges de la strate. Regroupements de libellés décidés par l'utilisateur (D5) : Doulgas = Douglas, BOULOT = Bouleau, Meurisier et Merisier BE/BO = Merisier, Chataigner = Châtaignier.

Contrôles indépendants (Python) : K29 (interprétations de l'entrée canonique = table de la décision), K29b (toutes les
parts recalculées, 9 strates × 2 estimateurs × 2 politiques), K29c (Futaie douglas adulte : parts + Douglas sec = 1).

## 5. Contrôles locaux (PAS une validation Docker)

Preuves : `docs/step-5/evidence/local-4cd6-2026-12-10/`. Unitaires 504/504 ; campagne de base complète
(`run-db-tests`, copie locale) : 2049/2049 et toutes les séries d'auto-contrôle PASS ; chaîne Combes : concordance 23/23,
contrôles 4C 39/39 ; référence dorée régénérée volontairement (34/34).

## 6. Limites

- Composition en nombre de tiges seulement (pas en surface terrière par essence canonique).
- « Chêne sans préciser » et « Feuillus divers » ne sont pas répartis par espèce.
- Les indications de qualité BE / BO (et BI) ne sont pas exploitées ici.
- Référentiel d'essences toujours provisoire (pas de référentiel officiel choisi).
