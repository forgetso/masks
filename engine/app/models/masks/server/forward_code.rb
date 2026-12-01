module Masks
  module Server
    class ForwardCode < Token
      COOKIE = "masks_forward_start".freeze
      START_LIFETIME = 1.hour
      BIND = /\A\h{64}\z/

      def self.lifetime
        2.minutes
      end

      def self.start
        SecureRandom.base58(32)
      end

      def self.bind(start)
        Digest::SHA256.hexdigest(start.to_s)
      end

      def self.bind?(value)
        value.to_s.match?(BIND)
      end

      def return_to
        held("return_to")
      end

      def bound_to?(start)
        bound = held("bind").to_s

        start.present? && bound.present? && ActiveSupport::SecurityUtils.secure_compare(self.class.bind(start), bound)
      end
    end
  end
end
