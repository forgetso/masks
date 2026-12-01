module Masks
  module Server
    module Manage
      class ExportsController < ApplicationController
        include ActionController::Live

        def show
          export = EventExport.open(params[:token], tenant: current_tenant)

          return head(:not_found) if export.nil?
          exporter = export.exporter

          return head(:forbidden) unless exporter&.manages? && current_actor&.id == exporter.id

          response.headers["Cache-Control"] = "no-store"
          response.headers["X-Content-Type-Options"] = "nosniff"

          send_stream(filename: export.filename(current_tenant), type: "application/x-ndjson", disposition: "attachment") do |stream|
            export.each_line(current_tenant) { |line| stream.write(line) }
          end
        end
      end
    end
  end
end
