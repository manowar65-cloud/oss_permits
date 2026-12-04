# Public hostname used for mailer links and Host-header allowlisting.
require "ipaddr"

module AppHost
  module_function

  def host
    ENV["APP_HOST"].presence || (Rails.env.production? ? nil : "localhost")
  end

  def port
    explicit = ENV["APP_PORT"].presence&.to_i
    return explicit if explicit
    return 3000 if Rails.env.development? || Rails.env.test?

    nil
  end

  def protocol
    ENV.fetch("APP_PROTOCOL") { Rails.env.production? ? "https" : "http" }
  end

  def mailer_url_options
    opts = { host: host.presence || "localhost", protocol: protocol }
    opts[:port] = port if port
    opts
  end

  def extra_hosts
    ENV.fetch("APP_HOSTS", "").split(",").map(&:strip).reject(&:blank?)
  end

  def lan_allowed?
    !Rails.env.production? || ENV["APP_ALLOW_LAN"] == "1"
  end

  def allowed_hosts
    hosts = []
    hosts << host if host.present?
    hosts.concat(extra_hosts)
    if lan_allowed?
      hosts << "localhost"
      hosts << "127.0.0.1"
      hosts << IPAddr.new("192.168.0.0/16")
      hosts << IPAddr.new("10.0.0.0/8")
    end
    hosts.uniq
  end
end
