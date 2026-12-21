import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/cubit/auth_cubit.dart';
import '../cubit/care_recipients_cubit.dart';
import '../data/care_recipient.dart';
import '../data/care_recipients_repository.dart';

/// Home after login: the people the user takes care of.
class CareRecipientsPage extends StatelessWidget {
  const CareRecipientsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          CareRecipientsCubit(context.read<CareRecipientsRepository>())..load(),
      child: const _CareRecipientsView(),
    );
  }
}

class _CareRecipientsView extends StatelessWidget {
  const _CareRecipientsView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CareRecipientsCubit, CareRecipientsState>(
      builder: (context, state) {
        final hasItems =
            state.status == LoadStatus.success && state.items.isNotEmpty;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Muitas Mãos'),
            actions: const [_AccountMenu()],
          ),
          floatingActionButton: hasItems
              ? FloatingActionButton.extended(
                  onPressed: () => context.go('/pessoas/nova'),
                  icon: const Icon(Icons.add),
                  label: const Text('Cadastrar pessoa'),
                )
              : null,
          body: switch (state.status) {
            LoadStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            LoadStatus.failure => _Message(
              text: state.errorMessage ?? 'Não foi possível carregar.',
              action: 'Tentar de novo',
              onAction: () => context.read<CareRecipientsCubit>().load(),
            ),
            LoadStatus.success when state.items.isEmpty => _Message(
              icon: Icons.volunteer_activism_outlined,
              text:
                  'Comece cadastrando quem você cuida: sua mãe, seu pai, '
                  'sua avó. Depois é só convidar quem cuida junto.',
              action: 'Cadastrar quem você cuida',
              onAction: () => context.go('/pessoas/nova'),
            ),
            LoadStatus.success => _CareRecipientList(items: state.items),
          },
        );
      },
    );
  }
}

class _CareRecipientList extends StatelessWidget {
  const _CareRecipientList({required this.items});

  final List<CareRecipient> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
              child: Text('Quem você cuida', style: theme.textTheme.titleLarge),
            ),
            for (final item in items)
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(item.name.characters.first.toUpperCase()),
                  ),
                  title: Text(item.name),
                  subtitle: item.notes == null ? null : Text(item.notes!),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/pessoas/${item.id}'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu();

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthCubit cubit) => cubit.state.user);
    return PopupMenuButton<void>(
      tooltip: 'Conta',
      icon: const Icon(Icons.account_circle_outlined),
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Text(user == null ? '' : '${user.name}\n${user.email}'),
        ),
        PopupMenuItem(
          onTap: () => context.read<AuthCubit>().signOut(),
          child: const Text('Sair'),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    this.icon,
    required this.text,
    required this.action,
    required this.onAction,
  });

  final IconData? icon;
  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 56, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
              ],
              Text(
                text,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: onAction, child: Text(action)),
            ],
          ),
        ),
      ),
    );
  }
}
