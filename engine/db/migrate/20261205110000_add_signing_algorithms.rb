class AddSigningAlgorithms < ActiveRecord::Migration[8.1]
  def change
    add_column :tenants, :signing_algorithm, :string, default: "RS256", null: false
    add_column :clients, :id_token_signed_response_alg, :string
  end
end
