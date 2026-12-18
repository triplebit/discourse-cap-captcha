import Component from "@glimmer/component";
import CapCaptcha from "../../components/cap-captcha.gjs";

function capSelected(siteSettings) {
  return (
    siteSettings.cap_captcha_enabled &&
    siteSettings.discourse_captcha_enabled &&
    siteSettings.discourse_captcha_provider === "cap"
  );
}

export default class CapCaptchaConnector extends Component {
  // Invitations and password resets are never challenged.
  static shouldRender(args, context) {
    return (
      capSelected(context.siteSettings) &&
      !["invite", "password-reset"].includes(args.context)
    );
  }

  <template>
    <div class="code-login-email-step-fields-outlet cap-captcha-connector">
      <div class="input-group">
        <CapCaptcha />
      </div>
    </div>
  </template>
}
