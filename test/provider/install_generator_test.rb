require_relative "test_helper"
require "rails/generators/test_case"
require "generators/masks/server/install/install_generator"

class InstallGeneratorTest < Rails::Generators::TestCase
  tests Masks::Server::Generators::InstallGenerator
  destination File.join(Dir.tmpdir, "masks-server-install")

  setup do
    prepare_destination
    FileUtils.mkdir_p(File.join(destination_root, "config"))
    File.write(File.join(destination_root, "config/routes.rb"), "Rails.application.routes.draw do\nend\n")
  end

  test "engine mode mounts masks at a path, with a database and a tenant of its own" do
    run_generator %w[--at /auth]

    assert_file "config/initializers/masks_server.rb" do |initializer|
      assert_match "config.masks.mode = :engine", initializer
      assert_match "config.masks.database = :masks", initializer
      assert_match 'config.masks.tenant = "app"', initializer
    end
    assert_file "config/routes.rb", %r{mount Masks::Server::Engine, at: "/auth"}
  end

  test "engine mode says every process must share one cache store" do
    output = run_generator %w[--at /auth]

    assert_match "share one cache store", output
    assert_match "refuses to boot on", output
  end

  test "server mode leaves the cache store to the image" do
    output = run_generator %w[--mode server]

    assert_no_match "share one cache store", output
  end

  test "engine mode on a subdomain mounts masks at the root of that host" do
    run_generator %w[--host auth.example.com]

    assert_file "config/routes.rb",
                %r{constraints\(host: "auth.example.com"\) \{ mount Masks::Server::Engine, at: "/" \}}
  end

  test "server mode mounts masks at the root and keeps it in the primary database" do
    run_generator %w[--mode server]

    assert_file "config/initializers/masks_server.rb" do |initializer|
      assert_match "config.masks.mode = :server", initializer
      assert_no_match "config.masks.database", initializer
    end
    assert_file "config/routes.rb", %r{mount Masks::Server::Engine, at: "/"}
  end

  test "a host with no schedule gets one that includes the engine's jobs, once" do
    run_generator %w[--at /auth]
    run_generator %w[--at /auth]

    assert_file "config/recurring.yml" do |schedule|
      assert_equal 1, schedule.scan("Masks::Server::Recurring.inline").size
      assert_match "production:", schedule
    end
  end

  test "a host schedule with a default block gets the engine's jobs there, once" do
    File.write(File.join(destination_root, "config/recurring.yml"), <<~YAML)
      default: &default
        tidy:
          class: TidyJob
          schedule: every day

      production:
        <<: *default
    YAML

    run_generator %w[--at /auth]
    run_generator %w[--at /auth]

    assert_file "config/recurring.yml" do |schedule|
      assert_equal 1, schedule.scan(Masks::Server::Recurring::INCLUDE).size
      assert_match(/\Adefault: &default\n#{Regexp.escape(Masks::Server::Recurring::INCLUDE)}\n  tidy:/, schedule)
    end
  end

  test "a host schedule written per environment gets the engine's jobs in each" do
    File.write(File.join(destination_root, "config/recurring.yml"), "development:\n  tidy:\n    class: TidyJob\n    schedule: every day\n\nproduction:\n  tidy:\n    class: TidyJob\n    schedule: every day\n")

    run_generator %w[--at /auth]

    assert_file "config/recurring.yml" do |schedule|
      assert_equal 2, schedule.scan(Masks::Server::Recurring::INCLUDE).size
    end
  end

  test "the generator says what the schedule needs from the host" do
    output = run_generator %w[--at /auth]

    assert_match "maintenance queue", output
  end

  test "puma serves LDAP after one run or two" do
    File.write(File.join(destination_root, "config/puma.rb"), "threads 3, 3\n")

    run_generator %w[--at /auth]
    run_generator %w[--at /auth]

    assert_file "config/puma.rb" do |puma|
      assert_equal 1, puma.scan("plugin :masks_ldap").size
    end
  end
end
