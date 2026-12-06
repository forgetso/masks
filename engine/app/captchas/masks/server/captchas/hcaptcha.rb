module Masks
  module Server
    module Captchas
      class Hcaptcha < Siteverify
        HOSTS = [ "https://hcaptcha.com", "https://*.hcaptcha.com" ].freeze

        self.label = "hCaptcha"
        self.signup_url = "https://dashboard.hcaptcha.com/sites"
        self.verify_url = "https://api.hcaptcha.com/siteverify"

        hosts script: HOSTS, frame: HOSTS, style: HOSTS, connect: HOSTS

        private

          def verify(token, ip_address:, action:)
            answer = post_form(self.class.verify_url, secret: secret, response: token, remoteip: ip_address, sitekey: site_key)

            Verdict.new(passed: answer["success"] == true, hostname: answer["hostname"])
          end
      end
    end
  end
end
