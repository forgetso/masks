module Masks
  module Server
    module Captchas
      class Mtcaptcha < Captcha
        HOSTS = [ "https://service.mtcaptcha.com", "https://service2.mtcaptcha.com" ].freeze

        self.label = "MTCaptcha"
        self.secret_label = "Private key"
        self.signup_url = "https://admin.mtcaptcha.com"

        hosts script: HOSTS, frame: HOSTS

        private

          def verify(token, ip_address:, action:)
            query = URI.encode_www_form(privatekey: secret, token: token)
            answer = get("https://service.mtcaptcha.com/mtcv1/api/checktoken?#{query}")

            Verdict.new(passed: answer["success"] == true, hostname: answer.dig("tokeninfo", "hostname"))
          end
      end
    end
  end
end
