module Masks
  module Server
    require "test_helper"
    require_relative "../support/geoip"

    class LocatedSignInsTest < ActionDispatch::IntegrationTest
      include Geoip

      BERLIN = { "REMOTE_ADDR" => "203.0.113.9" }.freeze

      setup do
        host! host_for(@tenant)
        @actor = create_actor(@tenant)
      end

      def sign_in_from(headers)
        post "/login", params: { event: "identify", identifier: @actor.nickname }, as: :json, headers: headers
        post "/login", params: { event: "password", password: "password" }, as: :json, headers: headers

        assert JSON.parse(response.body)["settled"], response.body
      end

      test "the account page says where a device was last used when the server has a location database" do
        with_geoip do
          sign_in_from(BERLIN)
          get "/", headers: BERLIN

          assert_response :success
          assert_includes response.body, "Last used from 203.0.113.9."
          assert_includes response.body, "Near Berlin, Germany."
        end
      end

      test "the account page shows the IP address alone without a database" do
        sign_in_from(BERLIN)
        get "/", headers: BERLIN

        assert_response :success
        assert_includes response.body, "Last used from 203.0.113.9."
        refute_includes response.body, "Near "
      end

      test "the account page names the place in the reader's language" do
        with_geoip do
          german = BERLIN.merge("HTTP_ACCEPT_LANGUAGE" => "de")

          sign_in_from(german)
          get "/", headers: german

          assert_response :success
          assert_includes response.body, "In der Nähe von Berlin, Deutschland."
        end
      end
    end
  end
end
