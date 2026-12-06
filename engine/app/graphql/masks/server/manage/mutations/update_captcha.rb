module Masks
  module Server
    module Manage
      module Mutations
        class UpdateCaptcha < BaseMutation
          requires :security

          argument :service, String, required: false,
                                     description: "The captcha service to use. An empty string removes the captcha, and every policy stops asking for it."
          argument :site_key, String, required: false, description: "The public key the sign-in page shows the captcha with."
          argument :secret, String, required: false, description: "The secret masks checks answers with. Empty keeps the one held."

          field :tenant, Types::TenantType, null: false

          def resolve(service: nil, site_key: nil, secret: nil)
            tenant = Current.tenant

            if service == ""
              tenant.assign_attributes(captcha_service: nil, captcha_site_key: nil, captcha_secret: nil)
            else
              unless service.nil?
                Masks::Server::Captcha.service_for(service) || refuse!("there is no captcha service called #{service}")

                tenant.captcha_secret = nil if service != tenant.captcha_service && secret.blank?
                tenant.captcha_service = service
              end

              tenant.captcha_site_key = site_key.strip.presence unless site_key.nil?
              tenant.captcha_secret = secret.strip if secret.present?

              refuse!("choose a captcha service first") if tenant.captcha_service.nil?
              refuse!("the captcha needs a site key") if tenant.captcha_site_key.blank?
              refuse!("the captcha needs a secret") if tenant.captcha_secret.blank?
            end

            save!(tenant)

            audit!(Masks::Server::Event::TENANT_UPDATED, name: tenant.name, captcha: tenant.captcha_service || "none")

            { tenant: tenant }
          end
        end
      end
    end
  end
end
