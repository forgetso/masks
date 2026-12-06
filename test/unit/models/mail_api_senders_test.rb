module Masks
  module Server
    require "test_helper"

    class MailApiSendersTest < ActiveSupport::TestCase
      def sender!(klass, password:)
        within do
          klass.new(key: klass.service, name: klass.label, primary: true)
               .configure(from: "masks@example.invalid", password: password)
               .tap(&:save!)
        end
      end

      def invite!
        actor = create_actor(@tenant, nickname: "ada", email: "ada@example.invalid")

        within { ActorMailer.invitation(actor, "https://masks.example.invalid/a", journey: Journey.system).deliver_now }
      end

      test "the API services ask for an API key and nothing else" do
        assert_equal %w[from password], Senders::Resend.fields.map(&:key)
        assert_equal %w[from password], Senders::Postmark.fields.map(&:key)
      end

      test "resend posts the message as JSON with the API key as a bearer token" do
        sender!(Senders::Resend, password: "re_key")

        stub = stub_request(:post, "https://api.resend.com/emails")
               .with(headers: { "Authorization" => "Bearer re_key", "Content-Type" => "application/json" }) do |request|
                 body = JSON.parse(request.body)

                 body["from"].include?("masks@example.invalid") && body["to"] == [ "ada@example.invalid" ] &&
                   body["subject"].present? && body["html"].include?("https://masks.example.invalid/a") &&
                   body["text"].include?("https://masks.example.invalid/a")
               end
               .to_return(status: 200, body: %({"id":"49a3999c"}))

        invite!

        assert_requested stub
      end

      test "postmark posts the message with the server token in its own header" do
        sender!(Senders::Postmark, password: "pm-token")

        stub = stub_request(:post, "https://api.postmarkapp.com/email")
               .with(headers: { "X-Postmark-Server-Token" => "pm-token" }) do |request|
                 body = JSON.parse(request.body)

                 body["To"] == "ada@example.invalid" && body["MessageStream"] == "outbound" &&
                   body["HtmlBody"].include?("https://masks.example.invalid/a") && body["TextBody"].present?
               end
               .to_return(status: 200, body: %({"ErrorCode":0}))

        invite!

        assert_requested stub
      end

      test "a refused test names the service and what it said" do
        held = sender!(Senders::Postmark, password: "wrong")
        stub_request(:post, "https://api.postmarkapp.com/email")
          .to_return(status: 422, body: %({"ErrorCode":10,"Message":"Bad or missing Server API token."}))

        failure = assert_raises(Sender::Failed) do
          within { held.deliver_test("ada@example.invalid", journey: Journey.system) }
        end

        assert_match "Postmark refused the message (422)", failure.message
        assert_match "Bad or missing Server API token", failure.message
      end

      test "the health check says mail goes through the API" do
        sender!(Senders::Resend, password: "re_key")

        result = within { Health.mail_result }

        assert_equal HealthCheck::OK, result.status
        assert_equal "api", result.summary
      end
    end
  end
end
