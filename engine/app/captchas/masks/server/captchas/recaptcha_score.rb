module Masks
  module Server
    module Captchas
      class RecaptchaScore < Recaptcha
        LOWEST = 0.5

        self.label = "Google reCAPTCHA, score"

        private

          def accepts?(answer, action:)
            answer["action"] == action && answer["score"].to_f >= LOWEST
          end
      end
    end
  end
end
