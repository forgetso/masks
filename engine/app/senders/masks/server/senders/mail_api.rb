module Masks
  module Server
    module Senders
      class MailApi < Mail
        include Http

        class Delivery
          attr_reader :settings

          def initialize(settings)
            @settings = settings
          end

          def deliver!(message)
            settings.fetch(:sender).deliver_mail(message)
          end
        end

        def delivery_method
          [ Delivery, { sender: self } ]
        end

        def deliver_mail(message)
          raise NotImplementedError
        end

        private

          def html_of(message)
            message.html_part&.decoded || (message.decoded if message.mime_type == "text/html")
          end

          def text_of(message)
            message.text_part&.decoded || (message.decoded if message.mime_type.in?([ nil, "text/plain" ]))
          end

          def from_of(message)
            message[:from].to_s
          end

          def reply_to_of(message)
            message.reply_to&.first
          end
      end
    end
  end
end
