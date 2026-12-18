import Component from "@glimmer/component";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import { bind } from "discourse/lib/decorators";
import loadScript from "discourse/lib/load-script";
import DAsyncContent from "discourse/ui-kit/d-async-content";
import DInputTip from "discourse/ui-kit/d-input-tip";
import I18n, { i18n } from "discourse-i18n";

// Keep in step with the widget release documented at https://trycap.dev/guide/widget.html
const WIDGET_VERSION = "0.1.68";
const WIDGET_ELEMENT = "cap-widget";

// The captcha service resets the widget it was given through this interface.
const WIDGET_API = {
  reset(widget) {
    if (widget?.isConnected) {
      widget.reset();
    }
  },
};

export default class CapCaptcha extends Component {
  @service captchaService;
  @service siteSettings;

  renderWidget = modifier((element) => {
    const widget = document.createElement(WIDGET_ELEMENT);
    widget.setAttribute("data-cap-api-endpoint", this.#apiEndpoint);
    widget.setAttribute(
      "data-cap-lang",
      I18n.currentLocale().replace(/_/g, "-").toLowerCase()
    );

    const onSolve = (event) => {
      const token = event.detail?.token;
      this.captchaService.token = token || null;
      this.captchaService.invalid = !token;
    };
    const invalidate = () => {
      this.captchaService.token = null;
      this.captchaService.invalid = true;
    };

    widget.addEventListener("solve", onSolve);
    widget.addEventListener("reset", invalidate);
    widget.addEventListener("error", invalidate);
    element.replaceChildren(widget);
    this.captchaService.registerWidget(WIDGET_API, widget);

    return () => {
      // The widget fires a final `reset` while it is being removed.
      widget.removeEventListener("solve", onSolve);
      widget.removeEventListener("reset", invalidate);
      widget.removeEventListener("error", invalidate);
      widget.remove();
    };
  });

  get #instanceUrl() {
    return (this.siteSettings.cap_captcha_instance_url || "")
      .trim()
      .replace(/\/+$/, "");
  }

  get #siteKey() {
    return this.siteSettings.cap_captcha_site_key;
  }

  get #apiEndpoint() {
    return `${this.#instanceUrl}/${encodeURIComponent(this.#siteKey)}/`;
  }

  get #selfHosted() {
    return this.siteSettings.cap_captcha_self_hosted_widget;
  }

  get #scriptUrl() {
    return this.#selfHosted
      ? `${this.#instanceUrl}/assets/widget.js`
      : `https://cdn.jsdelivr.net/npm/cap-widget@${WIDGET_VERSION}`;
  }

  @bind
  async loadWidget() {
    if (!this.#instanceUrl || !this.#siteKey) {
      throw new Error("Cap is not configured");
    }

    if (!customElements.get(WIDGET_ELEMENT)) {
      this.#configureWidget();
      await loadScript(this.#scriptUrl);
    }

    if (!customElements.get(WIDGET_ELEMENT)) {
      throw new Error(`${this.#scriptUrl} did not define <${WIDGET_ELEMENT}>`);
    }

    return true;
  }

  // The widget reads these globals when it solves a challenge.
  #configureWidget() {
    // Cap's instrumentation frame inherits the page's Content Security Policy
    // and only runs when it carries the page's nonce.
    const nonce = document.querySelector("script[nonce]")?.nonce;
    if (nonce) {
      window.CAP_SCRIPT_NONCE ??= nonce;
      window.CAP_CSS_NONCE ??= nonce;
    }

    if (this.#selfHosted) {
      window.CAP_CUSTOM_WASM_URL ??= `${this.#instanceUrl}/assets/cap_wasm_bg.wasm`;
      window.CAP_CUSTOM_HASHWX_URL ??= `${this.#instanceUrl}/assets/hashwx.wasm`;
    }
  }

  <template>
    <DAsyncContent @asyncData={{this.loadWidget}}>
      <:loading>
        <div class="captcha-container captcha-loading">
          {{i18n "loading"}}
        </div>
      </:loading>
      <:content>
        <div
          class="captcha-container cap-captcha"
          id="cap-captcha-field"
          {{this.renderWidget}}
        ></div>
      </:content>
      <:error>
        <div class="alert alert-error">
          {{i18n "discourse_cap_captcha.load_failed"}}
        </div>
      </:error>
    </DAsyncContent>

    {{#if this.captchaService.submitFailed}}
      <DInputTip @validation={{this.captchaService.inputValidation}} />
    {{/if}}
  </template>
}
