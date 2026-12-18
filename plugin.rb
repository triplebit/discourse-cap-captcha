# frozen_string_literal: true

# name: discourse-cap-captcha
# about: Adds Cap (https://trycap.dev), a self-hosted proof-of-work CAPTCHA, as a provider for the bundled discourse-captcha plugin
# version: 0.1.0
# authors: Triplebit
# url: https://github.com/triplebit/discourse-cap-captcha
# required_version: 2.7.0

enabled_site_setting :cap_captcha_enabled

register_asset "stylesheets/common/cap-captcha.scss"

module ::DiscourseCapCaptcha
  PLUGIN_NAME = "discourse-cap-captcha"
  PROVIDER = "cap"
  PROVIDER_SETTING = :discourse_captcha_provider

  # False when the bundled discourse-captcha plugin is missing or has changed shape.
  def self.captcha_plugin_available?
    defined?(::DiscourseCaptcha::CaptchaVerification) && SiteSetting.has_setting?(PROVIDER_SETTING)
  end

  def self.selected?
    captcha_plugin_available? && SiteSetting.discourse_captcha_enabled &&
      SiteSetting.discourse_captcha_provider == PROVIDER
  end
end

require_relative "lib/discourse_cap_captcha/provider"
require_relative "lib/discourse_cap_captcha/verification_extension"

after_initialize do
  require_relative "app/controllers/discourse_cap_captcha/tokens_controller"
  require_relative "app/services/problem_check/cap_captcha_configuration"

  if DiscourseCapCaptcha.captcha_plugin_available?
    choices = SiteSetting.type_supervisor.type_hash(DiscourseCapCaptcha::PROVIDER_SETTING)[:choices]
    if choices.exclude?(DiscourseCapCaptcha::PROVIDER)
      SiteSetting.type_supervisor.load_setting(
        DiscourseCapCaptcha::PROVIDER_SETTING,
        choices: [DiscourseCapCaptcha::PROVIDER],
      )
    end

    reloadable_patch do
      DiscourseCaptcha::CaptchaVerification.prepend(DiscourseCapCaptcha::VerificationExtension)
    end
  else
    Rails.logger.warn(
      "discourse-cap-captcha needs the bundled discourse-captcha plugin, which was not found.",
    )
  end

  register_problem_check ProblemCheck::CapCaptchaConfiguration

  # The bundled plugin's client posts the solved token to /captcha/<provider>/create.
  Discourse::Application.routes.prepend do
    post "/captcha/cap/create" => "discourse_cap_captcha/tokens#create"
  end
end
