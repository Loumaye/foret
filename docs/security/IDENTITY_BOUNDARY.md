# Frontière d'identité OIDC

## Chaîne imposée

```text
Authorization: Bearer <token>
  → IdentityVerifier.verify()           signature (JWKS), iss, aud, exp, nbf vérifiés côté serveur
  → VerifiedIdentity { issuer, subject }
  → organisation choisie par le client (seule donnée client acceptée)
  → transaction
  → app.set_context_for_subject(issuer, subject, organisation)
       résout core.app_user (auth_issuer, auth_subject)
       refuse : identité inconnue, utilisateur désactivé, appartenance absente ou révoquée, organisation archivée
  → contexte PostgreSQL lié à la transaction (RLS)
```

Aucun `user_id` fourni par le client ne peut devenir l'identité du contexte : le rôle `foret_app` n'a plus le droit d'appeler `app.set_context(user_id, …)` (migration 0005b, test I01).

## Garanties déjà testées en base (Phase A+)

| Id | Garantie |
| --- | --- |
| I01 | Le rôle applicatif ne peut pas choisir un user_id |
| I02 | Sujet inconnu refusé |
| I03 | Utilisateur de A demandant le contexte de B refusé |
| I04 | Appartenance révoquée refusée |
| I05 | Utilisateur désactivé refusé |
| I06 | Organisation archivée refusée |
| I07 | Même subject chez un autre émetteur : identité distincte |
| I08 | Identité incomplète refusée |
| I09 | Contexte forgé par écriture directe refusé |
| I10–I11 | Le contexte porte l'utilisateur résolu en interne |

## Tests d'intégration API à écrire en Phase B — statut NOT_STARTED

| Id | Scénario | Attendu |
| --- | --- | --- |
| API-I01 | Token valide de A, organisation de B demandée | 403, aucune donnée |
| API-I02 | `user_id` ajouté ou modifié dans le corps, la requête ou un en-tête | ignoré ; identité = token |
| API-I03 | Token valide, organisation sans appartenance | 403 |
| API-I04 | Appartenance révoquée après émission du token | 403 dès la requête suivante |
| API-I05 | Utilisateur désactivé, token encore valide | 403 |
| API-I06 | Token expiré, mauvaise audience, mauvais émetteur, signature invalide | 401 |
| API-I07 | Absence de token | 401 |
