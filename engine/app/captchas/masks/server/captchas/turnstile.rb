module Masks
  module Server
    module Captchas
      class Turnstile < Siteverify
        self.label = "Cloudflare Turnstile"
        self.signup_url = "https://dash.cloudflare.com/?to=/:account/turnstile"
        self.verify_url = "https://challenges.cloudflare.com/turnstile/v0/siteverify"

        hosts script: "https://challenges.cloudflare.com", frame: "https://challenges.cloudflare.com"

        private

          def hostname(answer)
            answer["hostname"] unless answer.dig("metadata", "result_with_testing_key") == true
          end
      end
    end
  end
end
