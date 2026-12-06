module Masks
  module Server
    require "test_helper"

    class AccentTest < ActiveSupport::TestCase
      COLORS = %w[#000000 #ffffff #808080 #ffdd00 #112244 #5a1a10 #00ff00 #0000ff #ff4fa3 #0e7074].freeze

      test "every color gets a shade that reads on each scheme's page" do
        COLORS.each do |color|
          accent = Accent.new(color)

          assert_operator Accent.contrast(accent.light, Accent::LIGHT_PANEL), :>=, 4.5, color
          assert_operator Accent.contrast(accent.dark, Accent::DARK_SHEET), :>=, 6, color
        end
      end

      test "a color that already reads keeps its value" do
        assert_equal "#112244", Accent.new("#112244").light
        assert_equal "#ffdd00", Accent.new("#ffdd00").dark
      end

      test "a shade keeps the color's hue" do
        lightness, green_red, blue_yellow = Accent.oklab(Accent.new("#112244").dark)
        _, original_green_red, original_blue_yellow = Accent.oklab("#112244")

        assert_operator lightness, :>, 0.6
        assert_in_delta Math.atan2(original_blue_yellow, original_green_red), Math.atan2(blue_yellow, green_red), 0.05
      end

      test "text on a filled button is black or white, whichever reads better" do
        assert_equal "#000000", Accent.ink("#ffdd00")
        assert_equal "#ffffff", Accent.ink("#112244")
      end
    end
  end
end
