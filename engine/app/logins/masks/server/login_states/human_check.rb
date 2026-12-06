module Masks
  module Server
    module LoginStates
      class HumanCheck < LoginState
        PASSED = :human
        LIFETIME = 30.minutes
        GUARDED = { "identify" => "sign_in", "signup" => "signup" }.freeze

        accepts :captcha

        GUARDED.each do |guarded, action|
          handles guarded do
            check!(action) if guarding?(guarded)
          end
        end

        def enabled?
          captcha.present? && !login.first_run? && !login.signed_in? && login.policy.captcha != SignInPolicy::OFF
        end

        def passed?
          touched?(PASSED)
        end

        def as_json
          return {} if passed?

          { "captcha" => captcha.as_json.merge("everyone" => login.policy.captcha == SignInPolicy::ALWAYS) }
        end

        private

          def captcha
            return @captcha if defined?(@captcha)

            @captcha = Captcha.for(tenant)
          end

          def guarding?(event)
            !passed? && login.policy.captcha_on?(event)
          end

          def check!(action)
            token = update(:captcha).to_s

            if token.blank?
              warn! "captcha-missing", field: "captcha"
            elsif captcha.passes?(token, ip_address: request_ip, host: request_host, action: action)
              return factored!(PASSED, expiry: LIFETIME)
            else
              refused! "captcha"
              warn! "captcha-failed", field: "captcha"
            end

            halt!
          rescue Captcha::Unreachable
            warn! "captcha-unreachable", field: "captcha"
            halt!
          end

          def request_ip
            Current.ip_address
          end

          def request_host
            URI(Current.origin.to_s).host
          rescue URI::InvalidURIError
            nil
          end
      end
    end
  end
end
