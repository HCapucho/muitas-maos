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
import '../cubit/appointments_cubit.dart';
import '../data/appointment.dart';
import '../widgets/appointment_card.dart';

class AppointmentsPage extends StatelessWidget {
  const AppointmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final circle = CareCircle.of(context);
    final state = context.watch<AppointmentsCubit>().state;
    final items = state.data ?? const <Appointment>[];
    final now = DateTime.now();
    final upcoming = items.where((item) => item.isUpcoming(now)).toList();
    final past = items.where((item) => !item.isUpcoming(now)).toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    void schedule() => context.go('${context.personPath}/consultas/nova');

    return HeaderPage(
      leading: HeaderBackButton(
        onPressed: () => context.go(context.personPath),
      ),
      title: 'Consultas e exames',
      heroHeight: 84,
      hero: SectionHero(
        title: 'Consultas e exames',
        context: circle.personName,
      ),
      floatingActionButton: items.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: schedule,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Agendar'),
            )
          : null,
      onRefresh: () => context.read<AppointmentsCubit>().load(quiet: true),
      slivers: switch (state.status) {
        LoadStatus.loading => [
          SliverContent(
            sliver: SliverList.list(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  const SkeletonBox(height: 130, radius: AppRadius.card),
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
              onAction: () => context.read<AppointmentsCubit>().load(),
            ),
          ),
        ],
        LoadStatus.success when items.isEmpty => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Nenhuma consulta ou exame',
              message:
                  'Agende e combine quem vai acompanhar. Todo mundo que cuida '
                  'vê a data.',
              action: 'Agendar',
              onAction: schedule,
            ),
          ),
        ],
        LoadStatus.success => [_List(upcoming: upcoming, past: past)],
      },
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.upcoming, required this.past});

  final List<Appointment> upcoming;
  final List<Appointment> past;

  @override
  Widget build(BuildContext context) {
    final animate = !reduceMotion(context);
    var index = 0;
    Widget card(Appointment appointment) {
      final widget = Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppointmentCard(appointment: appointment),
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
          SectionTitle('Próximos', count: upcoming.length),
          const SizedBox(height: 14),
          if (upcoming.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Nada agendado.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.inkSoft),
              ),
            ),
          for (final appointment in upcoming) card(appointment),
          if (past.isNotEmpty) ...[
            const SizedBox(height: 16),
            const SectionTitle('Anteriores'),
            const SizedBox(height: 14),
            for (final appointment in past.take(20)) card(appointment),
          ],
        ],
      ),
    );
  }
}
