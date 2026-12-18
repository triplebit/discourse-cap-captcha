# frozen_string_literal: true

RSpec.describe DiscourseCapCaptcha::TokensController do
  before do
    SiteSetting.discourse_captcha_enabled = true
    SiteSetting.discourse_captcha_provider = DiscourseCapCaptcha::PROVIDER
  end

  describe "#create" do
    it "stores the token in the server session for 2 minutes" do
      post "/captcha/cap/create.json", params: { token: "abc123:id:value" }

      expect(response.status).to eq(200)
      expect(response.parsed_body["success"]).to eq("OK")
      expect(server_session["cap_token"]).to eq("abc123:id:value")
      expect(server_session.ttl("cap_token")).to be_between(1, 120)
    end

    it "returns 400 for a blank or oversized token" do
      ["", "a" * 1025].each do |token|
        post "/captcha/cap/create.json", params: { token: token }

        expect(response.status).to eq(400)
      end
    end

    it "returns 404 when another provider is selected" do
      SiteSetting.discourse_captcha_provider = "hcaptcha"

      post "/captcha/cap/create.json", params: { token: "abc123:id:value" }

      expect(response.status).to eq(404)
    end

    it "returns 404 when this plugin is disabled" do
      SiteSetting.cap_captcha_enabled = false

      post "/captcha/cap/create.json", params: { token: "abc123:id:value" }

      expect(response.status).to eq(404)
    end
  end
end
