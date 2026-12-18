# frozen_string_literal: true

class ProblemCheck::CapCaptchaConfiguration < ProblemCheck
  self.priority = "high"

  def call
    return no_problem if !DiscourseCapCaptcha.selected?
    if SiteSetting.cap_captcha_enabled && DiscourseCapCaptcha::Provider.configured?
      return no_problem
    end

    problem
  end
end
