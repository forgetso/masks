module Masks
  module Server
    module Senders
      class Mailgun < Smtp
        REGIONS = %w[us eu].freeze

        preset label: "Mailgun", address: -> { self[:region] == "eu" ? "smtp.eu.mailgun.org" : "smtp.mailgun.org" }

        field :region, label: "Region", options: REGIONS, default: "us"
        field :port, label: "Port", type: :integer, default: 587, hint: "Use 2525 if your host blocks 587."
        field :username, label: "SMTP login", hint: "postmaster@mg.example.com"
        field :password, label: "SMTP password", secret: true, hint: "Find both under Sending, then Domain settings, then SMTP credentials."
      end
    end
  end
end
