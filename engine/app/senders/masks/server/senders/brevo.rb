module Masks
  module Server
    module Senders
      class Brevo < Smtp
        preset label: "Brevo", address: "smtp-relay.brevo.com"

        field :port, label: "Port", type: :integer, default: 587, hint: "Use 2525 if your host blocks 587."
        field :username, label: "SMTP login", hint: "Find it under SMTP & API in Brevo."
        field :password, label: "SMTP key", secret: true
      end
    end
  end
end
