# discourse-cap-captcha

Adds [Cap](https://trycap.dev/), a self-hosted proof-of-work CAPTCHA, as a provider for the
`discourse-captcha` plugin that ships with Discourse. Once selected, Cap protects the same
places the bundled providers do: the signup form and the "log in with a code" email step.

This is a separate plugin, not a fork: it adds a `cap` choice to the bundled plugin's
`discourse_captcha_provider` setting and plugs a Cap provider into its verification flow.

## Requirements

- A Discourse version that bundles the `discourse-captcha` plugin.
- Your own Cap server (`capd`). Cap has no hosted service. It must be reachable over HTTPS on a
  hostname and the standard port 443, both by visitors' browsers and by your Discourse server.

## Installation

Add the repository to the plugins section of your `containers/app.yml` and rebuild:

```yaml
hooks:
  after_code:
    - exec:
        cd: $home/plugins
        cmd:
          - git clone https://github.com/triplebit/discourse-cap-captcha.git
```

```bash
./launcher rebuild app
```

## Configuration

1. Deploy `capd` by following the [Cap quickstart](https://trycap.dev/guide/) and create a site
   key in its dashboard. The key's **Key settings** page shows the site key and the secret key.
   The secret key starts with `sk-` and is not the dashboard's admin key.
2. In Discourse, open **Admin > Plugins > Cap CAPTCHA** settings and fill in:
   - `cap_captcha_instance_url`: your Cap server, for example `https://cap.example.com`
   - `cap_captcha_site_key` and `cap_captcha_secret_key`
3. In the bundled **Captcha** plugin's settings, turn on `discourse_captcha_enabled` and set
   `discourse_captcha_provider` to `cap`.

### Serving the widget from your own server

By default the widget script and its WebAssembly solvers load from jsDelivr. To avoid that
third-party request, turn on **Instance settings > Widget files > Serve widget files from this
server** in the Cap dashboard, then enable `cap_captcha_self_hosted_widget`.

### Cap servers on a private network

If your Cap server resolves to a private address, add its hostname to the
`allowed_internal_hosts` site setting so Discourse can verify tokens.

## Limitations

- The **Test** tab on the bundled Captcha plugin's admin page only knows the bundled providers.
  With Cap selected it reports that no provider is configured. This does not affect signups.
- If Cap is selected and this plugin is disabled or incomplete, signups are rejected with
  "Captcha is enabled but not properly configured" and a warning appears on the admin
  dashboard.

## How it hooks into discourse-captcha

The plugin relies on these parts of the bundled plugin, so a change to any of them upstream
can require an update here:

- the `discourse_captcha_provider` enum setting, to which `cap` is appended at boot
- `DiscourseCaptcha::CaptchaVerification#captcha_provider_selector`, which is extended to return
  the Cap provider
- the client posting the solved token to `/captcha/<provider>/create`
- the `captcha-service` frontend service and the `create-account-after-user-fields` and
  `code-login-email-step-fields` plugin outlets

## Development

Link the plugin into a Discourse checkout's `plugins` directory, then:

```bash
LOAD_PLUGINS=1 bin/rspec plugins/discourse-cap-captcha/spec
```

```bash
bin/qunit --standalone --target discourse-cap-captcha
```

## License

GPL-2.0. See [LICENSE](LICENSE).
