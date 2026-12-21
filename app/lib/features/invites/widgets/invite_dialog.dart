import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/state/submit_status.dart';
import '../../../core/widgets/form_error.dart';
import '../../care_recipients/data/care_recipient.dart';
import '../cubit/invite_cubit.dart';
import '../data/invites_repository.dart';

Future<void> showInviteDialog(
  BuildContext context,
  CareRecipient careRecipient,
) {
  final repository = context.read<InvitesRepository>();
  return showDialog<void>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => InviteCubit(repository)..create(careRecipient.id),
      child: _InviteDialog(careRecipient: careRecipient),
    ),
  );
}

class _InviteDialog extends StatelessWidget {
  const _InviteDialog({required this.careRecipient});

  final CareRecipient careRecipient;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InviteCubit, InviteState>(
      builder: (context, state) {
        return AlertDialog(
          title: const Text('Convidar para cuidar junto'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: switch (state.status) {
              SubmitStatus.idle || SubmitStatus.submitting => const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              ),
              SubmitStatus.failure => FormError(
                state.errorMessage ?? 'Não foi possível criar o convite.',
              ),
              SubmitStatus.success => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mande este link para quem vai cuidar de '
                    '${careRecipient.name} com você. Ele vale por 7 dias e só '
                    'pode ser usado uma vez.',
                  ),
                  const SizedBox(height: 16),
                  SelectableText(
                    state.link!,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Fechar'),
            ),
            if (state.status == SubmitStatus.success)
              FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: state.link!));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Link copiado.')),
                  );
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copiar link'),
              ),
          ],
        );
      },
    );
  }
}
