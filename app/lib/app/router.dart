import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/routing/stream_listenable.dart';
import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/pages/forgot_password_page.dart';
import '../features/auth/pages/new_password_page.dart';
import '../features/auth/pages/sign_in_page.dart';
import '../features/auth/pages/sign_up_page.dart';
import '../features/care_recipients/pages/care_recipient_page.dart';
import '../features/care_recipients/pages/care_recipients_page.dart';
import '../features/care_recipients/pages/create_care_recipient_page.dart';
import '../features/invites/pages/accept_invite_page.dart';

/// Pages open to people who are not logged in.
const _publicPaths = {'/entrar', '/criar-conta', '/esqueci-a-senha'};

/// Where to send the user for the current login status. Null keeps the page.
String? authRedirect(AuthStatus status, Uri uri) {
  final isPublic = _publicPaths.contains(uri.path);

  switch (status) {
    case AuthStatus.passwordRecovery:
      return uri.path == '/nova-senha' ? null : '/nova-senha';

    case AuthStatus.unauthenticated:
      if (isPublic) return null;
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
    GoRoute(path: '/', builder: (_, _) => const CareRecipientsPage()),
    GoRoute(
      path: '/entrar',
      builder: (_, state) => SignInPage(from: state.uri.queryParameters['de']),
    ),
    GoRoute(
      path: '/criar-conta',
      builder: (_, state) => SignUpPage(from: state.uri.queryParameters['de']),
    ),
    GoRoute(
      path: '/esqueci-a-senha',
      builder: (_, _) => const ForgotPasswordPage(),
    ),
    GoRoute(path: '/nova-senha', builder: (_, _) => const NewPasswordPage()),
    GoRoute(
      path: '/pessoas/nova',
      builder: (_, _) => const CreateCareRecipientPage(),
    ),
    GoRoute(
      path: '/pessoas/:id',
      builder: (_, state) => CareRecipientPage(id: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/convite/:code',
      builder: (_, state) =>
          AcceptInvitePage(code: state.pathParameters['code']!),
    ),
  ],
);

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Página não encontrada.'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/'),
              child: const Text('Ir para o início'),
            ),
          ],
        ),
      ),
    );
  }
}
