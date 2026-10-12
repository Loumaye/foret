# Validation Docker exécutée par l'utilisateur — 5D-C2a (2026-10-07)

Résultats **rapportés par l'utilisateur** (sortie console). Ils ne sont pas reconstitués : seuls les fichiers de
`docker-runner-artifacts/` sont des preuves brutes.

Commandes, depuis le dépôt canonique :

```
docker compose run --rm runner run-4d
docker compose run --rm runner run-5b
docker compose run --rm runner run-5c
docker compose run --rm runner run-5da
```

## run-4d — premier passage : 1121/1122

Seul échec : **C2A-S03**. Obtenu `humusica,humus_simplified,rp2008_humus_forms`, attendu
`humus_simplified,humusica,rp2008_humus_forms` : tri `ORDER BY code` dépendant de la collation de la base.
Correction du test par l'utilisateur : `ORDER BY code COLLATE "C"` (ligne 73 de
`packages/db/test/step5d_c2a_pedo_foundation.test.sql`). Aucune règle métier, donnée, décision ni migration modifiée.
Empreinte finale du test : `fe5ec6f4992e842b7d042236a0235009e70000ab7a9d2e5091cf281286ab1aaa`.

## run-4d — passage final : PASS

- base de données Docker saine ; ordre des migrations OK (34 fichiers) ;
- `0023_pedo_foundation.sql` APPLIED, puis « déjà appliquée » à la seconde passe (idempotence) ;
- contrôles base **1122/1122 PASS**, FAIL 0 ;
- spatial général 21/21 ; search_path PostGIS 18/18 ; positions placettes 7/7 ; D1b spatial 26/26 ; C1 spatial 15/15 ;
- auto-contrôles : D1 10/10, D2a 12/12, C1 15/15, C2a témoin 120 contrôles FAIL 0, 24/24 mutations détectées ;
- Combes de bout en bout 26/26 ; harnais 4/4.

## run-5b : PASS

290/290 PASS, BLOCKED 2, INFO 20 ; auto-contrôle 13/13. B16 (relations SER ↔ communes non établies, couche officielle
non obtenue) et B34 (appartenance des communes à la SER G23 non vérifiable) sont historiques : pas un échec C2a.

## run-5c : deux tentatives ENVIRONMENT_NETWORK_FAILURE, puis PASS

- Tentatives 1 et 2 : Corepack tente de récupérer `pnpm@10.28.0` sur `registry.npmjs.org` →
  `UND_ERR_CONNECT_TIMEOUT` ; la dépendance `@foret/inventory-engine` est ensuite absente car `pnpm install` n'a pas
  abouti. Classement : **ENVIRONMENT_NETWORK_FAILURE** — ni échec fonctionnel 5C, ni échec C2a.
- Vérification : `curl` depuis le runner sur l'archive `pnpm-10.28.0.tgz` → HTTP/2 200.
- Relance : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 (BLOCKED 0, INFO 0 chacun) ; empreintes figées 12/12 ; PASS.
- Dette technique associée : `docs/step-5/RUNNER_OFFLINE_HARDENING_CANDIDATE.md`.

## run-5da : PASS

Lots CNPF : lint 0 erreur sur 2 lots ; `cnpf-douglas-2020` et `cnpf-chenes-blancs-2020` VERIFIED, origine
user_supplied, downloaded = false. Inventaire 5D-A 12/12 (632 entrées, BLOCKED 0) ; auto-contrôle inventaire 23/23
altérations détectées ; run-5c interne PASS (T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12) ;
préparation CNPF 2 documents, 15 citations ; 5D-A1 10/10 ; statut 5D-A PASS.
