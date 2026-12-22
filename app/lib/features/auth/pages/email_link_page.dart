import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/state/submit_status.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/submit_button.dart';
import '../cubit/auth_form_cubit.dart';
import '../data/auth_repository.dart';
import '../widgets/auth_scaffold.dart';

/// Page of the app to open after an e-mail link. Only the path is used, so
/// the link can't send anyone to another site.
String emailLinkDestination(String? url) {
  final uri = url == null ? null : Uri.tryParse(url);
  if (uri == null || !uri.isScheme('https') && !uri.isScheme('http')) {
    return '/';
  }
  final path = uri.path;
  if (!path.startsWith('/') || path.startsWith('//')) return '/';
  return path == '/nova-senha' || path == '/confirmar' ? '/' : path;
}

/// Opened by the links in our e-mails. Waits for a tap because some e-mail
/// services open links by themselves, which would use up the link.
class EmailLinkPage extends StatelessWidget {
  const EmailLinkPage({
    super.key,
    required this.type,
    required this.tokenHash,
    this.returnTo,
  });

  final EmailLinkType? type;
  final String? tokenHash;
  final String? returnTo;

  @override
  Widget build(BuildContext context) {
    final type = this.type;
    final tokenHash = this.tokenHash;
    if (type == null || tokenHash == null || tokenHash.isEmpty) {
      return AuthScaffold(
        title: 'Link incompleto',
        subtitle: 'Abra o link do e-mail de novo ou copie o endereço inteiro.',
        child: OutlinedButton(
          onPressed: () => context.go('/entrar'),
          child: const Text('Ir para entrar'),
        ),
      );
    }

    final (title, subtitle, button) = switch (type) {
      EmailLinkType.confirm => (
        'Tudo pronto',
        'Falta só um toque para entrar no Muitas Mãos.',
        'Confirmar e entrar',
      ),
      EmailLinkType.recovery => (
        'Nova senha',
        'Continue para escolher sua nova senha.',
        'Continuar',
      ),
      EmailLinkType.invite => (
        'Aceitar convite',
        'Continue para criar sua senha e começar.',
        'Aceitar convite',
      ),
      EmailLinkType.emailChange => (
        'Trocar e-mail',
        'Confirme a troca de e-mail da sua conta.',
        'Confirmar troca',
      ),
    };

    return BlocProvider(
      create: (context) => AuthFormCubit(context.read<AuthRepository>()),
      child: BlocConsumer<AuthFormCubit, AuthFormState>(
        listenWhen: (_, state) => state.status == SubmitStatus.success,
        listener: (context, state) {
          // In recovery the router opens the new password page by itself.
          if (state.needsEmailConfirmation || type == EmailLinkType.recovery) {
            return;
          }
          context.go(
            type == EmailLinkType.invite
                ? '/nova-senha'
                : emailLinkDestination(returnTo),
          );
        },
        builder: (context, state) {
          if (state.status == SubmitStatus.success &&
              state.needsEmailConfirmation) {
            return AuthScaffold(
              title: 'Falta o outro e-mail',
              subtitle:
                  'Este endereço está confirmado. Agora abra o link que '
                  'enviamos para o outro.',
              child: OutlinedButton(
                onPressed: () => context.go('/'),
                child: const Text('Ir para o início'),
              ),
            );
          }
          return AuthScaffold(
            title: title,
            subtitle: subtitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.errorMessage != null) ...[
                  FormError(state.errorMessage!),
                  const SizedBox(height: 16),
                ],
                SubmitButton(
                  label: button,
                  isLoading: state.isSubmitting,
                  onPressed: () => context.read<AuthFormCubit>().useEmailLink(
                    type,
                    tokenHash,
                  ),
                ),
                if (state.status == SubmitStatus.failure) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.go(
                      type == EmailLinkType.recovery
                          ? '/esqueci-a-senha'
                          : '/entrar',
                    ),
                    child: Text(
                      type == EmailLinkType.recovery
                          ? 'Pedir outro link'
                          : 'Ir para entrar',
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
