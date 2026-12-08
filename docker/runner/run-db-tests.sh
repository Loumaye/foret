#!/usr/bin/env bash
# Copie le dépôt dans le conteneur (évite les liens symboliques sur le disque Windows),
# lance pnpm test:db contre le service « db », vérifie les 21 tests spatiaux,
# puis recopie les résultats dans docs/phase-a/results du dépôt, même en cas d'échec.
set -euo pipefail
rm -rf /work && mkdir -p /work
cd /src
tar --exclude='./node_modules' --exclude='./packages/*/node_modules' --exclude='./data' -cf - . | tar -xf - -C /work
cd /work
find . -name '*.sh' -o -name '*.sql' | xargs sed -i 's/\r$//'     # au cas où des fins de ligne Windows seraient présentes
copy_back() { mkdir -p /src/docs/phase-a/results && cp -r /work/docs/phase-a/results/. /src/docs/phase-a/results/ 2>/dev/null || true; }
trap copy_back EXIT
COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install --offline || COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install
node tooling/check-migration-order.ts
# 5D-D2c lot B (décision Q-T5) : garde contre la sélection automatique de tarif de l'ancien moteur (échec = arrêt).
node tooling/check-dendro-guard.ts 2>&1 | tee docs/phase-a/results/dendro-guard.txt
pnpm test:db
node tooling/verify-spatial.ts
# 5D-D1b : auto-contrôle par mutations sur bases jetables (la base de test principale n'est pas modifiée).
bash packages/db/scripts/selftest-d1-mutations.sh
# 5D-D2a : auto-contrôle par mutations des gardes de 0021 (bases jetables foret_d2a_mut_*).
bash packages/db/scripts/selftest-d2a-mutations.sh
# 5D-C1 : auto-contrôle par mutations des gardes de 0022 / 0022s (bases jetables foret_c1_mut_* ; tests spatiaux C1 si PostGIS).
bash packages/db/scripts/selftest-c1-mutations.sh
# 5D-C2a : auto-contrôle par mutations des gardes de 0023 (bases jetables foret_c2a_mut_* ; aucune partie spatiale).
bash packages/db/scripts/selftest-c2a-mutations.sh
# 5D-C2b2a : auto-contrôle par mutations des gardes de 0024 (bases jetables foret_c2b2a_mut_* ; aucune partie spatiale).
bash packages/db/scripts/selftest-c2b2a-mutations.sh
# 5D-D1-16 : auto-contrôle de 0025 (mutations, contrôle préalable, concurrence ; bases jetables foret_d116_mut_*).
bash packages/db/scripts/selftest-d1-16-mutations.sh
# 5D-C2b2b (0026) : auto-contrôle par mutations des paramètres de calcul et de l'empreinte (bases jetables foret_c2bb_mut_*).
bash packages/db/scripts/selftest-c2b2b-mutations.sh
# 5D-C2c : conversion de pente de bout en bout (base jetable foret_pedo_e2e, orchestrateur réel) et auto-contrôle par
# mutations du moteur pur @foret/pedo-engine (copies jetables du paquet).
bash tooling/pedo/slope-e2e.sh
bash tooling/pedo/selftest-pedo-engine-mutations.sh
# 5D-C2d : restitution métier pédologique en lecture seule, de bout en bout (base jetable foret_pedo_restit_e2e, commande
# réelle show-pedo-restitution.ts) et auto-contrôle par mutations du module pur @foret/pedo-restitution.
bash tooling/pedo/restitution-e2e.sh
bash tooling/pedo/selftest-pedo-restitution-mutations.sh
# 5D-C2e : saisie et correction des observations brutes de pente, de bout en bout (base jetable foret_pedo_entry_e2e,
# commande réelle enter-slope-observation.ts, calcul 5D-C2c lancé explicitement, consultation 5D-C2d) et auto-contrôle
# par mutations du module pur @foret/slope-entry.
bash tooling/pedo/slope-entry-e2e.sh
bash tooling/pedo/selftest-slope-entry-mutations.sh
# 5D-C2e (0027) : auto-contrôle par mutations du correctif de portée du trigger d'insertion des observations C1
# (bases jetables foret_c2es_mut_*).
bash packages/db/scripts/selftest-c2e-scope-mutations.sh
# 5D-C2e (0028) : auto-contrôle par mutations du correctif de portée des triggers pédologiques de 0023 et 0024, puis
# contrôle de concurrence à deux sessions (bases jetables foret_c2ep_mut_*, foret_c2ep_conc).
bash packages/db/scripts/selftest-c2e-pedo-scope-mutations.sh
# 5D-C2e (0029) : auto-contrôle par mutations du correctif de portée des liens de pièces jointes (garde SECURITY INVOKER
# sur core.attachment_link), puis contrôle de verrous à deux sessions (bases jetables foret_c2ea_mut_*, foret_c2ea_conc).
bash packages/db/scripts/selftest-c2e-attachment-scope-mutations.sh
# 5D-S1 (0030 → 0032) : auto-contrôle par mutations de la sécurité transversale des accès inter-organisations (corpus,
# inventaire, pièces sources, versions d'UG, lecture des liens), puis contrôle de verrous à deux sessions (bases jetables
# foret_s1_mut_*, foret_s1_conc).
bash packages/db/scripts/selftest-s1-access-scope-mutations.sh
# 5D-S1, décision 1 (0033) : auto-contrôle par mutations de la garde des références directes à core.attachment (huit
# tables), contre-épreuve sans 0033 comprise (bases jetables foret_s1r_mut_*).
bash packages/db/scripts/selftest-s1-attachment-refs-mutations.sh
# 5D-D2b.1 (0034, 0035) : auto-contrôle par mutations du protocole de mesure étendu, contrôle préalable CA-24 compris
# (empreintes des versions ACTIVE créées avant 0034 recalculées après ; bases jetables foret_d2b1_mut_*), calculs de mesure
# de bout en bout par l'orchestrateur réel (base jetable foret_meas_e2e) et auto-contrôle par mutations du moteur pur
# @foret/measurement-engine (copies jetables du paquet).
bash packages/db/scripts/selftest-d2b1-mutations.sh
bash tooling/inventory/measurement-e2e.sh
bash tooling/inventory/selftest-measurement-engine-mutations.sh
# 5D-D2c (0036) : auto-contrôle par mutations du catalogue de cubage, des choix, des volumes saisis et des exécutions (bases
# jetables foret_d2c_mut_*), puis des moteurs purs @foret/caliper-inventory et @foret/cubage (copies jetables des paquets).
bash packages/db/scripts/selftest-d2c-mutations.sh
bash tooling/inventory/selftest-caliper-cubage-mutations.sh
# 5D-D2c lot B : tests DG-* et auto-contrôle par mutations de la garde dendro (copies jetables tooling/guard/.mut).
bash tooling/guard/selftest-dendro-guard-mutations.sh
# 5D-D2c lot C (0037) : auto-contrôle par mutations de la qualification scientifique, des arrondis, des profils d'écorce, des
# campagnes et protocoles de terrain, des arbres limites et de la désignation de référence (bases jetables foret_lotc_mut_*),
# puis des règles pures du lot C dans @foret/cubage et @foret/caliper-inventory (copies jetables des paquets).
bash packages/db/scripts/selftest-lotc-mutations.sh
bash tooling/inventory/selftest-lotc-engine-mutations.sh
# 5D-D2c lot D (0038, Q-T3) : auto-contrôle par mutations des mesures supplémentaires et de leur provenance, et du catalogue
# remplacé (bases jetables foret_lotd_mut_*), puis des règles pures du lot D dans @foret/caliper-inventory et @foret/cubage.
bash packages/db/scripts/selftest-lotd-mutations.sh
bash tooling/inventory/selftest-lotd-engine-mutations.sh
# 5D-D2c lot G1 (0039, R-10 ; restitution D2C-D8, R-04, R-01) : auto-contrôle par mutations du référentiel du volume empilé
# (bases jetables foret_lotg1_mut_*), puis des règles pures de restitution de @foret/cubage.
bash packages/db/scripts/selftest-lotg1-mutations.sh
bash tooling/inventory/selftest-lotg1-engine-mutations.sh
# 5D-D2c lot E : auto-contrôle par mutations des fiches Schaeffer en BROUILLON (données packages/cubage/fiches ; aucune base).
bash tooling/inventory/selftest-lote-engine-mutations.sh
# 5D-D2c lot F (0040, R-05 option A ; volumes par UG ; arbres ajoutés tardivement) : auto-contrôles par mutations de la base
# (bases jetables foret_lotf_mut_*) et des règles pures (@foret/cubage units.ts, @foret/caliper-inventory campaign.ts).
bash packages/db/scripts/selftest-lotf-mutations.sh
bash tooling/inventory/selftest-lotf-engine-mutations.sh
# 5D-D2c lot F2 (0041 ; orchestrateur de cubage) : auto-contrôles par mutations (surface d'UG validée ; correspondance export →
# moteurs) et orchestrateur de bout en bout sur une base jetable (foret_cubage_e2e, lecture seule).
bash packages/db/scripts/selftest-lotf2-mutations.sh
bash tooling/inventory/selftest-lotf2-engine-mutations.sh
bash tooling/inventory/cubage-campaign-e2e.sh
# 5D-D2c lot H (0042, Q-T4, Q-T6 ; barèmes personnels du gestionnaire) : auto-contrôles par mutations (origine déclarée ;
# lecture et contrôle du barème) et saisie de bout en bout sur une base jetable (foret_tariff_e2e).
bash packages/db/scripts/selftest-loth-mutations.sh
bash tooling/inventory/selftest-loth-engine-mutations.sh
bash tooling/inventory/manager-tariff-import-e2e.sh
# 5D-D2c lot G2 (fichiers pour Excel en français, sans base) : auto-contrôle par mutations du module de mise en forme ; les
# fichiers eux-mêmes sont contrôlés de bout en bout par cubage-campaign-e2e.sh (CC-11, CC-12).
bash tooling/inventory/selftest-lotg2-engine-mutations.sh
# 5D-D2c lot H2 (barème construit depuis les mesures du gestionnaire, sans base) : auto-contrôle par mutations du module et
# contrôle de bout en bout (mesures → barème → import du lot H en contrôle seul).
bash tooling/inventory/selftest-loth2-engine-mutations.sh
bash tooling/inventory/tariff-builder-e2e.sh
# 5D-D2c lot M1 (fiche de martelage, échelle de qualité déclarée par le gestionnaire, sans base) : auto-contrôle par
# mutations du module et contrôle de bout en bout (arbres et échelle Excel → fichiers).
bash tooling/inventory/selftest-lotm1-engine-mutations.sh
bash tooling/inventory/marking-sheet-e2e.sh
# 5D-D2c lot G2b (stères dans les fichiers pour Excel, coefficient choisi par le gestionnaire) : auto-contrôle par mutations ;
# le bout en bout est dans cubage-campaign-e2e.sh (CC-13, CC-14).
bash tooling/inventory/selftest-lotg2b-engine-mutations.sh
# 5D-D2c lot F3 (groupes d'affectation 0011 confirmés présentés comme suggestions à côté du rattachement 0040) : auto-contrôle
# par mutations ; le bout en bout est dans cubage-campaign-e2e.sh (CC-15 → CC-18).
bash tooling/inventory/selftest-lotf3-engine-mutations.sh
# 5D-D2c lot M2 (échelle de qualité et notes par arbre en base, migration 0043 ; fiche de martelage avec les volumes de la méthode
# choisie) : auto-contrôles par mutations de la base et du module, et contrôle de bout en bout (base jetable).
bash packages/db/scripts/selftest-lotm2-mutations.sh
bash tooling/inventory/selftest-lotm2-engine-mutations.sh
bash tooling/inventory/marking-campaign-e2e.sh
# 5D-D2c lot M3 (martelage pratique : modèles d'échelle facultatifs, échelle déclarée depuis Excel, feuille de notation et import
# des notes tout ou rien ; aucune migration) : auto-contrôle par mutations du module et contrôle de bout en bout (base jetable).
bash tooling/inventory/selftest-lotm3-engine-mutations.sh
bash tooling/inventory/marking-grades-e2e.sh
