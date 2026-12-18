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
  static shouldRender(args, context) {
    return capSelected(context.siteSettings);
  }

  <template>
    <div
      class="create-account-after-user-fields-outlet cap-captcha-connector"
      ...attributes
    >
      <div class="input-group">
        <CapCaptcha />
      </div>
    </div>
  </template>
}
