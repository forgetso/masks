class AddPkceRequiredToTenants < ActiveRecord::Migration[8.1]
  def change
    add_column :tenants, :pkce_required, :boolean, default: true, null: false
  end
end
