module Masks
  module Server
    class RotateSigningKeysJob < ApplicationJob
      queue_as :maintenance
      across_tenants!

      PUBLISHED_FOR = 1.day

      def perform
        each_tenant(Tenant.active.where.not(key_rotation_days: nil)) do |tenant|
          algorithms = SigningKey.active.unscope(:order).distinct.pluck(:algorithm) | [ tenant.signing_algorithm ]

          algorithms.each { |algorithm| advance(tenant, algorithm) }
        end
      end

      private

        def advance(tenant, algorithm)
          staged = SigningKey.staged.signing(algorithm).first

          if staged
            return unless staged.created_at <= PUBLISHED_FOR.ago

            staged.activate!
            Event.record!(Event::SIGNING_KEY_ACTIVATED, by: nil, kid: staged.kid, algorithm: algorithm, scheduled: true)
          elsif due?(tenant, algorithm)
            staged = SigningKey.stage!(tenant: tenant, algorithm: algorithm)
            Event.record!(Event::SIGNING_KEY_STAGED, by: nil, kid: staged.kid, algorithm: algorithm, scheduled: true)
          end
        end

        def due?(tenant, algorithm)
          active = SigningKey.active.signing(algorithm).first
          active.nil? || active.activated_at <= (tenant.key_rotation_days.days - PUBLISHED_FOR).ago
        end
    end
  end
end
