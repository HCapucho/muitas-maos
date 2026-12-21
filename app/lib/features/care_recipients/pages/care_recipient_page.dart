import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/person_figure.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/tag.dart';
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
        final careRecipient = state.careRecipient;
        final loaded = state.status == LoadStatus.success;
        return HeaderPage(
          leading: HeaderBackButton(onPressed: () => context.go('/')),
          title: careRecipient?.name,
          heroHeight: 100,
          hero: loaded
              ? _Hero(careRecipient: careRecipient!)
              : const _HeroLoading(),
          slivers: switch (state.status) {
            LoadStatus.loading => const [_Loading()],
            LoadStatus.failure => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  title: 'Não foi possível abrir',
                  message: state.errorMessage ?? 'Verifique sua conexão.',
                  action: 'Tentar de novo',
                  onAction: () => context.read<CareRecipientCubit>().load(),
                ),
              ),
            ],
            LoadStatus.success => [
              _Details(
                careRecipient: careRecipient!,
                caregivers: state.caregivers,
              ),
            ],
          },
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.careRecipient});

  final CareRecipient careRecipient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          PersonFigure(seed: careRecipient.id, size: 72),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  careRecipient.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.cream,
                  ),
                ),
                const SizedBox(height: 8),
                Tag.onDark(
                  careRecipient.isAdmin
                      ? 'Você administra'
                      : 'Você cuida junto',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroLoading extends StatelessWidget {
  const _HeroLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SkeletonBox.onDark(width: 72, height: 72, radius: 23),
          SizedBox(width: 16),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox.onDark(width: 170, height: 28),
              SizedBox(height: 10),
              SkeletonBox.onDark(width: 110, height: 22, radius: 11),
            ],
          ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.careRecipient, required this.caregivers});

  final CareRecipient careRecipient;
  final List<Caregiver> caregivers;

  @override
  Widget build(BuildContext context) {
    final animate = !reduceMotion(context);
    void invite() => showInviteSheet(context, careRecipient);

    final sections = <Widget>[
      if (careRecipient.notes != null) _Notes(careRecipient.notes!),
      if (caregivers.length <= 1) _InviteCard(onInvite: invite),
      _Caregivers(caregivers: caregivers, onInvite: invite),
      const _ComingSoon(),
    ];

    return SliverContent(
      sliver: SliverList.separated(
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 28),
        itemBuilder: (context, index) => animate
            ? sections[index]
                  .animate(delay: (80 * index).ms)
                  .fadeIn(duration: 320.ms)
                  .slideY(begin: 0.06, curve: Curves.easeOutCubic)
            : sections[index],
      ),
    );
  }
}

class _Notes extends StatelessWidget {
  const _Notes(this.notes);

  final String notes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.sticky_note_2_rounded,
              size: 20,
              color: AppColors.orange,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Observações', style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(notes, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Caregivers extends StatelessWidget {
  const _Caregivers({required this.caregivers, required this.onInvite});

  final List<Caregiver> caregivers;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myId = context.select((AuthCubit cubit) => cubit.state.user?.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle('Quem cuida', count: caregivers.length),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            children: [
              for (final (index, caregiver) in caregivers.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      PersonFigure(
                        seed: caregiver.userId,
                        size: 44,
                        circle: true,
                        color:
                            AppColors.people[index % AppColors.people.length],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              caregiver.name,
                              style: theme.textTheme.titleSmall,
                            ),
                            if (caregiver.isAdmin)
                              Text(
                                'Administra',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.inkSoft,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (caregiver.userId == myId)
                        const Tag('você', color: AppColors.orange),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              // Alone: the invite card above already does this.
              if (caregivers.length > 1) ...[
                const Divider(),
                InkWell(
                  onTap: onInvite,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.sand,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1_rounded,
                            color: AppColors.teal,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          'Chamar mais alguém',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppColors.teal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Shown while the user still takes care alone.
class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.onInvite});

  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: BoxDecoration(
        color: AppColors.peachSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandHands(width: 112),
          const SizedBox(height: 14),
          Text('Chame quem cuida junto', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Mande um link para irmãos, netos ou quem ajuda no dia a dia.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.orange,
              foregroundColor: AppColors.white,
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

class _ComingSoon extends StatelessWidget {
  const _ComingSoon();

  static const _items = [
    (Icons.medication_rounded, 'Medicamentos'),
    (Icons.calendar_view_week_rounded, 'Caixinha da semana'),
    (Icons.description_rounded, 'Receitas'),
    (Icons.event_rounded, 'Consultas e exames'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Em breve'),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 122,
          children: [
            for (final (icon, label) in _items)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.sand.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: AppColors.teal, size: 21),
                    ),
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
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const SliverContent(
      sliver: SliverList(
        delegate: SliverChildListDelegate.fixed([
          SkeletonBox(height: 72, radius: AppRadius.card),
          SizedBox(height: 28),
          SkeletonBox(width: 150, height: 26),
          SizedBox(height: 14),
          SkeletonBox(height: 190, radius: AppRadius.card),
        ]),
      ),
    );
  }
}
