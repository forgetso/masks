module Masks
  module Server
    module Captchas
      class FriendlyCaptcha < Captcha
        self.label = "Friendly Captcha"
        self.secret_label = "API key"
        self.signup_url = "https://app.friendlycaptcha.eu"

        hosts script: "https://cdn.jsdelivr.net/npm/@friendlycaptcha/sdk@1.1.5/",
              frame: "https://*.frcapi.com", connect: "https://*.frcapi.com"

        def self.endpoint
          "global"
        end

        def as_json(*)
          super.merge("endpoint" => self.class.endpoint)
        end

        private

          def verify(token, ip_address:, action:)
            answer = post_json("https://#{self.class.endpoint}.frcapi.com/api/v2/captcha/siteverify",
                               { response: token, sitekey: site_key }, "X-API-Key" => secret)

            Verdict.new(passed: answer["success"] == true, hostname: answer.dig("data", "challenge", "origin"))
          end
      end
    end
  end
end
