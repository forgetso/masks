module Masks
  module Server
    module Captchas
      class Recaptcha < Siteverify
        self.label = "Google reCAPTCHA, checkbox"
        self.signup_url = "https://www.google.com/recaptcha/admin/create"
        self.verify_url = "https://www.google.com/recaptcha/api/siteverify"

        hosts script: [ "https://www.google.com/recaptcha/", "https://www.gstatic.com/recaptcha/" ],
              frame: [ "https://www.google.com/recaptcha/", "https://recaptcha.google.com/recaptcha/" ],
              connect: "https://www.google.com/recaptcha/"

        TEST_HOST = "testkey.google.com".freeze

        private

          def hostname(answer)
            answer["hostname"] unless answer["hostname"] == TEST_HOST
          end
      end
    end
  end
end
