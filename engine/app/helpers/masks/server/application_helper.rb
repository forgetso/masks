module Masks
  module Server
    module ApplicationHelper
      def tenant_mark(tenant, size: 64)
        return tag.span(tenant&.name.to_s.first&.upcase, class: "auth-mark", "aria-hidden": true) unless tenant&.logo_url

        tag.img(src: tenant.logo_url(size: size), alt: "", class: "auth-mark auth-mark-logo")
      end

      def tenant_accent(tenant)
        return if tenant&.accent.nil?

        accent = Accent.new(tenant.accent)

        tag.style(<<~CSS.html_safe)
          @media not all and (prefers-color-scheme: dark) {
            .auth-page {
              --field: #{accent.color};
              --field-ink: #{accent.ink};
              --signal: #{accent.light};
              --signal-ink: #{Accent.ink(accent.light)};
              --brass: #{accent.light};
              --brass-lit: #{accent.light};
            }
          }

          @media (prefers-color-scheme: dark) {
            .auth-page {
              --signal: #{accent.dark};
              --signal-ink: #{Accent.ink(accent.dark)};
              --brass: #{accent.dark};
              --brass-lit: #{accent.dark};
            }
          }
        CSS
      end

      def vite_manifest
        Server.engine? ? Server.vite_ruby.manifest : super
      end

      def flashed?(organization = nil)
        flash[:organization] == organization&.key && (flash[:alert].present? || flash[:notice].present?)
      end

      private

        def scope_key_by_partial(key)
          super.sub(/\A(layouts\.)?masks\.server\./, '\1')
        end
    end
  end
end
