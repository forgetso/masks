module Masks
  module Server
    class Accent
      LIGHT_PANEL = "#f3f2ee"
      DARK_SHEET = "#1f1e1b"

      attr_reader :color

      def initialize(color)
        @color = color
      end

      def ink = self.class.ink(color)

      def light = readable(against: LIGHT_PANEL, ratio: 4.5, step: -0.01)

      def dark = readable(against: DARK_SHEET, ratio: 6, step: 0.01)

      def self.ink(color)
        luminance(color) > 0.179 ? "#000000" : "#ffffff"
      end

      def self.contrast(one, other)
        bright, dim = [ luminance(one), luminance(other) ].sort.reverse
        (bright + 0.05) / (dim + 0.05)
      end

      def self.luminance(color)
        red, green, blue = linear(color)
        (0.2126 * red) + (0.7152 * green) + (0.0722 * blue)
      end

      def self.linear(color)
        color.delete("#").scan(/../).map do |pair|
          part = pair.to_i(16) / 255.0
          part <= 0.04045 ? part / 12.92 : ((part + 0.055) / 1.055)**2.4
        end
      end

      def self.oklab(color)
        red, green, blue = linear(color)
        long = Math.cbrt((0.4122214708 * red) + (0.5363325363 * green) + (0.0514459929 * blue))
        middle = Math.cbrt((0.2119034982 * red) + (0.6806995451 * green) + (0.1073969566 * blue))
        short = Math.cbrt((0.0883024619 * red) + (0.2817188376 * green) + (0.6299787005 * blue))

        [
          (0.2104542553 * long) + (0.7936177850 * middle) - (0.0040720468 * short),
          (1.9779984951 * long) - (2.4285922050 * middle) + (0.4505937099 * short),
          (0.0259040371 * long) + (0.7827717662 * middle) - (0.8086757660 * short)
        ]
      end

      def self.from_oklab(lightness, green_red, blue_yellow)
        long = (lightness + (0.3963377774 * green_red) + (0.2158037573 * blue_yellow))**3
        middle = (lightness - (0.1055613458 * green_red) - (0.0638541728 * blue_yellow))**3
        short = (lightness - (0.0894841775 * green_red) - (1.2914855480 * blue_yellow))**3

        [
          (4.0767416621 * long) - (3.3077115913 * middle) + (0.2309699292 * short),
          (-1.2684380046 * long) + (2.6097574011 * middle) - (0.3413193965 * short),
          (-0.0041960863 * long) - (0.7034186147 * middle) + (1.7076147010 * short)
        ]
      end

      def self.hex(linear)
        channels = linear.map do |part|
          part = part.clamp(0.0, 1.0)
          encoded = part <= 0.0031308 ? part * 12.92 : (1.055 * (part**(1 / 2.4))) - 0.055
          (encoded * 255).round.clamp(0, 255)
        end

        format("#%02x%02x%02x", *channels)
      end

      def self.in_gamut(lightness, green_red, blue_yellow)
        loop do
          linear = from_oklab(lightness, green_red, blue_yellow)
          return linear if linear.all? { |part| part.between?(-0.0001, 1.0001) }

          green_red *= 0.95
          blue_yellow *= 0.95
        end
      end

      private

        def readable(against:, ratio:, step:)
          lightness, green_red, blue_yellow = self.class.oklab(color)

          101.times do
            shade = self.class.hex(self.class.in_gamut(lightness.clamp(0.0, 1.0), green_red, blue_yellow))
            return shade if self.class.contrast(shade, against) >= ratio

            lightness += step
          end

          step.negative? ? "#000000" : "#ffffff"
        end
    end
  end
end
