import 'package:web/web.dart' as web;

/// Opens `web/privacy.html` in a new tab, so the app stays where it is.
void openPrivacyWebPage() =>
    web.window.open('privacy.html', '_blank', 'noopener');
