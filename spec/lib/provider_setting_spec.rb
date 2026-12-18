# frozen_string_literal: true

RSpec.describe DiscourseCapCaptcha do
  it "offers Cap next to the bundled providers" do
    choices = SiteSetting.type_supervisor.type_hash(:discourse_captcha_provider)[:choices]

    expect(choices).to include("hcaptcha", "none")
    expect(choices.count("cap")).to eq(1)
    expect { SiteSetting.discourse_captcha_provider = "cap" }.not_to raise_error
  end
end
