require "rails_helper"

RSpec.describe AppHost do
  around do |example|
    keys = %w[APP_HOST APP_PORT APP_PROTOCOL APP_HOSTS APP_ALLOW_LAN]
    previous = keys.index_with { |key| ENV[key] }
    keys.each { |key| ENV.delete(key) }
    example.run
  ensure
    previous.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
  end

  it "uses localhost and port 3000 in test" do
    expect(described_class.host).to eq("localhost")
    expect(described_class.port).to eq(3000)
    expect(described_class.mailer_url_options).to include(host: "localhost", port: 3000, protocol: "http")
  end

  it "honors APP_HOST and APP_PROTOCOL" do
    ENV["APP_HOST"] = "permits.example.test"
    ENV["APP_PROTOCOL"] = "https"
    ENV["APP_PORT"] = "443"
    expect(described_class.mailer_url_options).to eq(host: "permits.example.test", protocol: "https", port: 443)
    expect(described_class.allowed_hosts).to include("permits.example.test")
  end
end
