import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'demo/demo_care_data.dart';
import 'demo/demo_repositories.dart';

/// The app with sample data and no Supabase, to review screens and design.
/// Run: fvm flutter run -t lib/main_demo.dart
Future<void> main() async {
  usePathUrlStrategy();
  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');
  final care = DemoCareData();
  runApp(
    MuitasMaosApp(
      authRepository: DemoAuthRepository(),
      careRecipientsRepository: DemoCareRecipientsRepository(),
      invitesRepository: DemoInvitesRepository(),
      medicationsRepository: DemoMedicationsRepository(care),
      appointmentsRepository: DemoAppointmentsRepository(care),
      prescriptionsRepository: DemoPrescriptionsRepository(care),
      historyRepository: DemoHistoryRepository(care),
    ),
  );
}
