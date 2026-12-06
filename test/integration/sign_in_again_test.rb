module Masks
  module Server
    require "test_helper"

    class SignInAgainTest < ActionDispatch::IntegrationTest
      setup do
        host! host_for(@tenant)
        @actor = create_actor(@tenant, nickname: "ada")
      end

      test "a guard that runs before the action still asks for the password instead of signing out" do
        sign_in_as(@actor)
        held = within { Session.live.where(actor_id: @actor.id).sole }

        travel 16.minutes do
          post "/account/authenticator", params: { code: "000000" }
          assert_redirected_to login_path(return_to: "#{root_path}#authenticator")

          get login_path(return_to: "#{root_path}#authenticator")
          assert_response :success

          post "/login", params: { event: "password", password: "password" }, as: :json
          assert_equal "#{root_path}#authenticator", JSON.parse(response.body)["redirectTo"]

          within do
            assert_equal [ held.id ], Session.live.where(actor_id: @actor.id).ids
            assert Session.find(held.id).fresh?
          end
        end
      end

      test "a fresh sign-in is not asked again" do
        sign_in_as(@actor)

        post "/account/authenticator", params: { code: "000000" }

        assert_redirected_to "#{root_path}#authenticator"
        assert_match "code", flash[:alert].to_s
      end
    end
  end
end
