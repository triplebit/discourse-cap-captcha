# frozen_string_literal: true

module DiscourseCapCaptcha
  class TokensController < ::ApplicationController
    requires_plugin PLUGIN_NAME

    skip_before_action :redirect_to_login_if_required

    TOKEN_TTL = 2.minutes
    MAX_TOKEN_LENGTH = 1024

    def create
      raise Discourse::NotFound if !DiscourseCapCaptcha.selected?

      token = params[:token]
      if !token.is_a?(String) || token.blank? || token.size > MAX_TOKEN_LENGTH
        raise Discourse::InvalidParameters.new(:token)
      end

      server_session.set(Provider::TOKEN_KEY, token, expires: TOKEN_TTL)
      render json: { success: "OK" }
    end
  end
end
