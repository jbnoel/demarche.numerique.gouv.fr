# frozen_string_literal: true

class KeycloakService
  include OpenIDConnect

  Authentication = Data.define(:sub, :email, :email_verified, :id_token)

  def self.enabled? = ENV['KEYCLOAK_ISSUER'].present?

  def self.authorization_request
    state = SecureRandom.hex(16)
    nonce = SecureRandom.hex(16)
    code_verifier = SecureRandom.urlsafe_base64(64)

    uri = OpenIDConnect::Client.new(KeycloakConfig.client_config).authorization_uri(
      scope: [:openid, :email, :profile],
      state:,
      nonce:,
      code_challenge: Base64.urlsafe_encode64(Digest::SHA256.digest(code_verifier), padding: false),
      code_challenge_method: 'S256'
    )

    { uri:, state:, nonce:, code_verifier: }
  end

  def self.authenticate(code, nonce:, code_verifier:)
    conf = KeycloakConfig.client_config
    client = OpenIDConnect::Client.new(conf)
    client.authorization_code = code

    access_token = client.access_token!(client_auth_method: :basic, code_verifier:)

    id_token = ResponseObject::IdToken.decode(access_token.id_token, KeycloakConfig.jwks_for(access_token.id_token))
    id_token.verify!(issuer: conf[:issuer], client_id: conf[:client_id], nonce:)

    user_info = access_token.userinfo!.raw_attributes
    # OpenID Connect Core 5.3.2
    if user_info['sub'] != id_token.sub
      raise ResponseObject::IdToken::InvalidToken.new('Invalid user info: sub does not match the ID token')
    end

    Authentication.new(
      sub: id_token.sub,
      email: user_info['email'].to_s.strip.downcase,
      email_verified: user_info['email_verified'] == true,
      id_token: access_token.id_token
    )
  end

  def self.logout_url(id_token, post_logout_redirect_uri:)
    conf = KeycloakConfig.client_config
    query = { client_id: conf[:client_id], id_token_hint: id_token, post_logout_redirect_uri: }.compact

    "#{conf[:end_session_endpoint]}?#{query.to_query}"
  end
end
