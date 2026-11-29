require "yaml"

module Masks
  module Server
    module Recurring
      PATH = File.expand_path("../../../config/recurring.yml", __dir__)
      INCLUDE = "<%= Masks::Server::Recurring.entries %>".freeze

      module_function

      def tasks(queue: nil)
        loaded = YAML.safe_load_file(PATH)

        queue ? loaded.transform_values { |task| task.merge("queue" => queue) } : loaded
      end

      def job_classes
        tasks.values.map { |task| task.fetch("class") }
      end

      def entries(indent: 2, queue: nil)
        tasks(queue: queue).to_yaml.delete_prefix("---\n").lines.map { |line| "#{' ' * indent}#{line}" }.join
      end
    end
  end
end
