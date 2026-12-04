# Connexion par Keycloak

Quand `KEYCLOAK_ISSUER` est défini, Keycloak remplace la connexion par mot de passe,
FranceConnect(+) et ProConnect. Les super-admins gardent leur connexion locale.

## Client Keycloak

- Type OpenID Connect, « Client authentication » activée, « Standard flow » seul
- PKCE : S256
- Valid redirect URIs : `https://<hôte>/keycloak/callback`
- Valid post logout redirect URIs : `https://<hôte>/logout`
- Scopes `email` et `profile` ; l'email doit être vérifié (`email_verified`)

## Application

Variables : voir `config/env.example.optional` (`KEYCLOAK_*`). Puis `bin/rails db:migrate`.
L'issuer doit être en HTTPS. Avec plusieurs noms de domaine, une seule URL de retour est gérée.

## Comptes

Rattachement par `sub`, sinon par email vérifié, sinon création d'un compte usager.
Les rôles (instructeur, administrateur…) restent gérés dans l'application.

Un email vérifié côté Keycloak donne accès au compte du même email : n'autorisez
pas les utilisateurs à déclarer un email non vérifié ou un fournisseur d'identité peu fiable.

## À savoir

- Le contrôle « appareil de confiance » (lien par email) des instructeurs reste actif.
- Les démarches restreintes à ProConnect ou FranceConnect ne sont pas prises en charge.
- La double authentification des agents est à imposer dans Keycloak.
- Les liens et formulaires « mot de passe » / « changer d'email » restent affichés
  mais redirigent sans effet.
- Une nouvelle route de connexion ajoutée en amont doit être déclarée dans
  `app/controllers/concerns/keycloak_only_concern.rb`.
