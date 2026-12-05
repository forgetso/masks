require "ipaddr"
require "tmpdir"

module Masks
  module Server
    module Mmdb
      MARKER = "\xAB\xCD\xEFMaxMind.com".b.freeze
      SEPARATOR = ("\0" * 16).b.freeze
      UINT16 = 5
      UINT32 = 6
      UINT64 = 9
      TYPED = {
        "record_size" => UINT16, "ip_version" => UINT16,
        "binary_format_major_version" => UINT16, "binary_format_minor_version" => UINT16,
        "build_epoch" => UINT64
      }.freeze

      module_function

      def write(path, networks, languages: %w[en de es fr])
        nodes = [ [ nil, nil ] ]
        records = []

        networks.each do |cidr, record|
          network = IPAddr.new(cidr)
          bits = network.hton.unpack1("B*")[0, network.prefix]
          node = 0

          bits.each_char.with_index do |bit, depth|
            side = bit.to_i

            raise ArgumentError, "#{cidr} overlaps another network" if nodes[node][side].is_a?(Array)

            if depth == bits.length - 1
              nodes[node][side] = [ :record, records.length ]
              records << record
            else
              child = nodes[node][side]

              unless child.is_a?(Integer)
                nodes << [ nil, nil ]
                child = nodes.length - 1
                nodes[node][side] = child
              end

              node = child
            end
          end
        end

        count = nodes.length
        data = +"".b
        offsets = records.map { |record| offset = data.bytesize; data << encode(record); offset }

        tree = nodes.map do |pair|
          pair.map do |entry|
            case entry
            when nil then count
            when Integer then entry
            else count + 16 + offsets[entry[1]]
            end
          end.pack("NN")
        end.join

        metadata = encode({
          "node_count" => count, "record_size" => 32, "ip_version" => 4,
          "database_type" => "Masks-Test-City", "languages" => languages,
          "binary_format_major_version" => 2, "binary_format_minor_version" => 0,
          "build_epoch" => Time.now.to_i, "description" => { "en" => "Fixture for masks tests" }
        })

        File.binwrite(path, tree + SEPARATOR + data + MARKER + metadata)
        path
      end

      def encode(value, as: nil)
        case value
        when Hash
          control(7, value.size) + value.map { |key, held| encode(key.to_s) + encode(held, as: TYPED[key.to_s]) }.join
        when Array
          control(11, value.size) + value.map { |held| encode(held) }.join
        when String
          control(2, value.bytesize) + value.b
        when Integer
          bytes = value.zero? ? "".b : [ value ].pack("Q>").sub(/\A\0+/n, "")
          control(as || UINT32, bytes.bytesize) + bytes
        else
          raise ArgumentError, "cannot encode #{value.inspect}"
        end
      end

      def control(type, size)
        size_bits, extra = size < 29 ? [ size, "".b ] : [ 29, [ size - 29 ].pack("C") ]
        first = ((type < 8 ? type : 0) << 5) | size_bits

        [ first ].pack("C") + (type < 8 ? "".b : [ type - 7 ].pack("C")) + extra
      end
    end

    module Geoip
      BERLIN = {
        "city" => { "names" => { "en" => "Berlin", "de" => "Berlin" } },
        "subdivisions" => [ { "names" => { "en" => "Berlin" } } ],
        "country" => {
          "iso_code" => "DE",
          "names" => { "en" => "Germany", "de" => "Deutschland", "es" => "Alemania", "fr" => "Allemagne" }
        }
      }.freeze

      CANADA = {
        "country" => { "iso_code" => "CA", "names" => { "en" => "Canada", "fr" => "Canada" } }
      }.freeze

      NETWORKS = { "203.0.113.0/24" => BERLIN, "198.51.100.0/24" => CANADA }.freeze

      def self.database
        @database ||= begin
          path = Mmdb.write(File.join(Dir.tmpdir, "masks-geoip-#{Process.pid}.mmdb"), NETWORKS)
          Minitest.after_run { File.delete(path) if File.exist?(path) }
          path
        end
      end

      def with_geoip(path = Geoip.database)
        config = ::Rails.configuration.masks
        held = config.geoip_path
        config.geoip_path = path
        Locations.reset!

        yield
      ensure
        config.geoip_path = held
        Locations.reset!
      end
    end
  end
end
