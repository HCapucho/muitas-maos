import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/person_figure.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../auth/widgets/account_sheet.dart';
import '../cubit/care_recipients_cubit.dart';
import '../data/care_recipient.dart';
import '../data/care_recipients_repository.dart';
import '../widgets/care_status_line.dart';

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

class _CareRecipientsView extends StatefulWidget {
  const _CareRecipientsView();

  @override
  State<_CareRecipientsView> createState() => _CareRecipientsViewState();
}

class _CareRecipientsViewState extends State<_CareRecipientsView> {
  int _refreshes = 0;

  Future<void> _refresh() async {
    await context.read<CareRecipientsCubit>().load(quiet: true);
    if (mounted) setState(() => _refreshes++);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CareRecipientsCubit, CareRecipientsState>(
      builder: (context, state) {
        final hasItems =
            state.status == LoadStatus.success && state.items.isNotEmpty;
        return HeaderPage(
          leading: const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandBadge(size: 38),
                SizedBox(width: 10),
                BrandWordmark(height: 17, color: AppColors.cream),
              ],
            ),
          ),
          trailing: const Padding(
            padding: EdgeInsets.only(right: 8),
            child: AccountButton(),
          ),
          hero: const _Greeting(),
          heroHeight: 92,
          onRefresh: _refresh,
          floatingActionButton: hasItems
              ? FloatingActionButton.extended(
                  onPressed: () => context.go('/pessoas/nova'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Cadastrar pessoa'),
                )
              : null,
          slivers: switch (state.status) {
            LoadStatus.loading => const [_LoadingList()],
            LoadStatus.failure => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  title: 'Não foi possível carregar',
                  message: state.errorMessage ?? 'Verifique sua conexão.',
                  action: 'Tentar de novo',
                  onAction: () => context.read<CareRecipientsCubit>().load(),
                ),
              ),
            ],
            LoadStatus.success when state.items.isEmpty => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  title: 'Quem você vai cuidar?',
                  message:
                      'Cadastre a pessoa e depois chame quem divide o '
                      'cuidado com você.',
                  action: 'Cadastrar pessoa',
                  onAction: () => context.go('/pessoas/nova'),
                ),
              ),
            ],
            LoadStatus.success => [
              _CareRecipientList(items: state.items, refreshCount: _refreshes),
            ],
          },
        );
      },
    );
  }
}

/// "Bom dia, Hugo" and today's date, in the header.
class _Greeting extends StatelessWidget {
  const _Greeting();

  static String _hello(DateTime now) => switch (now.hour) {
    >= 5 && < 12 => 'Bom dia',
    >= 12 && < 18 => 'Boa tarde',
    _ => 'Boa noite',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.select((AuthCubit cubit) => cubit.state.user);
    final firstName = user?.name.split(' ').first;
    final now = DateTime.now();
    final date = DateFormat("EEEE, d 'de' MMMM").format(now);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          date[0].toUpperCase() + date.substring(1),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.cream.withValues(alpha: 0.78),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          firstName == null ? _hello(now) : '${_hello(now)}, $firstName',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.displaySmall?.copyWith(color: AppColors.cream),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _CareRecipientList extends StatelessWidget {
  const _CareRecipientList({required this.items, required this.refreshCount});

  final List<CareRecipient> items;
  final int refreshCount;

  @override
  Widget build(BuildContext context) {
    final animate = !reduceMotion(context);
    return SliverContent(
      bottom: 104,
      sliver: SliverList.list(
        children: [
          SectionTitle('Quem você cuida', count: items.length),
          const SizedBox(height: 14),
          for (final (index, item) in items.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: animate
                  ? _CareRecipientCard(item: item, refreshCount: refreshCount)
                        .animate(delay: (90 * index).ms)
                        .fadeIn(duration: 320.ms)
                        .slideY(begin: 0.1, curve: Curves.easeOutCubic)
                  : _CareRecipientCard(item: item, refreshCount: refreshCount),
            ),
        ],
      ),
    );
  }
}

class _CareRecipientCard extends StatelessWidget {
  const _CareRecipientCard({required this.item, required this.refreshCount});

  final CareRecipient item;

  /// Changes on pull to refresh, so the status line loads again.
  final int refreshCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = item.caregiverCount;
    return AppCard(
      onTap: () => context.go('/pessoas/${item.id}'),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 14),
            child: Row(
              children: [
                PersonFigure(seed: item.id, size: 58),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: theme.textTheme.titleLarge),
                      const SizedBox(height: 4),
                      CareStatusLine(
                        key: ValueKey('${item.id}-$refreshCount'),
                        careRecipientId: item.id,
                      ),
                      if (item.notes != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          item.notes!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.line),
              ],
            ),
          ),
          const Divider(indent: 16, endIndent: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Row(
              children: [
                PeopleStack(count: count, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    switch (count) {
                      1 => 'Só você cuida, por enquanto',
                      2 => 'Você e mais 1 pessoa',
                      _ => 'Você e mais ${count - 1} pessoas',
                    },
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.inkSoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return SliverContent(
      sliver: SliverList.list(
        children: [
          const SkeletonBox(width: 190, height: 26),
          const SizedBox(height: 16),
          for (var i = 0; i < 2; i++) ...[
            const SkeletonBox(height: 136, radius: AppRadius.card),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}
