# frozen_string_literal: true

module KeycloakConfig
  module_function

  def client_config
    oidc.endpoints.merge(
      client_id: ENV.fetch('KEYCLOAK_CLIENT_ID'),
      identifier: ENV.fetch('KEYCLOAK_CLIENT_ID'),
      secret: ENV.fetch('KEYCLOAK_CLIENT_SECRET'),
      redirect_uri: ENV.fetch('KEYCLOAK_REDIRECT_URI')
    )
  end

  def jwks_for(raw_id_token) = oidc.jwks_for_raw_token(raw_id_token)

  def refresh! = oidc.refresh!

  # The issuer is the realm URL: https://host/realms/<realm>
  def oidc = OidcConfig.new("keycloak", base_url: ENV.fetch('KEYCLOAK_ISSUER'))
end
