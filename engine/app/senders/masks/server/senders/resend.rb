module Masks
  module Server
    module Senders
      class Resend < MailApi
        ENDPOINT = "https://api.resend.com/emails".freeze

        field :password, label: "API key", secret: true, hint: "Create one under API Keys in Resend."

        def deliver_mail(message)
          post_json(
            ENDPOINT,
            {
              from: from_of(message),
              to: message.to,
              subject: message.subject,
              html: html_of(message),
              text: text_of(message),
              reply_to: reply_to_of(message)
            }.compact,
            "Authorization" => "Bearer #{self[:password]}"
          )
        end
      end
    end
  end
end
