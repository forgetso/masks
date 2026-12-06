module Masks
  module Server
    module Manage
      module Types
        class CaptchaType < BaseObject
          field :service, String, null: false
          field :label, String, null: false
          field :site_key, String, null: false
          field :secret_held, Boolean, null: false
        end
      end
    end
  end
end
