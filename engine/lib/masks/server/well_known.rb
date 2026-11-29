module Masks
  module Server
    module WellKnown
      PATHS = %w[/.well-known/openid-configuration /.well-known/oauth-authorization-server].freeze

      module_function

      def mount_paths(routes)
        routes.routes.filter_map do |route|
          app = route.app
          app = app.app if app.is_a?(ActionDispatch::Routing::Mapper::Constraints)

          path = route.path.spec.to_s.delete_suffix("(.:format)") if app == Engine

          path unless path.nil? || path == "/"
        end.uniq
      end

      def mounted?(routes)
        ->(request) { mount_paths(routes).include?("/#{request.path_parameters[:mount]}") }
      end

      def under_mount
        lambda do |env|
          path = "/#{env.fetch('action_dispatch.request.path_parameters').fetch(:mount)}"

          Engine.call(
            env.merge(
              "SCRIPT_NAME" => "#{env['SCRIPT_NAME']}#{path}",
              "PATH_INFO" => env["PATH_INFO"].delete_suffix(path)
            )
          )
        end
      end

      def draw(mapper, routes)
        PATHS.each do |known|
          mapper.get("#{known}/*mount", to: under_mount, constraints: mounted?(routes), as: nil, format: false)
        end
      end
    end
  end
end
