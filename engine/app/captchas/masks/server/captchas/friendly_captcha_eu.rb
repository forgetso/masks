module Masks
  module Server
    module Captchas
      class FriendlyCaptchaEu < FriendlyCaptcha
        self.label = "Friendly Captcha, EU endpoint"

        def self.endpoint
          "eu"
        end
      end
    end
  end
end
