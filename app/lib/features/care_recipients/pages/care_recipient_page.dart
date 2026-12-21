import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/page_bar.dart';
import '../../../core/widgets/person_figure.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../invites/widgets/invite_sheet.dart';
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
          body: SafeArea(
            child: Column(
              children: [
                PageBar(
                  children: [PageBackButton(onPressed: () => context.go('/'))],
                ),
                Expanded(
                  child: switch (state.status) {
                    LoadStatus.loading => const _Loading(),
                    LoadStatus.failure => EmptyState(
                      title: 'Não foi possível abrir',
                      message: state.errorMessage ?? 'Verifique sua conexão.',
                      action: 'Tentar de novo',
                      onAction: () => context.read<CareRecipientCubit>().load(),
                    ),
                    LoadStatus.success => _Details(
                      careRecipient: state.careRecipient!,
                      caregivers: state.caregivers,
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

class _Details extends StatelessWidget {
  const _Details({required this.careRecipient, required this.caregivers});

  final CareRecipient careRecipient;
  final List<Caregiver> caregivers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myId = context.select((AuthCubit cubit) => cubit.state.user?.id);
    final animate = !reduceMotion(context);

    final sections = <Widget>[
      // Header
      Row(
        children: [
          PersonFigure(seed: careRecipient.id, size: 76),
          const SizedBox(width: 18),
          Expanded(
            child: Text(
              careRecipient.name,
              style: theme.textTheme.headlineMedium,
            ),
          ),
        ],
      ),
      if (careRecipient.notes != null)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.sand,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded, color: AppColors.orange),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  careRecipient.notes!,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ],
          ),
        ),

      // Caregivers
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Quem cuida', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final (index, caregiver) in caregivers.indexed)
                    ListTile(
                      leading: PersonFigure(
                        seed: caregiver.userId,
                        size: 40,
                        color:
                            AppColors.people[index % AppColors.people.length],
                      ),
                      title: Text(
                        caregiver.userId == myId
                            ? '${caregiver.name} (você)'
                            : caregiver.name,
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: caregiver.isAdmin
                          ? Text('Administra', style: theme.textTheme.bodySmall)
                          : null,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),

      _InviteCard(onInvite: () => showInviteSheet(context, careRecipient)),

      // Next features
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Em breve', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          const _ComingSoonGrid(),
        ],
      ),
    ];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: contentMaxWidth),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          itemCount: sections.length,
          separatorBuilder: (_, _) => const SizedBox(height: 24),
          itemBuilder: (context, index) => animate
              ? sections[index]
                    .animate(delay: (70 * index).ms)
                    .fadeIn(duration: 300.ms)
                    .slideY(begin: 0.06, curve: Curves.easeOutCubic)
              : sections[index],
        ),
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.onInvite});

  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.volunteer_activism_rounded,
            color: AppColors.peach,
            size: 32,
          ),
          const SizedBox(height: 12),
          Text(
            'Chame quem cuida junto',
            style: theme.textTheme.titleLarge?.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Mande um link para irmãos, netos ou quem ajuda no dia a dia.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.teal,
            ),
            onPressed: onInvite,
            icon: const Icon(Icons.link_rounded),
            label: const Text('Criar link de convite'),
          ),
        ],
      ),
    );
  }
}

class _ComingSoonGrid extends StatelessWidget {
  const _ComingSoonGrid();

  static const _items = [
    (Icons.medication_rounded, 'Medicamentos'),
    (Icons.calendar_view_week_rounded, 'Caixinha da semana'),
    (Icons.description_rounded, 'Receitas'),
    (Icons.event_rounded, 'Consultas e exames'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      mainAxisExtent: 96,
      children: [
        for (final (icon, label) in _items)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.line, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: AppColors.inkSoft),
                Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: contentMaxWidth),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          physics: const NeverScrollableScrollPhysics(),
          children: const [
            Row(
              children: [
                SkeletonBox(width: 76, height: 76, radius: 24),
                SizedBox(width: 18),
                SkeletonBox(width: 180, height: 30),
              ],
            ),
            SizedBox(height: 28),
            SkeletonBox(height: 64, radius: AppRadius.card),
            SizedBox(height: 24),
            SkeletonBox(width: 140, height: 24),
            SizedBox(height: 12),
            SkeletonBox(height: 120, radius: AppRadius.card),
          ],
        ),
      ),
    );
  }
}
