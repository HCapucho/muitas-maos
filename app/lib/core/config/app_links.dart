import 'package:flutter/foundation.dart';

abstract final class AppLinks {
  static const siteUrl = 'https://muitasmaos.pages.dev';

  /// Where the mobile app receives login links (see AndroidManifest and Info.plist).
  static const mobileCallback = 'br.com.muitasmaos.app://login-callback';

  /// Base address for links people share, like invites.
  static String get origin => kIsWeb ? Uri.base.origin : siteUrl;
}
