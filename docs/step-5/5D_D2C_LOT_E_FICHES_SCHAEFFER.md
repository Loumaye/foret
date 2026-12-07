# 5D-D2c — Lot E : premières fiches de tarifs (Schaeffer rapide, lent, intermédiaire) en BROUILLON

Date : 2026-12-07. Branche : `feat/d2c-fiches-schaeffer` (au-dessus du lot G1 `59d0152`). Décisions appliquées : Q-T1
(définition du volume portée par la fiche), Q-T2 (Schaeffer intermédiaire : catalogue, jamais activé), D2C-D6 (5 exigences
avant VALIDÉ), D2C-D12 (numéro choisi par le gestionnaire, plage de la source), R-06 (BROUILLON), **décision 7 de François du
2026-12-07** (droits « inconnus » jusqu'à ce qu'il indique le statut retenu). R-08 (nature du volume) reste **ouverte**.
Mode autonome. Statut : voir `STATUS.md`.

## 1. Objet et périmètre

Le plan (lot E) prévoit d'inscrire Schaeffer rapide et lent en **BROUILLON**, contenu FORMULA, contrôles tirés de Massenet
(pp. 19 et 21), Schaeffer intermédiaire en fiche documentaire `NOT_LOADED` (A-01), plages de numéros selon la source,
**aucune activation** sans les 5 exigences et R-08.

Livré : un fichier de **données versionnées** `packages/cubage/fiches/schaeffer-2026-12.json` (spécification
`volume-method-fiches/1`) contenant trois fiches au format `VolumeMethodVersion` du moteur, et leurs tests.

| Fiche | Formule (transcrite de l'audit § 2.A) | État | Droits | Statut scientifique | Contrôles |
|---|---|---|---|---|---|
| Schaeffer rapide (SchR) | V = (N + 8) · (D − 5) · (D − 10) / 14 000 (m³, D en cm) | DRAFT | UNKNOWN | TRANSCRIBED_UNVERIFIED | K-01 : 0,9 / 1,8 / 2,8 m³ à 45 cm pour N = 1 / 10 / 20 |
| Schaeffer lent (SchL) | V = (N + 8) · D · (D − 5) / 18 000 | DRAFT | UNKNOWN | TRANSCRIBED_UNVERIFIED | K-02 : idem |
| Schaeffer intermédiaire (SchI) | **non chargée** (Q-T2, anomalie A-01, source unique) | DRAFT | UNKNOWN | NOT_ASSESSED | aucun |

Choix de transcription (aucun n'invente une valeur) :
- **Numéro de tarif** : paramètre de choix `schaeffer_number`, plage 1 à 20 (tables de Massenet, tarifs 1 à 20 — audit § 3.1).
- **Diamètre** : domaine **ouvert** (`min` et `max` nuls) : « non borné par les sources lues » (audit § 3.1). Conséquence : jamais
  VALIDÉ en l'état.
- **Définition du volume** : nature `OTHER`, libellé « volume du calage du numéro de tarif, nature non intrinsèque — R-08
  ouverte, A-06 », écorce `UNSPECIFIED`, découpe non déclarée : la formule n'a pas de nature propre (audit § 3.1, Q-T1).
- **Essences couvertes** : **vides** — la source ne les fixe pas (adaptation par le numéro, au calage du gestionnaire). C'est la
  seule lacune de structure de la fiche ; elle interdit à elle seule toute utilisation.
- **Statut scientifique** : `TRANSCRIBED_UNVERIFIED` (aucune relecture humaine des pages de la source pour ces fiches), même si
  l'audit relève trois sources concordantes.
- **Droits** : `UNKNOWN`, diffusion `NOT_DIFFUSIBLE` (décision 7) ; arrondis : `NOT_ASSESSED`.
- Les noms des auteurs sont cités tels que l'audit les donne (« Massenet 2010 », « Gaudin 1996 ») ; aucune autre référence
  bibliographique n'est ajoutée.

**Pas d'inscription en base** dans ce lot : charger ces fiches dans `ref.volume_method_version` par une migration modifierait
le contrôle historique D2C-00d (aucune méthode chargée par migration). L'inscription en base se fera par un outil explicite,
lorsque François aura indiqué le statut de droits et que R-08 sera tranchée (lot H ou F, à cadrer).

## 2. Fichiers

| Fichier | Nature |
|---|---|
| `packages/cubage/fiches/schaeffer-2026-12.json` | **nouvelles** données versionnées (trois fiches) |
| `packages/cubage/test/lote.test.ts` | tests LE-01 à LE-07 |
| `tooling/inventory/selftest-lote-engine-mutations.sh` | auto-contrôle par mutations des fiches (8 mutations) |
| `docker/runner/run-db-tests.sh` | ajout de l'auto-contrôle du lot E |
| `docs/step-5/5D_D2C_LOT_E_FICHES_SCHAEFFER.md` | ce document |

## 3. Tests

| Test | Vérification |
|---|---|
| LE-01 | trois fiches DRAFT, droits UNKNOWN, statut non vérifié, niveau BROUILLON ; motifs d'inutilisabilité explicites |
| LE-02 | valeurs de contrôle de la source rejouées (K-01, K-02), chacune citant sa source |
| LE-03 | profil des courbes recalculé (audit § 3.1 : N = 10, D = 20 et 60 cm) |
| LE-04 | structure : seule lacune déclarée (essences au calage) ; SchI non chargée |
| LE-05 | jamais VALIDÉ en l'état, même avec une qualification (statut, écorce, découpe, domaine, arrondis) |
| LE-06 | un choix explicite de SchR sur un arbre réel de test : non évaluable (fiche DRAFT), aucun volume |
| LE-07 | **copie de test** rendue utilisable (jamais une activation) : numéro 10 → 1,8 m³ ; numéro absent → refus ; numéro 25 hors plage → refus |
| Mutations (8) | formule, polynôme, activation, droits, vérification simulée, plage de numéros, écorce supposée, source retirée → au moins un test LE en échec |

## 4. Limites et questions ouvertes

- **Statut de droits des formules Schaeffer** : indiqué par François le 2026-12-07 au soir (« usage interne autorisé », non diffusable,
  à revoir avant toute commercialisation) **après** la rédaction des fiches : il sera porté par une nouvelle version des fiches (v2),
  la v1 restant telle quelle (droits UNKNOWN). Les fiches restent BROUILLON (R-08 ouverte).
- **R-08** (nature du volume, source de calage) : ouverte ; sans réponse, les fiches restent BROUILLON.
- Essences couvertes et calage du numéro : relèvent du gestionnaire au moment du choix (D2C-D12).
- Aucune fiche n'est en base, aucune n'est calculable. Le module flore reste très loin d'être terminé.

## 5. Résultats

Contrôles locaux : `evidence/local-5d-d2c-lote-docker-2026-12-07/` (conteneur lancé par l'assistant, PAS la validation Docker
de François) : run-4d (relance) base **1952/1952**, tous les auto-contrôles PASS dont **lot E 8/8**, Combes **26/26** ; run-5b
290/290 ; run-5c empreintes figées **12/12** ; run-5da PASS ; tsc 0 erreur ; unitaires **428/428**. Le premier run-4d (échec du témoin
des auto-contrôles antérieurs, cause et correction tracées) est conservé. Validation Docker par François : **EXÉCUTÉE le 2026-12-07, 4/4 PASS** (campagne commune G1 + E,
`evidence/docker-5d-d2c-lotg1e-2026-12-07/`).
