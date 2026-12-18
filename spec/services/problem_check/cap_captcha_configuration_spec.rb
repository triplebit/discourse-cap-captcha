# frozen_string_literal: true

RSpec.describe ProblemCheck::CapCaptchaConfiguration do
  subject(:check) { described_class.new }

  before do
    SiteSetting.discourse_captcha_enabled = true
    SiteSetting.discourse_captcha_provider = DiscourseCapCaptcha::PROVIDER
    SiteSetting.cap_captcha_instance_url = "https://cap.example.com"
    SiteSetting.cap_captcha_site_key = "abc123"
    SiteSetting.cap_captcha_secret_key = "sk-test-secret"
  end

  describe "#call" do
    it "passes when Cap is selected and fully configured" do
      expect(check).to be_chill_about_it
    end

    it "reports a problem when the instance URL, site key or secret key is blank" do
      %i[cap_captcha_instance_url cap_captcha_site_key cap_captcha_secret_key].each do |setting|
        original = SiteSetting.get(setting)
        SiteSetting.set(setting, "")

        expect(check).to have_a_problem.with_priority("high")

        SiteSetting.set(setting, original)
      end
    end

    it "reports a problem when Cap is selected but this plugin is disabled" do
      SiteSetting.cap_captcha_enabled = false

      expect(check).to have_a_problem.with_priority("high")
    end

    it "passes with blank settings when another provider is selected" do
      SiteSetting.discourse_captcha_provider = "none"
      SiteSetting.cap_captcha_secret_key = ""

      expect(check).to be_chill_about_it
    end

    it "passes with blank settings when captcha is disabled" do
      SiteSetting.discourse_captcha_enabled = false
      SiteSetting.cap_captcha_secret_key = ""

      expect(check).to be_chill_about_it
    end
  end
end
