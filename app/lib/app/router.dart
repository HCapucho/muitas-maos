import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/routing/page_transitions.dart';
import '../core/routing/stream_listenable.dart';
import '../core/widgets/empty_state.dart';
import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/pages/email_link_page.dart';
import '../features/auth/pages/forgot_password_page.dart';
import '../features/auth/pages/new_password_page.dart';
import '../features/auth/pages/sign_in_page.dart';
import '../features/auth/pages/sign_up_page.dart';
import '../features/appointments/pages/appointment_form_page.dart';
import '../features/appointments/pages/appointments_page.dart';
import '../features/care_recipients/pages/care_recipient_page.dart';
import '../features/care_recipients/pages/care_recipient_scope.dart';
import '../features/care_recipients/pages/care_recipients_page.dart';
import '../features/care_recipients/pages/create_care_recipient_page.dart';
import '../features/care_recipients/pages/edit_care_recipient_page.dart';
import '../features/history/pages/history_page.dart';
import '../features/invites/pages/accept_invite_page.dart';
import '../features/medications/pages/medication_form_page.dart';
import '../features/medications/pages/medication_page.dart';
import '../features/medications/pages/medications_page.dart';
import '../features/medications/pages/pillbox_page.dart';
import '../features/medications/pages/stock_batch_pages.dart';
import '../features/prescriptions/pages/prescription_form_page.dart';
import '../features/prescriptions/pages/prescriptions_page.dart';

/// Pages open to people who are not logged in.
const _publicPaths = {'/entrar', '/criar-conta', '/esqueci-a-senha'};

/// Where to send the user for the current login status. Null keeps the page.
String? authRedirect(AuthStatus status, Uri uri) {
  final isPublic = _publicPaths.contains(uri.path);
  // E-mail links work logged in or not (e.g. when changing the e-mail).
  final isEmailLink = uri.path == '/confirmar';

  switch (status) {
    case AuthStatus.passwordRecovery:
      return uri.path == '/nova-senha' ? null : '/nova-senha';

    case AuthStatus.unauthenticated:
      if (isPublic || isEmailLink) return null;
      final from = uri.toString();
      return from == '/'
          ? '/entrar'
          : Uri(path: '/entrar', queryParameters: {'de': from}).toString();

    case AuthStatus.authenticated:
      if (!isPublic) return null;
      final from = uri.queryParameters['de'];
      final isSafe =
          from != null && from.startsWith('/') && !from.startsWith('//');
      return isSafe ? from : '/';
  }
}

GoRouter createRouter(AuthCubit authCubit) => GoRouter(
  refreshListenable: StreamListenable(authCubit.stream),
  redirect: (context, state) => authRedirect(authCubit.state.status, state.uri),
  errorBuilder: (context, state) => const _NotFoundPage(),
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (_, state) =>
          fadeRisePage(state, const CareRecipientsPage()),
    ),
    GoRoute(
      path: '/entrar',
      pageBuilder: (_, state) => fadeRisePage(
        state,
        SignInPage(from: state.uri.queryParameters['de']),
      ),
    ),
    GoRoute(
      path: '/criar-conta',
      pageBuilder: (_, state) => fadeRisePage(
        state,
        SignUpPage(from: state.uri.queryParameters['de']),
      ),
    ),
    GoRoute(
      path: '/esqueci-a-senha',
      pageBuilder: (_, state) =>
          fadeRisePage(state, const ForgotPasswordPage()),
    ),
    GoRoute(
      path: '/confirmar',
      pageBuilder: (_, state) {
        final query = state.uri.queryParameters;
        return fadeRisePage(
          state,
          EmailLinkPage(
            type: EmailLinkType.fromCode(query['type']),
            tokenHash: query['token_hash'],
            returnTo: query['voltar'],
          ),
        );
      },
    ),
    GoRoute(
      path: '/nova-senha',
      pageBuilder: (_, state) => fadeRisePage(state, const NewPasswordPage()),
    ),
    GoRoute(
      path: '/pessoas/nova',
      pageBuilder: (_, state) =>
          fadeRisePage(state, const CreateCareRecipientPage()),
    ),
    ShellRoute(
      // One scope per person: going to another person starts fresh.
      builder: (context, state, child) {
        final id = state.pathParameters['id']!;
        return CareRecipientScope(key: ValueKey(id), id: id, child: child);
      },
      routes: [
        GoRoute(
          path: '/pessoas/:id',
          pageBuilder: (_, state) =>
              fadeRisePage(state, const CareRecipientPage()),
          routes: [
            GoRoute(
              path: 'editar',
              pageBuilder: (_, state) =>
                  fadeRisePage(state, const EditCareRecipientPage()),
            ),
            GoRoute(
              path: 'medicamentos',
              pageBuilder: (_, state) =>
                  fadeRisePage(state, const MedicationsPage()),
              routes: [
                GoRoute(
                  path: 'novo',
                  pageBuilder: (_, state) =>
                      fadeRisePage(state, const MedicationFormPage()),
                ),
                GoRoute(
                  path: 'comprei',
                  pageBuilder: (_, state) =>
                      fadeRisePage(state, const BatchPurchasePage()),
                ),
                GoRoute(
                  path: 'contei',
                  pageBuilder: (_, state) =>
                      fadeRisePage(state, const BatchCountPage()),
                ),
                GoRoute(
                  path: ':medicamentoId',
                  pageBuilder: (_, state) => fadeRisePage(
                    state,
                    MedicationPage(id: state.pathParameters['medicamentoId']!),
                  ),
                  routes: [
                    GoRoute(
                      path: 'editar',
                      pageBuilder: (_, state) => fadeRisePage(
                        state,
                        MedicationFormPage(
                          medicationId: state.pathParameters['medicamentoId'],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            GoRoute(
              path: 'caixinha',
              pageBuilder: (_, state) =>
                  fadeRisePage(state, const PillboxPage()),
            ),
            GoRoute(
              path: 'consultas',
              pageBuilder: (_, state) =>
                  fadeRisePage(state, const AppointmentsPage()),
              routes: [
                GoRoute(
                  path: 'nova',
                  pageBuilder: (_, state) =>
                      fadeRisePage(state, const AppointmentFormPage()),
                ),
                GoRoute(
                  path: ':consultaId',
                  pageBuilder: (_, state) => fadeRisePage(
                    state,
                    AppointmentFormPage(
                      appointmentId: state.pathParameters['consultaId'],
                    ),
                  ),
                ),
              ],
            ),
            GoRoute(
              path: 'receitas',
              pageBuilder: (_, state) =>
                  fadeRisePage(state, const PrescriptionsPage()),
              routes: [
                GoRoute(
                  path: 'nova',
                  pageBuilder: (_, state) =>
                      fadeRisePage(state, const PrescriptionFormPage()),
                ),
                GoRoute(
                  path: ':receitaId',
                  pageBuilder: (_, state) => fadeRisePage(
                    state,
                    PrescriptionFormPage(
                      prescriptionId: state.pathParameters['receitaId'],
                    ),
                  ),
                ),
              ],
            ),
            GoRoute(
              path: 'historico',
              pageBuilder: (_, state) =>
                  fadeRisePage(state, const HistoryPage()),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/convite/:code',
      pageBuilder: (_, state) => fadeRisePage(
        state,
        AcceptInvitePage(code: state.pathParameters['code']!),
      ),
    ),
  ],
);

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: EmptyState(
        title: 'Página não encontrada',
        message: 'O endereço pode estar errado ou o link expirou.',
        action: 'Ir para o início',
        onAction: () => context.go('/'),
      ),
    );
  }
}
