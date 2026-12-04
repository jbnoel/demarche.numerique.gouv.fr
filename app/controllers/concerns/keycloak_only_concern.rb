# frozen_string_literal: true

# When Keycloak is configured, it is the only way in for every account but the
# super admins. All the local sign in routes are closed here, in one place, so
# that merging upstream stays easy. A new upstream sign in route must be added.
module KeycloakOnlyConcern
  extend ActiveSupport::Concern

  # controller path => closed actions (:all for every one of them)
  CLOSED_ACTIONS = {
    'users/sessions' => ['new', 'create'],
    'users/registrations' => :all,
    'users/confirmations' => :all,
    'users/passwords' => :all,
    'users/profil_passwords' => :all,
    'users/activate' => ['new', 'create'],
    'users/profil' => ['update_email'],
    'experts/avis' => ['sign_up', 'update_expert'],
    'recoveries' => :all,
    'france_connect' => :all,
    'france_connect_plus' => :all,
    'pro_connect' => :all,
  }.freeze

  included do
    before_action :redirect_to_keycloak
  end

  private

  def redirect_to_keycloak
    return if !KeycloakService.enabled?

    closed = CLOSED_ACTIONS[controller_path]
    return if closed != :all && !closed&.include?(action_name)

    if user_signed_in?
      redirect_to root_path
    else
      # An expert following an invitation comes back to their opinions.
      store_location_for(:user, expert_all_avis_path) if controller_path == 'experts/avis'
      redirect_to keycloak_login_path, status: :see_other
    end
  end
end
