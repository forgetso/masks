class SecureSessionCookie
  def initialize(app)
    @app = app
  end

  def call(env)
    options = env[Rack::RACK_SESSION_OPTIONS]
    options[:secure] = ActionDispatch::Request.new(env).ssl? if options

    @app.call(env)
  end
end
