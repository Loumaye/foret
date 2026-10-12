# Validation Docker exécutée par l'utilisateur — 5D-C2b2a (2026-10-07)

Résultats **rapportés par l'utilisateur** à partir des sorties console réellement obtenues. Ils ne sont pas reconstitués : seuls les fichiers de `docker-runner-artifacts/` sont des preuves brutes archivées.

Commandes exécutées depuis le dépôt canonique :

```text
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

## run-4d — premier passage : 1212/1213

Seul échec : **C2B2A-U04**. Les empreintes individuelles de `0021`, `0022`, `0022s` et `0023` étaient conformes ; seule l'empreinte agrégée différait (`90d3f6eade71be23c41e286708d07227` attendu, `da84f0041385e13ce548c0d6c0242685` obtenu).

Cause établie : `ORDER BY version` dépendait de la collation de la base. L'ordre Docker plaçait notamment `0004b_reference_seed` avant `0004_reference_core` et `0008s_postgis_access` avant `0008_user_confirmation`.

Correction appliquée uniquement au test `packages/db/test/step5d_c2b2a_safe_pedo_references.test.sql` : les deux agrégations de C2B2A-U04 utilisent désormais `ORDER BY version COLLATE "C"`.

Aucune migration historique, règle métier, donnée pédologique, décision scientifique ou juridique n'a été modifiée.

Traçabilité de cette correction : le snapshot local conserve l'ancienne empreinte du test `9bba22c01f253f05133a2f12b799e7daf7cf5e04b5bd3bcc32cdfc92ed9a70d8` ; après ajout des deux `COLLATE "C"`, l'empreinte finale est `c799a1efabe32c3f6309512ffbdf86a9337bbcc7c7b0407a21f5f9e7cc0a94d6`.

## run-4d — passage final : PASS

- ordre des migrations : 35 fichiers ;
- `0024_safe_pedo_references.sql` appliquée puis idempotente au second passage ;
- base : **1213/1213 PASS, FAIL 0** ;
- spatial : **21/21** ; search_path PostGIS : **18/18** ; positions : **7/7** ; D1b spatial : **26/26** ; C1 spatial : **15/15** ;
- mutations : D1 **10/10**, D2a **12/12**, C1 **15/15**, C2a **24/24**, C2b2a **19/19** avec témoin 91 contrôles, FAIL 0 ;
- Combes : **26/26 PASS** ; harnais : **4/4 PASS**.

## run-5b — PASS

**290/290 PASS ; BLOCKED 2 ; INFO 20 ; auto-contrôle 13/13.**

B16 et B34 sont les deux blocages historiques liés à l'absence de couche géographique officielle SER ↔ communes ; ils ne constituent pas un échec C2b2a.

## run-5c — PASS

T1 **38/38**, T2a **44/44**, T2b **44/44**, T2c **52/52**, empreintes figées **12/12** ; BLOCKED 0, INFO 0.

## run-5da — PASS

Lint CNPF 0 erreur / 2 lots ; inventaire 5D-A **12/12** (632 entrées, BLOCKED 0) ; auto-contrôle inventaire **23/23** ; run-5c interne PASS ; préparation CNPF 2 documents / 15 citations ; 5D-A1 **10/10** ; empreintes **12/12**.

## Conclusion technique

Les quatre runners requis sont PASS après correction du seul problème de collation du test C2B2A-U04.

**5D-C2b2a — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Cette validation ne constitue ni une validation scientifique des référentiels pédologiques, ni une validation juridique de la transcription réglementaire.
