module Masks
  module Server
    module Senders
      class Postmark < MailApi
        ENDPOINT = "https://api.postmarkapp.com/email".freeze

        field :password, label: "Server API token", secret: true,
                         hint: "Find it under API Tokens in your Postmark server."

        def deliver_mail(message)
          post_json(
            ENDPOINT,
            {
              From: from_of(message),
              To: message.to.join(", "),
              Subject: message.subject,
              HtmlBody: html_of(message),
              TextBody: text_of(message),
              ReplyTo: reply_to_of(message),
              MessageStream: "outbound"
            }.compact,
            "X-Postmark-Server-Token" => self[:password]
          )
        end
      end
    end
  end
end
