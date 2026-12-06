module Masks
  module Server
    module Captchas
      class Siteverify < Captcha
        class << self
          attr_writer :verify_url

          def verify_url
            @verify_url || superclass.try(:verify_url)
          end
        end

        private

          def verify(token, ip_address:, action:)
            answer = post_form(self.class.verify_url, secret: secret, response: token, remoteip: ip_address)

            Verdict.new(passed: answer["success"] == true && accepts?(answer, action: action), hostname: hostname(answer))
          end

          def hostname(answer)
            answer["hostname"]
          end

          def accepts?(_answer, action:)
            true
          end
      end
    end
  end
end
