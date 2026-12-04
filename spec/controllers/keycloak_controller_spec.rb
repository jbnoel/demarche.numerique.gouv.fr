# frozen_string_literal: true

describe KeycloakController, type: :controller do
  before { allow(KeycloakService).to receive(:enabled?).and_return(true) }

  describe '#callback' do
    let(:auth) { KeycloakService::Authentication.new(sub: 'sub-1', email: 'usager@example.com', email_verified: true, id_token: 'token') }

    before do
      cookies.encrypted[KeycloakController::REQUEST_COOKIE_NAME] = { state: 'state', nonce: 'nonce', code_verifier: 'verifier' }.to_json
      allow(KeycloakService).to receive(:authenticate).and_return(auth)
    end

    it 'signs the user in' do
      get :callback, params: { code: 'code', state: 'state' }

      expect(controller.current_user.email).to eq('usager@example.com')
    end

    it 'rejects a wrong state' do
      get :callback, params: { code: 'code', state: 'other' }

      expect(controller.current_user).to be_nil
      expect(response).to redirect_to(root_path)
    end
  end
end
