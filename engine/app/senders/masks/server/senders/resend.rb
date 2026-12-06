module Masks
  module Server
    module Senders
      class Resend < Smtp
        preset label: "Resend", address: "smtp.resend.com", username: "resend"

        field :port, label: "Port", type: :integer, default: 587, hint: "Use 2587 if your host blocks 587."
        field :password, label: "API key", secret: true, hint: "Create one under API Keys in Resend."
      end
    end
  end
end
