# frozen_string_literal: true

module KeycloakAccountConcern
  extend ActiveSupport::Concern

  class_methods do
    # The account linked to this identity, else the one with the same email
    # (linked on the way), else a new one. Nil when the identity cannot be
    # trusted for any account.
    def find_or_create_from_keycloak(auth)
      user = find_by(keycloak_sub: auth.sub)
      return user if user

      # An unverified email would let anyone take over the matching account.
      return if auth.email.blank? || !auth.email_verified

      user = find_by(email: auth.email)

      if user.nil?
        user = create!(
          email: auth.email,
          keycloak_sub: auth.sub,
          password: Devise.friendly_token(64),
          confirmed_at: Time.current
        )
        user.after_confirmation
      elsif user.keycloak_sub.present?
        # Already linked to another identity: left to the support to sort out.
        return
      else
        first_confirmation = !user.confirmed?
        user.update_columns(keycloak_sub: auth.sub, confirmed_at: user.confirmed_at || Time.current)
        user.after_confirmation if first_confirmation || user.unverified_email?
      end

      user
    end
  end
end
