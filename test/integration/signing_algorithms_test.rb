module Masks
  module Server
    require "test_helper"

    class SigningAlgorithmsTest < ActionDispatch::IntegrationTest
      setup do
        @actor = create_actor
        host! host_for(@tenant)
      end

      def header_of(jwt)
        JWT.decode(jwt, nil, false).last
      end

      def published
        get "/.well-known/jwks.json"
        JSON.parse(response.body)["keys"]
      end

      test "a client that asks for ES256 gets ID and logout tokens signed with the tenant's EC key, and the JWKS publishes it" do
        registration = register(id_token_signed_response_alg: "ES256")
        assert_equal "ES256", registration["id_token_signed_response_alg"]

        granted = access_token_for(actor: @actor, registration: registration)
        id_header = header_of(granted["id_token"])

        assert_equal "ES256", id_header["alg"]
        assert_equal "RS256", header_of(granted["access_token"])["alg"], "access tokens follow the tenant"
        assert_equal @actor.uuid, claims_in(granted["id_token"])["sub"]

        key = published.find { |held| held["kid"] == id_header["kid"] }
        assert_equal({ "kty" => "EC", "crv" => "P-256", "alg" => "ES256", "use" => "sig" }, key.slice("kty", "crv", "alg", "use"))

        client = within { Client.find_by!(client_id: registration["client_id"]) }
        logout = within { issuer_for(@tenant).logout_token(client: client, subject: @actor.uuid) }
        assert_equal "ES256", header_of(logout)["alg"]
      end

      test "a tenant signing with ES256 mints EC access tokens, keeps an RSA key for SAML, and says so in discovery" do
        within { @tenant.update!(signing_algorithm: "ES256") }
        registration = register

        granted = access_token_for(actor: @actor, registration: registration)

        assert_equal "ES256", header_of(granted["access_token"])["alg"]
        assert_equal "ES256", header_of(granted["id_token"])["alg"]
        assert_kind_of OpenSSL::PKey::RSA, within { issuer_for(@tenant).key(SigningKey::RSA).private_key }

        get "/saml/metadata"
        assert_response :success

        get "/.well-known/openid-configuration"
        assert_equal %w[RS256 ES256], JSON.parse(response.body)["id_token_signing_alg_values_supported"]
        assert_equal %w[ES256 RS256], published.map { |key| key["alg"] }.uniq.sort
      end

      test "an algorithm masks does not sign with is refused at registration and in the tenant settings" do
        refused = register(id_token_signed_response_alg: "HS256")

        assert_equal "invalid_client_metadata", refused["error"]
        assert_raises(ActiveRecord::RecordInvalid) { within { @tenant.update!(signing_algorithm: "EdDSA") } }
      end

      test "each algorithm rotates on its own" do
        within { @tenant.update!(signing_algorithm: "ES256") }
        rsa = within { @tenant.signing_key(SigningKey::RSA) }
        ec = within { @tenant.signing_key(SigningKey::EC) }

        rotated = within { SigningKey.rotate!(tenant: @tenant, algorithm: SigningKey::EC) }

        assert within { ec.reload.retired_at.present? }
        assert_nil within { rsa.reload.retired_at }
        assert_equal [ rotated.kid, rsa.kid ].sort, within { SigningKey.active.pluck(:kid) }.sort
      end
    end
  end
end
