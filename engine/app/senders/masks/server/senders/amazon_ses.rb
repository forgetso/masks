module Masks
  module Server
    module Senders
      class AmazonSes < Smtp
        REGION = /\A[a-z]{2}(-[a-z]+)+-\d\z/

        preset label: "Amazon SES", address: -> { "email-smtp.#{self[:region]}.amazonaws.com" }

        field :region, label: "Region", default: "us-east-1"
        field :port, label: "Port", type: :integer, default: 587, hint: "Use 2587 if your host blocks 587."
        field :username, label: "SMTP username", hint: "Create SMTP credentials under SMTP settings in Amazon SES."
        field :password, label: "SMTP password", secret: true

        validate { errors.add(:base, "Region must be an AWS region such as us-east-1") unless self[:region].to_s.match?(REGION) }
      end
    end
  end
end
