module Masks
  module Server
    module WellKnown
      PATHS = %w[/.well-known/openid-configuration /.well-known/oauth-authorization-server].freeze

      module_function

      def mounts(routes)
        routes.routes.filter_map do |route|
          app = route.app
          app = app.app if app.is_a?(ActionDispatch::Routing::Mapper::Constraints)

          next unless app == Engine

          path = route.path.spec.to_s.delete_suffix("(.:format)")

          [ path, route ] unless path == "/"
        end
      end

      def mount_paths(routes)
        mounts(routes).map(&:first).uniq
      end

      def mounted?(routes)
        lambda do |request|
          wanted = "/#{request.path_parameters[:mount]}"

          remembered(routes).any? do |path, route|
            path == wanted && route.matches?(request) &&
              (!route.app.respond_to?(:matches?) || route.app.matches?(request))
          end
        end
      end

      def under_mount(known)
        lambda do |env|
          path = "/#{env.fetch('action_dispatch.request.path_parameters').fetch(:mount)}"

          Engine.call(env.merge("SCRIPT_NAME" => "#{env['SCRIPT_NAME']}#{path}", "PATH_INFO" => known))
        end
      end

      def draw(mapper, routes)
        forget(routes)

        PATHS.each do |known|
          mapper.get("#{known}/*mount", to: under_mount(known), constraints: mounted?(routes), as: nil, format: false)
        end
      end

      def remembered(routes)
        @remembered ||= {}.compare_by_identity
        @remembered[routes] ||= mounts(routes)
      end

      def forget(routes)
        @remembered&.delete(routes)
      end
    end
  end
end
