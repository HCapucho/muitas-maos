import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/env.dart';
import 'features/appointments/data/supabase_appointments_repository.dart';
import 'features/auth/data/supabase_auth_repository.dart';
import 'features/care_recipients/data/supabase_care_recipients_repository.dart';
import 'features/history/data/supabase_history_repository.dart';
import 'features/invites/data/supabase_invites_repository.dart';
import 'features/medications/data/supabase_medications_repository.dart';
import 'features/prescriptions/data/supabase_prescriptions_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Clean URLs on the web (/convite/abc instead of /#/convite/abc).
  usePathUrlStrategy();
  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');

  Env.ensureLoaded();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );
  final client = Supabase.instance.client;

  // To move to another backend (e.g. a .NET API), swap these implementations.
  runApp(
    MuitasMaosApp(
      authRepository: SupabaseAuthRepository(client),
      careRecipientsRepository: SupabaseCareRecipientsRepository(client),
      invitesRepository: SupabaseInvitesRepository(client),
      medicationsRepository: SupabaseMedicationsRepository(client),
      appointmentsRepository: SupabaseAppointmentsRepository(client),
      prescriptionsRepository: SupabasePrescriptionsRepository(client),
      historyRepository: SupabaseHistoryRepository(client),
    ),
  );
}
