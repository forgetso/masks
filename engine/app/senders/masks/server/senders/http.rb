module Masks
  module Server
    module Senders
      module Http
        private

          def post_json(url, payload, headers = {})
            request(url, payload.to_json, headers.merge("Content-Type" => "application/json"))
          end

          def post_form(url, form, headers = {})
            post_encoded(url, URI.encode_www_form(form), headers)
          end

          def post_encoded(url, body, headers = {})
            request(url, body, headers.merge("Content-Type" => "application/x-www-form-urlencoded"))
          end

          def basic(user, password)
            "Basic #{Base64.strict_encode64("#{user}:#{password}")}"
          end

          def request(url, body, headers)
            uri = URI(url)
            held = Net::HTTP::Post.new(uri, headers.merge("Accept" => "application/json"))
            held.body = body

            response = Outbound.request!(uri, held)

            refuse!(response) unless response.is_a?(Net::HTTPSuccess)

            response
          rescue Outbound::Refused, IOError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError, SocketError => error
            raise Sender::Failed, "#{self.class.label} could not be reached: #{error.message}"
          end

          def refuse!(response)
            raise Sender::Failed, "#{self.class.label} refused the message (#{response.code}): " \
                                  "#{Outbound.body(response).byteslice(0, 300)}"
          end

          def parsed(response)
            JSON.parse(Outbound.body(response))
          rescue JSON::ParserError
            {}
          end
      end
    end
  end
end
