import { tracked } from "@glimmer/tracking";
import Service from "@ember/service";
import { render, settled } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import { i18n } from "discourse-i18n";
import CapCaptcha from "discourse/plugins/discourse-cap-captcha/discourse/components/cap-captcha";

// Plugin tests run without the other plugins' JavaScript, so this stands in
// for the captcha service that discourse-captcha provides.
class CaptchaServiceStub extends Service {
  @tracked invalid = true;
  @tracked submitted = false;
  @tracked token = null;
  captcha = null;
  widgetId = null;

  get submitFailed() {
    return this.submitted && this.invalid;
  }

  registerWidget(captcha, id) {
    this.captcha = captcha;
    this.widgetId = id;
  }

  reset() {
    this.invalid = true;
    this.submitted = false;
    this.token = null;
    this.captcha?.reset(this.widgetId);
  }
}

module("Integration | Component | CapCaptcha", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    this.owner.register("service:captcha-service", CaptchaServiceStub);
    this.siteSettings.cap_captcha_instance_url = "https://cap.example.com/";
    this.siteSettings.cap_captcha_site_key = "abc123";
    if (!customElements.get("cap-widget")) {
      customElements.define(
        "cap-widget",
        class extends HTMLElement {
          reset() {
            this.dispatchEvent(new CustomEvent("reset"));
          }
        }
      );
    }
    this.captchaService = this.owner.lookup("service:captcha-service");
  });

  test("passes the solved token to the captcha service", async function (assert) {
    await render(<template><CapCaptcha /></template>);

    assert
      .dom("#cap-captcha-field cap-widget")
      .hasAttribute(
        "data-cap-api-endpoint",
        "https://cap.example.com/abc123/",
        "points the widget at the site key on the instance"
      );
    assert.true(this.captchaService.invalid, "starts unsolved");

    document
      .querySelector("cap-widget")
      .dispatchEvent(
        new CustomEvent("solve", { detail: { token: "abc123:id:value" } })
      );
    await settled();

    assert.strictEqual(
      this.captchaService.token,
      "abc123:id:value",
      "stores the token"
    );
    assert.false(this.captchaService.invalid, "marks the captcha as solved");
  });

  test("clears the token when the service resets the widget", async function (assert) {
    await render(<template><CapCaptcha /></template>);
    document
      .querySelector("cap-widget")
      .dispatchEvent(
        new CustomEvent("solve", { detail: { token: "abc123:id:value" } })
      );

    this.captchaService.reset();
    await settled();

    assert.strictEqual(this.captchaService.token, null, "clears the token");
    assert.true(this.captchaService.invalid, "requires a new solve");
  });

  test("invalidates the token when the widget reports an error", async function (assert) {
    await render(<template><CapCaptcha /></template>);
    const widget = document.querySelector("cap-widget");
    widget.dispatchEvent(
      new CustomEvent("solve", { detail: { token: "abc123:id:value" } })
    );
    widget.dispatchEvent(
      new CustomEvent("error", { detail: { code: "network_error" } })
    );
    await settled();

    assert.true(this.captchaService.invalid, "requires a new solve");
  });

  test("explains a missing configuration instead of rendering a widget", async function (assert) {
    this.siteSettings.cap_captcha_instance_url = "";

    await render(<template><CapCaptcha /></template>);

    assert
      .dom(".alert-error")
      .hasText(
        i18n("discourse_cap_captcha.load_failed"),
        "shows the load failure"
      );
    assert.dom("cap-widget").doesNotExist("does not render the widget");
  });
});
