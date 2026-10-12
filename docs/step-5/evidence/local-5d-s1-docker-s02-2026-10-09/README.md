# Preuves locales — échec Docker S1-S02 (5D-S1) : analyse et correctif du contrôle — 2026-10-09

**Exécutions locales** (environnement de l'assistant, PostgreSQL 16.15, PostGIS 3.4.2 installé pour reproduire
l'environnement Docker, puis masqué pour la série sans PostGIS). **Ce ne sont pas des validations Docker.** Le journal
Docker `../docker-5d-c2e-2026-10-08/run-4d.log` n'est pas modifié. Statuts : 5D-C2e et 5D-S1 **EN COURS — VALIDATION
DOCKER EN ATTENTE**. Documentation : `docs/step-5/5D_S1_SECURITE_TRANSVERSALE.md` § K.

| Fichier | Contenu |
|---|---|
| `00-test-db-postgis-before.txt` | reproduction locale avec PostGIS AVANT correctif : 1553, 1552 PASS, S1-S02 seul en échec (même message que Docker) |
| `inventaire-secdef-avec-postgis.txt`, `…-sans-postgis.txt`, `…-diff.txt` | listes des fonctions SECURITY DEFINER ; une seule différence : `core.check_mu_version_geo_feature()` |
| `decomptes-secdef.txt` | 59 → 40 avec PostGIS, 58 → 39 sans ; 0 fonction d'extension ; empreinte de la liste des 39 |
| `sondes/probe-geo-feature.sql`, `probe-geo-feature.txt` | sonde de risque de la fonction (chemin applicatif réel) : réponses identiques, aucune fuite constatée |
| `avec-postgis/` | exécution complète après correctif, avec PostGIS (base 1553/1553 ; 5D-S1 25/25 ; …) |
| `sans-postgis/` | base 1462/1462 ; auto-contrôles 5D-S1 25/25 et 0033 14/14 sans PostGIS |

Les résultats `docs/step-5/results/` écrits par `run-5b` / `run-5c` / `run-5da` locaux ont été restaurés (non versionnés
par ce correctif).
