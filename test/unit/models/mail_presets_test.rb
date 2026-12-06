module Masks
  module Server
    require "test_helper"

    class MailPresetsTest < ActiveSupport::TestCase
      def preset!(klass, **config)
        within do
          klass.new(key: klass.service.dasherize, name: klass.label)
               .configure({ from: "masks@example.invalid" }.merge(config))
               .tap(&:save!)
        end
      end

      def settings_of(sender)
        within { sender.delivery_method.last }
      end

      test "a preset asks only for what its provider does not fix" do
        assert_equal %w[from port password], Senders::Resend.fields.map(&:key)
        assert_equal %w[from username password], Senders::Gmail.fields.map(&:key)
        assert_includes Senders::Smtp.fields.map(&:key), "address"
      end

      test "resend sends as resend with the API key over STARTTLS" do
        settings = settings_of(preset!(Senders::Resend, password: "re_key"))

        assert_equal "smtp.resend.com", settings[:tls_hostname]
        assert_equal 587, settings[:port]
        assert_equal "resend", settings[:user_name]
        assert_equal "re_key", settings[:password]
        assert_equal :plain, settings[:authentication]
        assert settings[:enable_starttls]
        refute settings[:tls]
      end

      test "postmark sends its server token as both the username and the password" do
        settings = settings_of(preset!(Senders::Postmark, password: "pm-token", port: 2525))

        assert_equal "smtp.postmarkapp.com", settings[:tls_hostname]
        assert_equal 2525, settings[:port]
        assert_equal "pm-token", settings[:user_name]
        assert_equal "pm-token", settings[:password]
      end

      test "mailgun picks its server by region" do
        us = preset!(Senders::Mailgun, username: "postmaster@mg.example.invalid", password: "secret")

        assert_equal "smtp.mailgun.org", within { us[:address] }

        within { us.configure(region: "eu").save! }

        assert_equal "smtp.eu.mailgun.org", within { us[:address] }
      end

      test "amazon ses refuses a region that is not one" do
        sender = within do
          Senders::AmazonSes.new(key: "ses", name: "SES")
                            .configure(from: "masks@example.invalid", region: "evil.example.invalid#",
                                       username: "AKIA", password: "secret")
        end

        refute within { sender.valid? }
        assert_includes sender.errors[:base], "Region must be an AWS region such as us-east-1"
      end

      test "port 465 on a preset connects over TLS from the start" do
        sender = preset!(Senders::SendGrid, password: "SG.key", port: 465)

        assert within { sender[:tls] }
        refute settings_of(sender)[:enable_starttls]
      end

      test "a preset sender loads back as its own service" do
        preset!(Senders::Brevo, username: "login@smtp-brevo.invalid", password: "key")

        held = within { Sender.find_by(key: "brevo") }

        assert_instance_of Senders::Brevo, held
        assert_equal "smtp-relay.brevo.com", within { held[:address] }
      end
    end
  end
end
