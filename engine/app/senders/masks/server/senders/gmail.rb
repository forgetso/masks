module Masks
  module Server
    module Senders
      class Gmail < Smtp
        preset label: "Gmail", address: "smtp.gmail.com", port: 587

        field :username, label: "Gmail address"
        field :password, label: "App password", secret: true,
                         hint: "Create one under Security, then App passwords, in your Google account. Gmail sends about 500 emails a day."
      end
    end
  end
end
