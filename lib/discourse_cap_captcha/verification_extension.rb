# frozen_string_literal: true

module DiscourseCapCaptcha
  # Prepended to DiscourseCaptcha::CaptchaVerification, which only knows its own providers.
  module VerificationExtension
    private

    def captcha_provider_selector
      return super if SiteSetting.discourse_captcha_provider != PROVIDER

      Provider.new if SiteSetting.cap_captcha_enabled && Provider.configured?
    end
  end
end
