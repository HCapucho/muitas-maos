import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/page_bar.dart';
import '../../../core/widgets/person_figure.dart';
import '../../../core/widgets/skeleton.dart';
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
          floatingActionButton: hasItems
              ? FloatingActionButton.extended(
                  onPressed: () => context.go('/pessoas/nova'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Cadastrar pessoa'),
                )
              : null,
          body: SafeArea(
            child: Column(
              children: [
                const _TopBar(),
                Expanded(
                  child: switch (state.status) {
                    LoadStatus.loading => const _LoadingList(),
                    LoadStatus.failure => EmptyState(
                      title: 'Não foi possível carregar',
                      message: state.errorMessage ?? 'Verifique sua conexão.',
                      action: 'Tentar de novo',
                      onAction: () =>
                          context.read<CareRecipientsCubit>().load(),
                    ),
                    LoadStatus.success when state.items.isEmpty => EmptyState(
                      title: 'Quem você vai cuidar?',
                      message:
                          'Cadastre a pessoa e depois chame quem divide o '
                          'cuidado com você.',
                      action: 'Cadastrar pessoa',
                      onAction: () => context.go('/pessoas/nova'),
                    ),
                    LoadStatus.success => _CareRecipientList(
                      items: state.items,
                    ),
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return const PageBar(
      children: [
        SizedBox(width: 12),
        BrandMark(height: 34),
        SizedBox(width: 10),
        BrandWordmark(height: 18),
        Spacer(),
        _AccountMenu(),
      ],
    );
  }
}

class _CareRecipientList extends StatelessWidget {
  const _CareRecipientList({required this.items});

  final List<CareRecipient> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.select((AuthCubit cubit) => cubit.state.user);
    final firstName = user?.name.split(' ').first;
    final animate = !reduceMotion(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: contentMaxWidth),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
          children: [
            Text(
              firstName == null ? 'Olá' : 'Olá, $firstName',
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              items.length == 1
                  ? 'Você cuida de 1 pessoa.'
                  : 'Você cuida de ${items.length} pessoas.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            for (final (index, item) in items.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: animate
                    ? _CareRecipientCard(item: item)
                          .animate(delay: (80 * index).ms)
                          .fadeIn(duration: 300.ms)
                          .slideY(begin: 0.08, curve: Curves.easeOutCubic)
                    : _CareRecipientCard(item: item),
              ),
          ],
        ),
      ),
    );
  }
}

class _CareRecipientCard extends StatelessWidget {
  const _CareRecipientCard({required this.item});

  final CareRecipient item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/pessoas/${item.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              PersonFigure(seed: item.id, size: 56),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: theme.textTheme.titleMedium),
                    if (item.notes != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.notes!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      item.isAdmin ? 'Você administra' : 'Você cuida junto',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: PersonFigure.colorFor(item.id),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          physics: const NeverScrollableScrollPhysics(),
          children: [
            const SkeletonBox(width: 180, height: 32),
            const SizedBox(height: 10),
            const SkeletonBox(width: 220, height: 18),
            const SizedBox(height: 28),
            for (var i = 0; i < 3; i++) ...[
              const SkeletonBox(height: 92, radius: AppRadius.card),
              const SizedBox(height: 12),
            ],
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
    final theme = Theme.of(context);
    return PopupMenuButton<void>(
      tooltip: 'Sua conta',
      position: PopupMenuPosition.under,
      icon: PersonFigure(seed: user?.id ?? '', size: 40),
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user?.name ?? '', style: theme.textTheme.titleSmall),
              Text(user?.email ?? '', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          onTap: () => context.read<AuthCubit>().signOut(),
          child: const Row(
            children: [
              Icon(Icons.logout_rounded, size: 20),
              SizedBox(width: 12),
              Text('Sair'),
            ],
          ),
        ),
      ],
    );
  }
}
