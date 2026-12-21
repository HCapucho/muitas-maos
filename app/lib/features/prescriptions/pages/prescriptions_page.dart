import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../../medications/cubit/medications_cubit.dart';
import '../cubit/prescriptions_cubit.dart';
import '../data/prescription.dart';
import '../widgets/prescription_card.dart';

class PrescriptionsPage extends StatelessWidget {
  const PrescriptionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final circle = CareCircle.of(context);
    final state = context.watch<PrescriptionsCubit>().state;
    final medications =
        context.watch<MedicationsCubit>().state.data?.medications ?? const [];
    final items = state.data ?? const <Prescription>[];
    final animate = !reduceMotion(context);
    void add() => context.go('${context.personPath}/receitas/nova');

    return HeaderPage(
      leading: HeaderBackButton(
        onPressed: () => context.go(context.personPath),
      ),
      title: 'Receitas',
      heroHeight: 84,
      hero: SectionHero(title: 'Receitas', context: circle.personName),
      floatingActionButton: items.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: add,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Cadastrar'),
            )
          : null,
      onRefresh: () => context.read<PrescriptionsCubit>().load(quiet: true),
      slivers: switch (state.status) {
        LoadStatus.loading => [
          SliverContent(
            sliver: SliverList.list(
              children: [
                for (var i = 0; i < 2; i++) ...[
                  const SkeletonBox(height: 110, radius: AppRadius.card),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
        LoadStatus.failure => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Não foi possível carregar',
              message: state.errorMessage ?? 'Verifique sua conexão.',
              action: 'Tentar de novo',
              onAction: () => context.read<PrescriptionsCubit>().load(),
            ),
          ),
        ],
        LoadStatus.success when items.isEmpty => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Nenhuma receita',
              message:
                  'Cadastre as receitas com a validade. O app avisa quando '
                  'estiver perto de vencer.',
              action: 'Cadastrar receita',
              onAction: add,
            ),
          ),
        ],
        LoadStatus.success => [
          SliverContent(
            bottom: 104,
            sliver: SliverList.list(
              children: [
                SectionTitle('Receitas', count: items.length),
                const SizedBox(height: 14),
                for (final (index, prescription) in items.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: animate
                        ? PrescriptionCard(
                                prescription: prescription,
                                medications: medications,
                              )
                              .animate(delay: (50 * index).ms)
                              .fadeIn(duration: 280.ms)
                              .slideY(begin: 0.08, curve: Curves.easeOutCubic)
                        : PrescriptionCard(
                            prescription: prescription,
                            medications: medications,
                          ),
                  ),
              ],
            ),
          ),
        ],
      },
    );
  }
}
