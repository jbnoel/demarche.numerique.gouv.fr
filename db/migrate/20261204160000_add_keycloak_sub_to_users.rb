# frozen_string_literal: true

class AddKeycloakSubToUsers < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_column :users, :keycloak_sub, :string
    add_index :users, :keycloak_sub, unique: true, algorithm: :concurrently
  end
end
