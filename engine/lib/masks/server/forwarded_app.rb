module Masks
  module Server
    class ForwardedApp
      PATH = %r{/forward-auth(?:/callback)?\z}
      MOVED = %w[HTTP_X_FORWARDED_HOST HTTP_X_FORWARDED_URI HTTP_X_ORIGINAL_URL].freeze
      KEY = "masks.forwarded_app".freeze

      def initialize(app, proxies = nil)
        @app = app
        @proxies = proxies
      end

      def call(env)
        if env["PATH_INFO"].to_s.match?(PATH)
          moved = MOVED.to_h { |header| [ header, env.delete(header) ] }.compact
          env[KEY] = moved if Forwarding.trusted?(proxies, env["REMOTE_ADDR"])
        end

        @app.call(env)
      end

      private

        def proxies
          @proxies || ::Rails.application.config.action_dispatch.trusted_proxies || ActionDispatch::RemoteIp::TRUSTED_PROXIES
        end
    end
  end
end
