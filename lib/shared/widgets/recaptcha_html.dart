import '../../config/env.dart';
import '../../core/security/recaptcha_config.dart';

/// reCAPTCHA page — scroll happens inside the WebView at native widget size.
String buildRecaptchaHtml(String locale) {
  final hl = locale == 'ar' ? 'ar' : 'en';
  return '''
<!DOCTYPE html>
<html lang="$hl">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    html, body {
      width: 100%;
      min-height: 100%;
      background: #ffffff;
    }
    body {
      overflow: auto;
      -webkit-overflow-scrolling: touch;
      padding: 12px 16px 24px;
      display: flex;
      justify-content: center;
      align-items: flex-start;
    }
    #recaptcha-root {
      display: inline-flex;
      justify-content: center;
      align-items: flex-start;
      min-width: ${kRecaptchaWidgetWidth.toInt()}px;
    }
  </style>
  <script>
    function post(type, extra) {
      var payload = Object.assign({ type: type }, extra || {});
      if (window.RecaptchaChannel && window.RecaptchaChannel.postMessage) {
        RecaptchaChannel.postMessage(JSON.stringify(payload));
      }
    }
    function onRecaptchaLoad() {
      post('loaded');
    }
    function onSuccess(token) {
      post('success', { token: token });
    }
    function onExpired() {
      post('expired');
    }
    function onError() {
      post('error');
    }
    function resetRecaptcha() {
      if (typeof grecaptcha !== 'undefined') {
        grecaptcha.reset();
      }
    }
  </script>
  <script src="https://www.google.com/recaptcha/api.js?hl=$hl&onload=onRecaptchaLoad" async defer></script>
</head>
<body>
  <div id="recaptcha-root">
    <div
      class="g-recaptcha"
      data-sitekey="$kRecaptchaSiteKey"
      data-callback="onSuccess"
      data-expired-callback="onExpired"
      data-error-callback="onError"
    ></div>
  </div>
</body>
</html>
''';
}

Uri get kRecaptchaHtmlBaseUrl => Uri.parse(kPublicWebBaseUrl);
