# frozen_string_literal: true

RSpec.describe "Signup with Cap" do
  let(:signup_page) { PageObjects::Pages::Signup.new }

  before do
    SiteSetting.enable_local_logins = true
    SiteSetting.enable_local_logins_via_code = false
    SiteSetting.discourse_captcha_enabled = true
    SiteSetting.discourse_captcha_provider = DiscourseCapCaptcha::PROVIDER
    SiteSetting.cap_captcha_instance_url = "https://cap.example.com"
    SiteSetting.cap_captcha_site_key = "abc123"
    SiteSetting.cap_captcha_secret_key = "sk-test-secret"

    # Stands in for the widget script, which is served by the Cap instance or a CDN.
    page.driver.with_browser_page { |browser_page| browser_page.add_init_script(script: <<~JS) }
        customElements.define("cap-widget", class extends HTMLElement {
          connectedCallback() {
            this.textContent = "I'm a human";
            this.addEventListener("click", () =>
              this.dispatchEvent(
                new CustomEvent("solve", { detail: { token: "abc123:id:value" } })
              )
            );
          }

          reset() {
            this.dispatchEvent(new CustomEvent("reset"));
          }
        });
      JS
  end

  it "requires the challenge and creates the account once Cap accepts the token" do
    stub_request(:post, "https://cap.example.com/abc123/siteverify").with(
      body: {
        secret: "sk-test-secret",
        response: "abc123:id:value",
      },
    ).to_return(status: 200, body: { success: true }.to_json)

    signup_page
      .open
      .fill_email("test@example.com")
      .fill_username("testuser")
      .fill_password("supersecurepassword")
    expect(signup_page).to have_valid_fields
    expect(page).to have_css(
      "#cap-captcha-field cap-widget[data-cap-api-endpoint='https://cap.example.com/abc123/']",
    )

    signup_page.click_create_account
    expect(page).to have_content(I18n.t("js.discourse_captcha.missing_token"))
    expect(User.find_by(username: "testuser")).to be_nil

    find("cap-widget").click
    signup_page.click_create_account

    expect(page).to have_current_path("/u/account-created")
    expect(User.find_by(username: "testuser")).to be_present
  end

  it "does not render the widget when another provider is selected" do
    SiteSetting.discourse_captcha_provider = "none"

    signup_page.open

    expect(page).to have_no_css("#cap-captcha-field")
  end
end
