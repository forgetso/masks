module Masks
  module Server
    require "test_helper"

    class ForwardAuthTest < ActionDispatch::IntegrationTest
      APP = "https://dash.example.com".freeze

      setup do
        host! host_for(@tenant)
        @actor = create_actor(nickname: "ada", email: "ada@example.com", name: "Ada")
        within { @actor.update!(email_verified_at: Time.current) }
        @client = proxied(APP)
      end

      def proxied(origin, **attributes)
        within do
          Client.create!(client_id: SecureRandom.uuid, name: "Dash", protocol: Client::FORWARD,
                         redirect_uris: [ "#{origin}#{Client::FORWARD_CALLBACK}" ], grant_types: [], response_types: [],
                         token_endpoint_auth_method: "none", approved_at: Time.current, **attributes)
        end
      end

      def forwarded(uri, cookie: nil, start: nil, **params)
        target = URI.parse(uri)
        headers = { "X-Forwarded-Proto" => target.scheme, "X-Forwarded-Host" => target.host,
                    "X-Forwarded-Uri" => target.request_uri }
        jar = []
        jar << "#{ForwardSession::COOKIE}=#{cookie}" if cookie
        jar << "#{ForwardCode::COOKIE}=#{start}" if start
        headers["Cookie"] = jar.join("; ") if jar.any?

        get "/forward-auth", params: params, headers: headers
      end

      def set_cookie
        Array(response.headers["Set-Cookie"]).flat_map { |line| line.split("\n") }
      end

      def handed(name)
        set_cookie.find { |line| line.start_with?("#{name}=") }&.then { |line| line[/=([^;]+)/, 1] }
      end

      def handed_cookie
        handed(ForwardSession::COOKIE)
      end

      def start_cookie
        handed(ForwardCode::COOKIE)
      end

      def bound(rd, start: ForwardCode.start)
        { bind: ForwardCode.bind(start), rd: rd }
      end

      def round_trip(path = "/reports")
        forwarded("#{APP}#{path}")
        start = start_cookie
        get response.location

        callback = response.location
        forwarded(callback, start: start)

        handed_cookie
      end

      test "a visitor without the app's cookie is sent to sign in through masks, with a cookie that names this browser" do
        forwarded("#{APP}/reports?week=2")

        assert_response :redirect
        assert_equal "/forward-auth/start", URI.parse(response.location).path
        query = Rack::Utils.parse_query(URI.parse(response.location).query)
        assert_equal "#{APP}/reports?week=2", query["rd"]
        assert_equal ForwardCode.bind(start_cookie), query["bind"]
        assert_match(/httponly/i, set_cookie.find { |line| line.start_with?(ForwardCode::COOKIE) })
      end

      test "nginx asks for a 401 instead of a redirect, and gets the sign-in address and the cookie to pass on" do
        forwarded("#{APP}/", status: "401")

        assert_response :unauthorized
        assert_equal "/forward-auth/start", URI.parse(response.headers["Location"]).path
        assert start_cookie.present?
      end

      test "someone not signed in to masks signs in first" do
        get "/forward-auth/start", params: bound("#{APP}/reports")

        assert_redirected_to %r{/login\?return_to=}
      end

      test "a sign-in that does not start at the app is refused" do
        sign_in_as(@actor)

        get "/forward-auth/start", params: { rd: "#{APP}/reports" }
        assert_response :bad_request

        get "/forward-auth/start", params: { bind: "nope", rd: "#{APP}/reports" }
        assert_response :bad_request
      end

      test "a callback code is refused in a browser other than the one that started the sign-in" do
        sign_in_as(@actor)
        forwarded("#{APP}/reports")
        start = start_cookie
        get response.location
        callback = response.location

        forwarded(callback)
        assert_response :forbidden
        assert_nil handed_cookie

        forwarded(callback, start: ForwardCode.start)
        assert_response :forbidden

        forwarded(callback, start: start)
        assert_response :forbidden, "a refused code is spent"
      end

      test "a signed-in person reaches the app, which learns who they are" do
        sign_in_as(@actor)
        secret = round_trip

        assert_equal "#{APP}/reports", response.location
        assert secret.present?
        assert set_cookie.none? { |line| line.start_with?("masks_session") }, "the app's host never gets masks' own cookie"

        forwarded("#{APP}/reports", cookie: secret)

        assert_response :ok
        assert_equal "ada", response.headers["Remote-User"]
        assert_equal "ada@example.com", response.headers["Remote-Email"]
        assert_equal "Ada", response.headers["Remote-Name"]
      end

      test "signing out of masks ends the app's cookie too" do
        sign_in_as(@actor)
        secret = round_trip

        delete "/login"
        within { Session.where(actor: @actor).find_each(&:revoke!) }

        forwarded("#{APP}/reports", cookie: secret)

        assert_response :redirect
      end

      test "an app's cookie does not open another app" do
        other = "https://other.example.com"
        proxied(other)
        sign_in_as(@actor)
        secret = round_trip

        forwarded("#{other}/", cookie: secret)

        assert_response :redirect
      end

      test "a code is good once, and only at the app it was made for" do
        proxied("https://other.example.com")
        sign_in_as(@actor)
        forwarded("#{APP}/")
        start = start_cookie
        get response.location
        code = Rack::Utils.parse_query(URI.parse(response.location).query)["code"]

        forwarded("https://other.example.com#{Client::FORWARD_CALLBACK}?code=#{code}", start: start)
        assert_response :forbidden

        forwarded("#{APP}#{Client::FORWARD_CALLBACK}?code=#{code}", start: start)
        assert_response :forbidden
      end

      test "an app limited to a group turns away someone outside it" do
        within { @client.update!(allowed_groups: %w[admins]) }
        sign_in_as(@actor)

        get "/forward-auth/start", params: bound("#{APP}/")

        assert_response :forbidden
      end

      test "an address no app is registered at is refused" do
        forwarded("https://unknown.example.com/")

        assert_response :forbidden
      end

      test "nginx hands the callback to its own endpoint" do
        sign_in_as(@actor)
        forwarded("#{APP}/reports")
        start = start_cookie
        get response.location
        code = Rack::Utils.parse_query(URI.parse(response.location).query)["code"]

        get "/forward-auth/callback", params: { code: code },
                                      headers: { "X-Forwarded-Proto" => "https", "X-Forwarded-Host" => "dash.example.com",
                                                 "Cookie" => "#{ForwardCode::COOKIE}=#{start}" }

        assert_redirected_to "#{APP}/reports"
        assert handed_cookie.present?
      end

      test "a return address nginx could not encode comes back whole" do
        sign_in_as(@actor)
        start = ForwardCode.start

        get "/forward-auth/start?bind=#{ForwardCode.bind(start)}&rd=#{APP}/r?a=1&b=2"
        forwarded(response.location, start: start)

        assert_equal "#{APP}/r?a=1&b=2", response.location
      end

      test "a proxy nobody trusts cannot name the app it stands for" do
        sign_in_as(@actor)

        get "/forward-auth", headers: { "REMOTE_ADDR" => "203.0.113.5", "X-Forwarded-Proto" => "https",
                                        "X-Forwarded-Host" => "dash.example.com", "X-Forwarded-Uri" => "/reports" }

        assert_response :bad_request
      end
    end
  end
end
