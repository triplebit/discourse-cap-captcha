# frozen_string_literal: true

module DiscourseCapCaptcha
  # Implements the interface discourse-captcha expects from a provider. Cap is
  # self-hosted, so verification goes to the configured instance.
  class Provider
    TOKEN_KEY = "cap_token"

    def self.instance_url
      url = SiteSetting.cap_captcha_instance_url.to_s.strip.chomp("/")
      return if !url.start_with?("https://")

      url if FinalDestination.new(url).validate_uri
    end

    def self.configured?
      instance_url.present? && SiteSetting.cap_captcha_site_key.present? &&
        SiteSetting.cap_captcha_secret_key.present?
    end

    def fetch_captcha_token(server_session)
      token = server_session[TOKEN_KEY]
      server_session.delete(TOKEN_KEY)
      token
    end

    def captcha_verification_url
      instance_url = self.class.instance_url
      raise Discourse::InvalidAccess if instance_url.blank?

      "#{instance_url}/#{ERB::Util.url_encode(SiteSetting.cap_captcha_site_key)}/siteverify"
    end

    def send_captcha_verification(captcha_token)
      uri = URI.parse(captcha_verification_url)

      http = FinalDestination::HTTP.new(uri.host, uri.port)
      http.use_ssl = true

      request = FinalDestination::HTTP::Post.new(uri.request_uri)
      request.set_form_data(
        "secret" => SiteSetting.cap_captcha_secret_key,
        "response" => captcha_token,
      )

      http.request(request)
    end

    # Cap answers a rejected token with a 4xx status and `success: false`.
    def validate_captcha_response(response)
      raise Discourse::InvalidAccess if response.code.to_i >= 500

      response_json = JSON.parse(response.body)
      if !response_json.is_a?(Hash) || response_json["success"] != true
        raise Discourse::InvalidAccess
      end

      response_json
    end

    def signup_score(_response_json)
      nil
    end
  end
end
