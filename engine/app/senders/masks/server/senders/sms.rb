module Masks
  module Server
    module Senders
      class Sms < Sender
        include Http

        NUMBER = /\A\+[1-9]\d{6,14}\z/

        self.kind = SMS

        def self.number(value)
          held = Actor.normalize_value_for(:phone, value)

          held&.match?(NUMBER) ? held : nil
        end

        def deliver(to:, body:)
          raise NotImplementedError
        end

        def deliver_test(to, journey:)
          number = self.class.number(to)

          raise Failed, "that is not a phone number in international form, like +15551234567" if number.nil?

          deliver(to: number, body: I18n.t("senders.test.sms", tenant: journey.heading))
        end

        private

          def sender
            self[:from]
          end
      end
    end
  end
end
