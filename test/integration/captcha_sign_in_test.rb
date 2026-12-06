module Masks
  module Server
    require "test_helper"

    class CaptchaSignInTest < ActionDispatch::IntegrationTest
      VERIFY = "https://challenges.cloudflare.com/turnstile/v0/siteverify".freeze
      PASSWORD = "a-long-enough-password".freeze
      DETAILS = { nickname: "ada", email: "ada@example.com" }.freeze

      setup do
        host! host_for(@tenant)

        create_actor(@tenant, nickname: "owner", password: PASSWORD, scopes: "openid masks:manage")
        captcha!(captcha_service: "turnstile", captcha_site_key: "1x00000000000000000000AA", captcha_secret: "turnstile-secret")
      end

      def captcha!(**settings)
        within(@tenant) { @tenant.update!(settings) }
      end

      def policy!(captcha:)
        within(@tenant) do
          SignInPolicy.create!(key: "guarded", name: "Guarded", signup: true, second_factors: [ "backup_codes" ], captcha: captcha)
        end.tap { |held| @tenant.update!(sign_in_policy: held) }
      end

      def event(name, **params)
        post "/login", params: { event: name, **params }, as: :json

        JSON.parse(response.body)
      end

      def answers(success, hostname: URI("http://#{host}").host)
        stub_request(:post, VERIFY).to_return(status: 200, headers: { "Content-Type" => "application/json" },
                                              body: { success: success, hostname: hostname }.to_json)
      end

      test "every sign-in shows the captcha before the account name, and a passed one lets the sign-in go on" do
        policy!(captcha: "always")
        stub = answers(true)

        body = event("identify", identifier: "owner")

        assert_equal "identify", body["prompt"]
        assert_includes body["warnings"], "captcha-missing"
        assert_equal({ "service" => "turnstile", "siteKey" => "1x00000000000000000000AA", "everyone" => true }, body["captcha"])

        body = event("identify", identifier: "owner", captcha: "a-token")

        assert_equal "first-factor", body["prompt"]
        assert_nil body["captcha"]
        assert_requested stub.with(body: hash_including("secret" => "turnstile-secret", "response" => "a-token"))

        body = event("password", password: PASSWORD)

        assert_not_includes %w[identify first-factor], body["prompt"]
        assert_empty body["warnings"]
      end

      test "a refused answer keeps the sign-in on the first screen" do
        policy!(captcha: "always")
        answers(false)

        body = event("identify", identifier: "owner", captcha: "a-token")

        assert_equal "identify", body["prompt"]
        assert_includes body["warnings"], "captcha-failed"
        assert_nil body["identifier"]
      end

      test "an answer made for another site is refused" do
        policy!(captcha: "always")
        answers(true, hostname: "elsewhere.example")

        assert_includes event("identify", identifier: "owner", captcha: "a-token")["warnings"], "captcha-failed"
      end

      test "a service that cannot be reached holds the sign-in back" do
        policy!(captcha: "always")
        stub_request(:post, VERIFY).to_return(status: 503)

        body = event("identify", identifier: "owner", captcha: "a-token")

        assert_equal "identify", body["prompt"]
        assert_includes body["warnings"], "captcha-unreachable"
      end

      test "a policy that asks at signup lets sign-in through and asks before an account is made" do
        policy!(captcha: "signup")
        stub = answers(true)

        body = event("identify", identifier: "ada@example.com")

        assert_equal "signup", body["prompt"]
        assert_equal false, body.dig("captcha", "everyone")

        body = event("signup", **DETAILS)

        assert_equal "signup", body["prompt"]
        assert_includes body["warnings"], "captcha-missing"

        body = event("signup", **DETAILS, captcha: "a-token")

        assert_equal "signup-credentials", body["prompt"]
        assert_requested stub, times: 1
      end

      test "a policy that asks at signup does not ask a returning sign-in" do
        policy!(captcha: "signup")

        assert_equal "first-factor", event("identify", identifier: "owner")["prompt"]
      end

      test "no captcha is asked without a service, even when a policy wants one" do
        policy!(captcha: "always")
        captcha!(captcha_service: nil, captcha_site_key: nil, captcha_secret: nil)

        body = event("identify", identifier: "owner")

        assert_equal "first-factor", body["prompt"]
        assert_nil body["captcha"]
      end

      test "the sign-in page lets only the chosen service's widget load" do
        policy!(captcha: "always")

        get "/login"

        policy = response.headers["Content-Security-Policy"]

        assert_match %r{script-src 'self' https://challenges\.cloudflare\.com}, policy
        assert_match %r{frame-src 'self' https://challenges\.cloudflare\.com}, policy

        captcha!(captcha_service: nil, captcha_site_key: nil, captcha_secret: nil)
        get "/login"

        assert_no_match(/cloudflare/, response.headers["Content-Security-Policy"])
      end
    end
  end
end
