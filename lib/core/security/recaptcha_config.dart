/// Google reCAPTCHA v2 — same site key as web [CustomRecaptcha.tsx].
const String kRecaptchaSiteKey = '6LfZunYsAAAAAChMIIbG-lhkDy6uMnAgm9cfZnrN';

/// QA/dev switch — set `RECAPTCHA_ENABLED=false` via `--dart-define` to bypass
/// client-side CAPTCHA on login/register. Defaults to `true` for production.
/// Re-enable before the first public release.
const bool kRecaptchaEnabled = bool.fromEnvironment(
  'RECAPTCHA_ENABLED',
  defaultValue: true,
);

const double kRecaptchaWidgetWidth = 304;

/// Image-challenge iframe is wider than the checkbox widget.
const double kRecaptchaChallengeWidth = 400;

/// Upper bound for measured challenge width (image grid + header).
const double kRecaptchaChallengeMaxWidth = 460;

/// Max height for expanded image challenge inside the modal.
const double kRecaptchaChallengeMaxHeight = 620;

/// Matches web `REJECT_RESET_MS`.
const int kRecaptchaRejectResetMs = 2500;
