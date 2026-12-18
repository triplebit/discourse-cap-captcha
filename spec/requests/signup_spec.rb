# frozen_string_literal: true

RSpec.describe "Signing up with Cap" do
  let(:token) { "abc123:id:value" }
  let(:verification_url) { "https://cap.example.com/abc123/siteverify" }
  let(:user_params) do
    get "/session/hp.json"
    {
      email: "awesomeunicorn@discourse.org",
      username: "awesomeunicorn",
      password: "P4ssw0rd$$",
      password_confirmation: response.parsed_body["value"],
      challenge: response.parsed_body["challenge"].reverse,
    }
  end

  before do
    SiteSetting.enable_local_logins = true
    SiteSetting.discourse_captcha_enabled = true
    SiteSetting.discourse_captcha_provider = DiscourseCapCaptcha::PROVIDER
    SiteSetting.cap_captcha_instance_url = "https://cap.example.com"
    SiteSetting.cap_captcha_site_key = "abc123"
    SiteSetting.cap_captcha_secret_key = "sk-cap-secret"
  end

  describe "POST /u" do
    it "creates the account when Cap accepts the token" do
      stub_request(:post, verification_url).with(
        body: {
          secret: "sk-cap-secret",
          response: token,
        },
      ).to_return(status: 200, body: { success: true }.to_json)

      post "/captcha/cap/create.json", params: { token: token }
      post "/u.json", params: user_params

      expect(response.parsed_body["success"]).to eq(true)
      expect(User.find_by(username: "awesomeunicorn")).to be_present
    end

    it "rejects the signup when Cap rejects the token" do
      stub_request(:post, verification_url).to_return(
        status: 404,
        body: { success: false, error: "Token not found" }.to_json,
      )

      post "/captcha/cap/create.json", params: { token: token }
      post "/u.json", params: user_params

      expect(response.parsed_body).to include(
        "success" => false,
        "message" => I18n.t("captcha_verification_failed"),
      )
      expect(User.find_by(username: "awesomeunicorn")).to be_nil
    end

    it "rejects the signup when no token was submitted" do
      post "/u.json", params: user_params

      expect(response.parsed_body["message"]).to eq(I18n.t("captcha_verification_failed"))
    end

    it "rejects the signup when this plugin is disabled while Cap is selected" do
      SiteSetting.cap_captcha_enabled = false

      post "/u.json", params: user_params

      expect(response.parsed_body["message"]).to eq(I18n.t("captcha_not_configured"))
    end

    it "leaves the bundled providers working" do
      SiteSetting.discourse_captcha_provider = "hcaptcha"
      SiteSetting.hcaptcha_site_key = "site-key"
      SiteSetting.hcaptcha_secret_key = "secret-key"
      stub_request(:post, "https://hcaptcha.com/siteverify").to_return(
        status: 200,
        body: { success: true }.to_json,
      )

      post "/captcha/hcaptcha/create.json", params: { token: "hcaptcha-token" }
      post "/u.json", params: user_params

      expect(response.parsed_body["success"]).to eq(true)
    end

    it "rejects the signup when Cap is not fully configured" do
      SiteSetting.cap_captcha_instance_url = ""

      post "/captcha/cap/create.json", params: { token: token }
      post "/u.json", params: user_params

      expect(response.parsed_body["message"]).to eq(I18n.t("captcha_not_configured"))
    end
  end
end
