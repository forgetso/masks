module Masks
  module Server
    require "test_helper"
    require_relative "../../support/geoip"

    class LocationsTest < ActiveSupport::TestCase
      include Geoip

      test "an address the database knows is named by its city and country" do
        with_geoip do
          assert_equal "Berlin, Germany", Locations.describe("203.0.113.9")

          place = Locations.locate("203.0.113.9")

          assert_equal "Berlin", place.city
          assert_equal "Berlin", place.region
          assert_equal "DE", place.country_code
        end
      end

      test "the reader's language names the place when the database speaks it, and English fills the gaps" do
        with_geoip do
          assert_equal "Berlin, Deutschland", Locations.describe("203.0.113.9", locale: :de)
          assert_equal "Berlin, Alemania", Locations.describe("203.0.113.9", locale: :es)
          assert_equal "Berlin, Allemagne", Locations.describe("203.0.113.9", locale: :fr)
        end
      end

      test "a country database names the country alone" do
        with_geoip do
          assert_equal "Canada", Locations.describe("198.51.100.20")
          assert_nil Locations.locate("198.51.100.20").city
        end
      end

      test "an address the database does not know, a private address, junk, and IPv6 name nothing" do
        with_geoip do
          [ "192.0.2.1", "10.0.0.1", "127.0.0.1", "nonsense", "2001:db8::1", "", nil ].each do |address|
            assert_nil Locations.describe(address), "#{address.inspect} named a place"
          end
        end
      end

      test "without a database nothing is named and nothing is read" do
        refute Locations.enabled?
        assert_nil Locations.describe("203.0.113.9")
      end

      test "a path with no file behind it stops the boot and says what to do" do
        error = assert_raises(RuntimeError) { Locations.check!("/nowhere/GeoLite2-City.mmdb") }

        assert_includes error.message, "MASKS_GEOIP_PATH"
        assert_includes error.message, "leave it unset"
      end

      test "a file that is not a database stops the boot and names the file" do
        Tempfile.create([ "not-a-database", ".mmdb" ]) do |file|
          file.write("hello")
          file.flush

          error = assert_raises(RuntimeError) { Locations.check!(file.path) }

          assert_includes error.message, file.path
          assert_includes error.message, "not a MaxMind-format database"
        end
      end

      test "the fixture passes the boot check" do
        assert_nil Locations.check!(Geoip.database)
        assert_nil Locations.check!(nil)
      end

      test "a replaced database file is read within half a minute, with no restart" do
        Dir.mktmpdir do |dir|
          file = File.join(dir, "GeoLite2-City.mmdb")
          Mmdb.write(file, Geoip::NETWORKS)

          with_geoip(file) do
            assert_equal "Berlin, Germany", Locations.describe("203.0.113.9")

            Mmdb.write("#{file}.next", { "203.0.113.0/24" => Geoip::CANADA })
            File.rename("#{file}.next", file)

            assert_equal "Berlin, Germany", Locations.describe("203.0.113.9")

            travel(Locations::RECHECK + 1) do
              assert_equal "Canada", Locations.describe("203.0.113.9")
            end
          end
        end
      end
    end
  end
end
