import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/format/format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/skeleton.dart';
import '../../appointments/cubit/appointments_cubit.dart';
import '../../appointments/data/appointment.dart';
import '../../appointments/widgets/appointment_card.dart';
import '../../medications/cubit/medications_cubit.dart';
import '../../medications/pages/pillbox_page.dart';
import '../../medications/widgets/medication_visuals.dart';
import '../../prescriptions/cubit/prescriptions_cubit.dart';
import '../../prescriptions/data/prescription.dart';
import '../../prescriptions/widgets/prescription_card.dart';
import 'care_recipient_scope.dart';

/// What needs someone now: the pillbox, medications running out, the next
/// appointment and prescriptions about to expire.
class CareAttention extends StatelessWidget {
  const CareAttention({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final medications = context.watch<MedicationsCubit>().state;
    final appointments = context.watch<AppointmentsCubit>().state;
    final prescriptions = context.watch<PrescriptionsCubit>().state;

    final snapshot = medications.data;
    if (snapshot == null) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkeletonBox(width: 120, height: 26),
          SizedBox(height: 14),
          SkeletonBox(height: 150, radius: AppRadius.card),
        ],
      );
    }

    final today = Format.today();
    final hasDoses = snapshot.active.any((m) => !m.asNeeded);
    final runningOut = [
      for (final medication in snapshot.active)
        if (stockStatus(snapshot, medication, today)
            case (:final days?, label: _, color: _) when days <= 7)
          medication,
    ];
    final now = DateTime.now();
    final next = (appointments.data ?? const <Appointment>[])
        .where((item) => item.isUpcoming(now))
        .toList();
    final expiring = [
      for (final prescription in prescriptions.data ?? const <Prescription>[])
        if (prescription.daysLeft(today) case final days? when days <= 15)
          prescription,
    ];

    final items = <Widget>[
      if (hasDoses)
        PillboxStatusCard(
          snapshot: snapshot,
          onTap: () => context.go('${context.personPath}/caixinha'),
        ),
      for (final medication in runningOut)
        _AlertRow(
          icon: Icons.medication_rounded,
          color: stockStatus(snapshot, medication, today).color,
          title: medication.fullName,
          subtitle: stockStatus(snapshot, medication, today).label,
          onTap: () =>
              context.go('${context.personPath}/medicamentos/${medication.id}'),
        ),
      if (next.isNotEmpty) AppointmentCard(appointment: next.first),
      for (final prescription in expiring)
        _AlertRow(
          icon: Icons.description_rounded,
          color: validityOf(prescription).color,
          title: prescription.doctor == null
              ? 'Receita'
              : 'Receita de ${prescription.doctor}',
          subtitle: validityOf(prescription).label,
          onTap: () =>
              context.go('${context.personPath}/receitas/${prescription.id}'),
        ),
    ];

    if (items.isEmpty) {
      return _FirstSteps(hasMedications: snapshot.medications.isNotEmpty);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Agora', style: theme.textTheme.titleLarge),
        const SizedBox(height: 14),
        for (final (index, item) in items.indexed) ...[
          if (index > 0) const SizedBox(height: 10),
          item,
        ],
      ],
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                color.withValues(alpha: 0.14),
                AppColors.white,
              ),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.line),
        ],
      ),
    );
  }
}

/// Shown while nothing is registered yet: where to start.
class _FirstSteps extends StatelessWidget {
  const _FirstSteps({required this.hasMedications});

  final bool hasMedications;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            hasMedications ? 'Tudo em dia' : 'Por onde começar',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            hasMedications
                ? 'Nenhum medicamento acabando, nada vencendo e nenhuma '
                      'consulta marcada.'
                : 'Cadastre os medicamentos com os horários. A caixinha da '
                      'semana e a previsão de compra saem deles.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          if (!hasMedications) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () =>
                  context.go('${context.personPath}/medicamentos/novo'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Cadastrar medicamento'),
            ),
          ],
        ],
      ),
    );
  }
}

/// The four parts of the person, plus the history.
class CareShortcuts extends StatelessWidget {
  const CareShortcuts({super.key});

  @override
  Widget build(BuildContext context) {
    final snapshot = context.watch<MedicationsCubit>().state.data;
    final appointments = context.watch<AppointmentsCubit>().state.data;
    final prescriptions = context.watch<PrescriptionsCubit>().state.data;
    final today = Format.today();
    final now = DateTime.now();
    final base = context.personPath;

    final activeCount = snapshot?.active.length;
    final fill = snapshot?.lastFill;
    final upcoming = appointments
        ?.where((item) => item.isUpcoming(now))
        .toList();

    final tiles = [
      (
        icon: Icons.medication_rounded,
        color: AppColors.teal,
        title: 'Medicamentos',
        subtitle: switch (activeCount) {
          null => '',
          0 => 'Nenhum ainda',
          1 => '1 em uso',
          final count => '$count em uso',
        },
        path: '$base/medicamentos',
      ),
      (
        icon: Icons.calendar_view_week_rounded,
        color: AppColors.orange,
        title: 'Caixinha',
        subtitle: snapshot == null
            ? ''
            : fill == null
            ? 'Sem registro'
            : fill.daysLeft(today) <= 0
            ? 'Precisa encher'
            : 'Até ${Format.relativeDay(fill.fullUntil).toLowerCase()}',
        path: '$base/caixinha',
      ),
      (
        icon: Icons.event_rounded,
        color: AppColors.peach,
        title: 'Consultas',
        subtitle: switch (upcoming) {
          null => '',
          [] => 'Nada agendado',
          [final first, ...] =>
            'Próxima ${Format.relativeDay(first.dateTime).toLowerCase()}',
        },
        path: '$base/consultas',
      ),
      (
        icon: Icons.description_rounded,
        color: AppColors.tealDeep,
        title: 'Receitas',
        subtitle: switch (prescriptions?.length) {
          null => '',
          0 => 'Nenhuma ainda',
          1 => '1 receita',
          final count => '$count receitas',
        },
        path: '$base/receitas',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Cuidados'),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 124,
          children: [
            for (final tile in tiles)
              _ShortcutTile(
                icon: tile.icon,
                color: tile.color,
                title: tile.title,
                subtitle: tile.subtitle,
                onTap: () => context.go(tile.path),
              ),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          onTap: () => context.go('$base/historico'),
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              const Icon(Icons.history_rounded, color: AppColors.inkSoft),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Histórico: quem fez o quê',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.line),
            ],
          ),
        ),
      ],
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                color.withValues(alpha: 0.15),
                AppColors.white,
              ),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const Spacer(),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}
