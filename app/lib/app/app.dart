import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/appointments/data/appointments_repository.dart';
import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/care_recipients/data/care_recipients_repository.dart';
import '../features/history/data/history_repository.dart';
import '../features/invites/data/invites_repository.dart';
import '../features/medications/data/medications_repository.dart';
import '../features/prescriptions/data/prescriptions_repository.dart';
import 'router.dart';
import 'theme.dart';

class MuitasMaosApp extends StatefulWidget {
  const MuitasMaosApp({
    super.key,
    required this.authRepository,
    required this.careRecipientsRepository,
    required this.invitesRepository,
    required this.medicationsRepository,
    required this.appointmentsRepository,
    required this.prescriptionsRepository,
    required this.historyRepository,
  });

  final AuthRepository authRepository;
  final CareRecipientsRepository careRecipientsRepository;
  final InvitesRepository invitesRepository;
  final MedicationsRepository medicationsRepository;
  final AppointmentsRepository appointmentsRepository;
  final PrescriptionsRepository prescriptionsRepository;
  final HistoryRepository historyRepository;

  @override
  State<MuitasMaosApp> createState() => _MuitasMaosAppState();
}

class _MuitasMaosAppState extends State<MuitasMaosApp> {
  late final AuthCubit _authCubit = AuthCubit(widget.authRepository);
  late final GoRouter _router = createRouter(_authCubit);

  @override
  void dispose() {
    _router.dispose();
    _authCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Repositories are created in main.dart and reached with context.read<T>().
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: widget.authRepository),
        RepositoryProvider<CareRecipientsRepository>.value(
          value: widget.careRecipientsRepository,
        ),
        RepositoryProvider<InvitesRepository>.value(
          value: widget.invitesRepository,
        ),
        RepositoryProvider<MedicationsRepository>.value(
          value: widget.medicationsRepository,
        ),
        RepositoryProvider<AppointmentsRepository>.value(
          value: widget.appointmentsRepository,
        ),
        RepositoryProvider<PrescriptionsRepository>.value(
          value: widget.prescriptionsRepository,
        ),
        RepositoryProvider<HistoryRepository>.value(
          value: widget.historyRepository,
        ),
      ],
      child: BlocProvider.value(
        value: _authCubit,
        child: MaterialApp.router(
          title: 'Muitas Mãos',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: _router,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
        ),
      ),
    );
  }
}
