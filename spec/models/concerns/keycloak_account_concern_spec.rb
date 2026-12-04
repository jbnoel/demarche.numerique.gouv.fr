# frozen_string_literal: true

describe KeycloakAccountConcern do
  let(:email) { 'usager@example.com' }
  let(:email_verified) { true }
  let(:auth) { KeycloakService::Authentication.new(sub: 'sub-1', email:, email_verified:, id_token: 'token') }

  subject { User.find_or_create_from_keycloak(auth) }

  it 'creates a confirmed account' do
    expect { subject }.to change(User, :count).by(1)
    expect(subject).to be_confirmed
    expect(subject.keycloak_sub).to eq('sub-1')
  end

  context 'with an existing account' do
    let!(:user) { create(:user, email:) }

    it 'links it' do
      expect(subject).to eq(user)
      expect(user.reload.keycloak_sub).to eq('sub-1')
    end

    context 'and an unverified email' do
      let(:email_verified) { false }

      it { is_expected.to be_nil }
    end

    context 'already linked to another identity' do
      before { user.update_columns(keycloak_sub: 'sub-2') }

      it { is_expected.to be_nil }
    end
  end
end
