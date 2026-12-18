# frozen_string_literal: true

RSpec.describe DiscourseCapCaptcha::Provider do
  subject(:provider) { described_class.new }

  before do
    SiteSetting.cap_captcha_instance_url = "https://cap.example.com"
    SiteSetting.cap_captcha_site_key = "abc123"
    SiteSetting.cap_captcha_secret_key = "sk-test-secret"
  end

  describe ".instance_url" do
    it "removes a trailing slash and keeps a sub-path" do
      SiteSetting.cap_captcha_instance_url = "https://cap.example.com/cap/"

      expect(described_class.instance_url).to eq("https://cap.example.com/cap")
    end

    it "is nil for an IP address" do
      SiteSetting.cap_captcha_instance_url = "https://127.0.0.1"

      expect(described_class.instance_url).to be_nil
    end

    it "cannot be saved with a port or a non-HTTPS scheme" do
      %w[https://cap.example.com:3000 http://cap.example.com].each do |url|
        expect { SiteSetting.cap_captcha_instance_url = url }.to raise_error(
          Discourse::InvalidParameters,
        )
      end
    end
  end

  describe ".configured?" do
    it "requires the instance URL, site key and secret key" do
      expect(described_class.configured?).to eq(true)

      %i[cap_captcha_instance_url cap_captcha_site_key cap_captcha_secret_key].each do |setting|
        original = SiteSetting.get(setting)
        SiteSetting.set(setting, "")

        expect(described_class.configured?).to eq(false)

        SiteSetting.set(setting, original)
      end
    end
  end

  describe "#fetch_captcha_token" do
    it "returns the stored token once" do
      server_session = ServerSession.new(SecureRandom.hex)
      server_session["cap_token"] = "abc123:id:value"

      expect(provider.fetch_captcha_token(server_session)).to eq("abc123:id:value")
      expect(provider.fetch_captcha_token(server_session)).to be_nil
    end
  end

  describe "#send_captcha_verification" do
    it "posts the secret and token to the site key's siteverify endpoint" do
      stub =
        stub_request(:post, "https://cap.example.com/abc123/siteverify").with(
          body: {
            secret: "sk-test-secret",
            response: "abc123:id:value",
          },
        ).to_return(status: 200, body: '{"success":true}')

      response = provider.send_captcha_verification("abc123:id:value")

      expect(stub).to have_been_requested
      expect(provider.validate_captcha_response(response)).to eq("success" => true)
    end

    it "raises when the instance URL is missing" do
      SiteSetting.cap_captcha_instance_url = ""

      expect { provider.send_captcha_verification("abc123:id:value") }.to raise_error(
        Discourse::InvalidAccess,
      )
    end
  end

  describe "#validate_captcha_response" do
    it "rejects 4xx verdicts, server errors and unexpected bodies" do
      [
        { status: 404, body: { success: false, error: "Token not found" }.to_json },
        { status: 502, body: "Bad gateway" },
        { status: 200, body: "[]" },
        { status: 200, body: { success: "true" }.to_json },
      ].each do |verdict|
        stub_request(:post, "https://cap.example.com/abc123/siteverify").to_return(**verdict)
        response = provider.send_captcha_verification("abc123:id:value")

        expect { provider.validate_captcha_response(response) }.to raise_error(
          Discourse::InvalidAccess,
        )
      end
    end
  end
end
