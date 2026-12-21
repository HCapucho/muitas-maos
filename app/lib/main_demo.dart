import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'demo/demo_repositories.dart';

/// The app with sample data and no Supabase, to review screens and design.
/// Run: fvm flutter run -t lib/main_demo.dart
void main() {
  usePathUrlStrategy();
  Intl.defaultLocale = 'pt_BR';
  runApp(
    MuitasMaosApp(
      authRepository: DemoAuthRepository(),
      careRecipientsRepository: DemoCareRecipientsRepository(),
      invitesRepository: DemoInvitesRepository(),
    ),
  );
}
