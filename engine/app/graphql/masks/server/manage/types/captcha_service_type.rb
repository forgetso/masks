module Masks
  module Server
    module Manage
      module Types
        class CaptchaServiceType < BaseObject
          field :service, ID, null: false
          field :label, String, null: false
          field :site_key_label, String, null: false
          field :secret_label, String, null: false
          field :signup_url, String, null: false, description: "Where a manager creates the site key and secret."
        end
      end
    end
  end
end
