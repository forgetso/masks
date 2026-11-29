module Masks
  module Server
    require "test_helper"

    class RecurringTest < ActiveSupport::TestCase
      test "every job that spans the tenants is on the engine's schedule" do
        ::Rails.application.eager_load!

        shipped = Engine.root.join("app/jobs").to_s
        spanning = ApplicationJob.descendants.select do |job|
          job.across_tenants && Object.const_source_location(job.name)&.first&.start_with?(shipped)
        end.map(&:name).sort

        assert_equal spanning, Recurring.job_classes.sort
      end

      test "the server's schedule is the engine's, in every environment" do
        parsed = ActiveSupport::ConfigurationFile.parse(::Rails.root.join("config/recurring.yml"))

        %w[development test production].each do |environment|
          assert_equal Recurring.tasks, parsed.fetch(environment), environment
        end
      end

      test "the one-line form and the block form both read back as the tasks" do
        assert_equal Recurring.tasks, YAML.safe_load("default: &default #{Recurring.inline}").fetch("default")
        assert_equal Recurring.tasks.merge("tidy" => { "class" => "TidyJob" }),
                     YAML.safe_load("default:\n  #{Recurring.block}\n  tidy:\n    class: TidyJob\n").fetch("default")
      end

      test "the entries read as YAML under any indent, on any queue" do
        parsed = YAML.safe_load("jobs:\n#{Recurring.entries(queue: 'default')}")

        assert_equal Recurring.tasks.keys, parsed.fetch("jobs").keys
        assert_equal [ "default" ], parsed.fetch("jobs").values.map { |task| task["queue"] }.uniq
      end
    end
  end
end
