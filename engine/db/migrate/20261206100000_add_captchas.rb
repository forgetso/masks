class AddCaptchas < ActiveRecord::Migration[8.1]
  def change
    add_column :tenants, :captcha_service, :string
    add_column :tenants, :captcha_site_key, :string
    add_column :tenants, :captcha_secret, :text
    add_column :sign_in_policies, :captcha, :string, default: "off", null: false
  end
end
