import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/state/submit_status.dart';
import '../cubit/accept_invite_cubit.dart';
import '../data/invites_repository.dart';

/// Opened from an invite link. The router only lets logged users in here.
class AcceptInvitePage extends StatelessWidget {
  const AcceptInvitePage({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          AcceptInviteCubit(context.read<InvitesRepository>())..accept(code),
      child: BlocConsumer<AcceptInviteCubit, AcceptInviteState>(
        listenWhen: (previous, current) =>
            current.status == SubmitStatus.success,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Convite aceito. Agora vocês cuidam juntos.'),
            ),
          );
          context.go('/pessoas/${state.careRecipientId}');
        },
        builder: (context, state) => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: state.status == SubmitStatus.failure
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          state.errorMessage ??
                              'Não foi possível aceitar o convite.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: () => context.go('/'),
                          child: const Text('Ir para o início'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        ),
      ),
    );
  }
}
