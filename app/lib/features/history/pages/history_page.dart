import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/skeleton.dart';
import '../../care_recipients/cubit/care_recipient_cubit.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../../medications/cubit/medications_cubit.dart';
import '../cubit/history_cubit.dart';
import '../widgets/history_timeline.dart';

/// Everything people did for the person, newest first.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => HistoryCubit(
        context.read(),
        context.read<CareRecipientCubit>().careRecipientId,
      )..load(),
      child: const _HistoryView(),
    );
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView();

  @override
  Widget build(BuildContext context) {
    final circle = CareCircle.of(context);
    final state = context.watch<HistoryCubit>().state;
    final medications =
        context.watch<MedicationsCubit>().state.data?.medications ?? const [];
    final actions = state.data ?? const [];

    return HeaderPage(
      leading: HeaderBackButton(
        onPressed: () => context.go(context.personPath),
      ),
      title: 'Histórico',
      heroHeight: 84,
      hero: SectionHero(title: 'Histórico', context: circle.personName),
      onRefresh: () => context.read<HistoryCubit>().load(quiet: true),
      slivers: switch (state.status) {
        LoadStatus.loading => [
          SliverContent(
            sliver: SliverList.list(
              children: [
                for (var i = 0; i < 6; i++) ...[
                  const SkeletonBox(height: 44, radius: AppRadius.control),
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
              onAction: () => context.read<HistoryCubit>().load(),
            ),
          ),
        ],
        LoadStatus.success when actions.isEmpty => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Nada por aqui ainda',
              message:
                  'Compras, caixinhas, mudanças de dose e consultas aparecem '
                  'aqui, com quem fez.',
              action: 'Voltar',
              onAction: () => context.go(context.personPath),
            ),
          ),
        ],
        LoadStatus.success => [
          SliverContent(
            sliver: SliverList.list(
              children: historyTimeline(
                context,
                actions: actions,
                circle: circle,
                medications: medications,
              ),
            ),
          ),
        ],
      },
    );
  }
}
