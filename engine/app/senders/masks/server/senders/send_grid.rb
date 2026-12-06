module Masks
  module Server
    module Senders
      class SendGrid < Smtp
        preset label: "SendGrid", address: "smtp.sendgrid.net", username: "apikey"

        field :port, label: "Port", type: :integer, default: 587, hint: "Use 2525 if your host blocks 587."
        field :password, label: "API key", secret: true, hint: "Create one under Settings, then API Keys, in SendGrid."
      end
    end
  end
end
