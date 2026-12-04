# frozen_string_literal: true

class KeycloakController < ApplicationController
  include TrustedDeviceConcern

  REQUEST_COOKIE_NAME = :keycloak_request

  before_action :ensure_enabled

  def login
    request_data = KeycloakService.authorization_request

    cookies.encrypted[REQUEST_COOKIE_NAME] = {
      value: request_data.slice(:state, :nonce, :code_verifier).to_json,
      expires: 10.minutes.from_now,
      secure: Rails.env.production?,
      httponly: true,
      same_site: :lax,
    }

    redirect_to request_data[:uri], allow_other_host: true
  end

  def callback
    pending = JSON.parse(cookies.encrypted[REQUEST_COOKIE_NAME] || '{}')
    cookies.delete REQUEST_COOKIE_NAME

    if params[:code].blank? || pending['state'].blank? || pending['state'] != params[:state]
      return failure
    end

    auth = KeycloakService.authenticate(params[:code], nonce: pending['nonce'], code_verifier: pending['code_verifier'])
    user = User.find_or_create_from_keycloak(auth)

    return failure if user.nil? || !user.active_for_authentication?

    replace_session(user, login_method: :keycloak)
    Rails.cache.write(KeycloakController.id_token_cache_key(Current.user_session), auth.id_token, expires_in: 1.week)
    user.update_preferred_domain(Current.host)
    finish_pending_trusted_device_renewal(user)

    redirect_to stored_location_for(:user) || root_path
  rescue Rack::OAuth2::Client::Error, OpenIDConnect::Exception, JSON::JWT::Exception, ActiveRecord::RecordInvalid => e
    Sentry.capture_exception(e)
    failure
  end

  def self.id_token_cache_key(user_session) = "keycloak:id_token:#{user_session.id}"

  private

  def ensure_enabled
    head :not_found if !KeycloakService.enabled?
  end

  # Not to the sign in page: it leads back to Keycloak, which would loop.
  def failure
    redirect_to root_path, alert: t('errors.messages.keycloak.connexion')
  end

  # The email link followed while signed out, see Users::SessionsController#sign_in_by_link
  def finish_pending_trusted_device_renewal(user)
    token_id = session.delete(:trusted_device_token_id)
    return if token_id.nil? || user.instructeur.nil?

    token = TrustedDeviceToken.find_by(id: token_id, instructeur_id: user.instructeur.id)
    return if token.nil? || !token.token_valid?

    trust_device(token.created_at, user.instructeur, token)
    user.update!(email_verified_at: Time.current)
    flash[:notice] = trusted_device_renewal_notice(token)
  end
end
