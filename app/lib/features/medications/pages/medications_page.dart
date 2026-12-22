import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../cubit/medications_cubit.dart';
import '../data/medication.dart';
import '../widgets/medication_visuals.dart';

class MedicationsPage extends StatelessWidget {
  const MedicationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final circle = CareCircle.of(context);
    final state = context.watch<MedicationsCubit>().state;
    final snapshot = state.data;
    final hasItems = snapshot != null && snapshot.medications.isNotEmpty;

    return HeaderPage(
      leading: HeaderBackButton(
        onPressed: () => context.go(context.personPath),
      ),
      title: 'Medicamentos',
      heroHeight: 84,
      hero: SectionHero(title: 'Medicamentos', context: circle.personName),
      floatingActionButton: hasItems
          ? FloatingActionButton.extended(
              onPressed: () =>
                  context.go('${context.personPath}/medicamentos/novo'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Cadastrar'),
            )
          : null,
      onRefresh: () => context.read<MedicationsCubit>().load(quiet: true),
      slivers: switch (state.status) {
        LoadStatus.loading => const [_Loading()],
        LoadStatus.failure => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Não foi possível carregar',
              message: state.errorMessage ?? 'Verifique sua conexão.',
              action: 'Tentar de novo',
              onAction: () => context.read<MedicationsCubit>().load(),
            ),
          ),
        ],
        LoadStatus.success when !hasItems => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Nenhum medicamento ainda',
              message:
                  'Cadastre o que ${circle.personName} toma. Dá para buscar '
                  'pelo nome ou pelo código de barras da caixa.',
              action: 'Cadastrar medicamento',
              onAction: () =>
                  context.go('${context.personPath}/medicamentos/novo'),
            ),
          ),
        ],
        LoadStatus.success => [_List(snapshot: snapshot!)],
      },
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.snapshot});

  final MedicationsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final active = snapshot.active;
    final suspended = snapshot.suspended;
    final animate = !reduceMotion(context);
    var index = 0;

    Widget card(Medication medication) {
      final widget = Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: MedicationCard(snapshot: snapshot, medication: medication),
      );
      if (!animate) return widget;
      return widget
          .animate(delay: (50 * index++).ms)
          .fadeIn(duration: 280.ms)
          .slideY(begin: 0.08, curve: Curves.easeOutCubic);
    }

    return SliverContent(
      bottom: 104,
      sliver: SliverList.list(
        children: [
          SectionTitle('Em uso', count: active.length),
          const SizedBox(height: 14),
          // Several at once; one by one is on each medication's page.
          if (active.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.orange,
                    ),
                    onPressed: () => context.go(
                      '${context.personPath}/medicamentos/comprei',
                    ),
                    icon: const Icon(Icons.shopping_bag_rounded),
                    label: const Text('Comprei'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        context.go('${context.personPath}/medicamentos/contei'),
                    icon: const Icon(Icons.inventory_2_rounded),
                    label: const Text('Contei'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (active.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Nenhum medicamento em uso.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.inkSoft),
              ),
            ),
          for (final medication in active) card(medication),
          if (suspended.isNotEmpty) ...[
            const SizedBox(height: 16),
            SectionTitle('Suspensos', count: suspended.length),
            const SizedBox(height: 14),
            for (final medication in suspended) card(medication),
          ],
        ],
      ),
    );
  }
}

class MedicationCard extends StatelessWidget {
  const MedicationCard({
    super.key,
    required this.snapshot,
    required this.medication,
  });

  final MedicationsSnapshot snapshot;
  final Medication medication;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = !medication.active;
    return Opacity(
      opacity: muted ? 0.7 : 1,
      child: AppCard(
        onTap: () =>
            context.go('${context.personPath}/medicamentos/${medication.id}'),
        child: Row(
          children: [
            MedicationIcon(medication),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: medication.name,
                      children: [
                        if (medication.strength != null)
                          TextSpan(
                            text: '  ${medication.strength}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.inkSoft,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    muted ? 'Suspenso' : doseSummary(medication),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.inkSoft,
                    ),
                  ),
                  if (!muted) ...[
                    const SizedBox(height: 8),
                    StockTag(snapshot: snapshot, medication: medication),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.line),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return SliverContent(
      sliver: SliverList.list(
        children: [
          const SkeletonBox(width: 140, height: 26),
          const SizedBox(height: 14),
          for (var i = 0; i < 4; i++) ...[
            const SkeletonBox(height: 96, radius: AppRadius.card),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
