module Masks
  module Server
    module Senders
      class Postmark < Smtp
        preset label: "Postmark", address: "smtp.postmarkapp.com", username: -> { self[:password] }

        field :port, label: "Port", type: :integer, default: 587, hint: "Use 2525 if your host blocks 587."
        field :password, label: "Server API token", secret: true, hint: "Find it under API Tokens in your Postmark server."
      end
    end
  end
end
