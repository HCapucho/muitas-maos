import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/state/submit_cubit.dart';
import '../../../core/widgets/app_sheet.dart';
import '../data/auth_repository.dart';
import 'auth_scaffold.dart';

/// After signing up: the account waits for the link sent by e-mail.
class CheckEmail extends StatelessWidget {
  const CheckEmail({super.key, required this.email, this.from});

  final String email;
  final String? from;

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Confira seu e-mail',
      subtitle:
          'Enviamos um link para $email. Toque nele para confirmar e começar. '
          'Se não achar, olhe a caixa de spam.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton(
            onPressed: () => context.go(
              Uri(
                path: '/entrar',
                queryParameters: from == null ? null : {'de': from},
              ).toString(),
            ),
            child: const Text('Já confirmei, quero entrar'),
          ),
          const SizedBox(height: 8),
          ResendConfirmation(email: email, from: from),
        ],
      ),
    );
  }
}

/// Sends the confirmation link again.
class ResendConfirmation extends StatelessWidget {
  const ResendConfirmation({super.key, required this.email, this.from});

  final String email;
  final String? from;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: BlocBuilder<SubmitCubit, SubmitState>(
        builder: (context, state) => TextButton(
          onPressed: state.isSubmitting
              ? null
              : () async {
                  final repository = context.read<AuthRepository>();
                  final cubit = context.read<SubmitCubit>();
                  final ok = await cubit.run(
                    () => repository.resendConfirmation(email, from: from),
                  );
                  if (!context.mounted) return;
                  showMessage(
                    context,
                    ok
                        ? 'Enviamos o link de novo.'
                        : cubit.state.errorMessage ?? 'Tente de novo.',
                  );
                },
          child: Text(
            state.isSubmitting ? 'Enviando...' : 'Enviar o link de novo',
          ),
        ),
      ),
    );
  }
}
