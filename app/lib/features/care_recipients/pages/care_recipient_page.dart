import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/cubit/auth_cubit.dart';
import '../../invites/widgets/invite_dialog.dart';
import '../cubit/care_recipient_cubit.dart';
import '../cubit/care_recipients_cubit.dart' show LoadStatus;
import '../data/care_recipient.dart';
import '../data/care_recipients_repository.dart';

class CareRecipientPage extends StatelessWidget {
  const CareRecipientPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          CareRecipientCubit(context.read<CareRecipientsRepository>(), id)
            ..load(),
      child: const _CareRecipientView(),
    );
  }
}

class _CareRecipientView extends StatelessWidget {
  const _CareRecipientView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CareRecipientCubit, CareRecipientState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            leading: BackButton(onPressed: () => context.go('/')),
            title: Text(state.careRecipient?.name ?? ''),
          ),
          body: switch (state.status) {
            LoadStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            LoadStatus.failure => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  state.errorMessage ?? 'Não foi possível carregar.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            LoadStatus.success => _Details(
              careRecipient: state.careRecipient!,
              caregivers: state.caregivers,
            ),
          },
        );
      },
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.careRecipient, required this.caregivers});

  final CareRecipient careRecipient;
  final List<Caregiver> caregivers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myId = context.select((AuthCubit cubit) => cubit.state.user?.id);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (careRecipient.notes != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Observações'),
                  subtitle: Text(careRecipient.notes!),
                ),
              ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text('Quem cuida', style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final caregiver in caregivers)
                    ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(
                        caregiver.userId == myId
                            ? '${caregiver.name} (você)'
                            : caregiver.name,
                      ),
                      trailing: caregiver.isAdmin
                          ? const Chip(label: Text('Administrador'))
                          : null,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => showInviteDialog(context, careRecipient),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Convidar alguém para cuidar junto'),
            ),
            const SizedBox(height: 32),
            Text(
              'Em breve aqui: medicamentos, caixinha, receitas, consultas e '
              'exames.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
