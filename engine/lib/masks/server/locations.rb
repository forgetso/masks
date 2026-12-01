require "maxmind/db"

module Masks
  module Server
    module Locations
      FALLBACK = "en".freeze
      LOCK = Mutex.new

      Place = Struct.new(:city, :region, :country, :country_code, keyword_init: true) do
        def to_s
          [ city, country ].compact_blank.join(", ")
        end
      end

      class << self
        def path
          ::Rails.configuration.masks.geoip_path.presence
        end

        def enabled?
          path.present?
        end

        def describe(ip_address, locale: I18n.locale)
          locate(ip_address, locale: locale)&.to_s.presence
        end

        def locate(ip_address, locale: I18n.locale)
          return nil if ip_address.blank? || !enabled?

          record = reader.get(ip_address.to_s)
          return nil unless record.is_a?(Hash)

          place = Place.new(
            city: named(record["city"], locale),
            region: named(Array(record["subdivisions"]).first, locale),
            country: named(record["country"], locale),
            country_code: record.dig("country", "iso_code")
          )

          place.to_s.present? ? place : nil
        rescue IPAddr::InvalidAddressError, ArgumentError, MaxMind::DB::InvalidDatabaseError, SystemCallError
          nil
        end

        def check!(file)
          return if file.blank?

          unless File.file?(file) && File.readable?(file)
            raise "MASKS_GEOIP_PATH is #{file.inspect}, and there is no readable file there. Point it at a " \
                  "MaxMind-format database such as GeoLite2-City.mmdb, or leave it unset to show addresses " \
                  "without a place."
          end

          MaxMind::DB.new(file, mode: MaxMind::DB::MODE_FILE).close
        rescue MaxMind::DB::InvalidDatabaseError => e
          raise "MASKS_GEOIP_PATH is #{file.inspect}, which is not a MaxMind-format database. #{e.message}"
        end

        def reset!
          LOCK.synchronize do
            @reader&.close
            @reader = nil
            @opened = nil
          end
        end

        private

          def reader
            LOCK.synchronize do
              if @opened != path
                @reader&.close
                @reader = MaxMind::DB.new(path, mode: MaxMind::DB::MODE_FILE)
                @opened = path
              end

              @reader
            end
          end

          def named(entity, locale)
            names = entity.is_a?(Hash) ? entity["names"] : nil

            return nil unless names.is_a?(Hash)

            names[locale.to_s].presence || names[FALLBACK].presence
          end
      end
    end
  end
end
