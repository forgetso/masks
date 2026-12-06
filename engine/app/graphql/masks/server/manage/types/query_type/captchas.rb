module Masks
  module Server
    module Manage
      module Types
        class QueryType
          module Captchas
            extend ActiveSupport::Concern

            included do
              field :captcha_services, [ CaptchaServiceType ], null: false,
                    description: "The captcha services masks can ask a person to pass before signing in or signing up."
            end

            def captcha_services
              Masks::Server::Captcha.services.map do |klass|
                { service: klass.service, label: klass.label, site_key_label: klass.site_key_label,
                  secret_label: klass.secret_label, signup_url: klass.signup_url }
              end
            end
          end
        end
      end
    end
  end
end
