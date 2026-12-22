import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/format/format.dart';
import '../../../core/state/data_cubit.dart';
import '../../appointments/data/appointment.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../medications/data/medication.dart';
import '../../medications/data/medications_repository.dart';
import '../../medications/widgets/medication_visuals.dart';

typedef CareStatusData = ({
  MedicationsSnapshot medications,
  List<Appointment> appointments,
});

/// The most urgent thing about a person, in one line.
typedef CareStatus = ({String text, Color color, IconData icon});

CareStatus careStatusOf(CareStatusData data, DateTime now) {
  final today = Format.dateOnly(now);
  final snapshot = data.medications;
  final fill = snapshot.lastFill;
  final hasDoses = snapshot.active.any((m) => !m.asNeeded);
  const box = Icons.calendar_view_week_rounded;

  if (hasDoses && fill != null) {
    final left = fill.daysLeft(today);
    if (left <= 0) {
      return (
        text: 'Caixinha precisa encher',
        color: AppColors.danger,
        icon: box,
      );
    }
    if (left == 1) {
      return (text: 'Caixinha acaba hoje', color: AppColors.orange, icon: box);
    }
    if (left == 2) {
      return (
        text: 'Caixinha acaba amanhã',
        color: AppColors.orange,
        icon: box,
      );
    }
  }

  final runningOut = snapshot.active.where((medication) {
    final days = stockStatus(snapshot, medication, today).days;
    return days != null && days <= 7;
  }).length;
  if (runningOut > 0) {
    return (
      text: runningOut == 1
          ? '1 medicamento acabando'
          : '$runningOut medicamentos acabando',
      color: AppColors.orange,
      icon: Icons.medication_rounded,
    );
  }

  final next = data.appointments.where((item) => item.isUpcoming(now)).toList();
  if (next.isNotEmpty && Format.daysBetween(today, next.first.dateTime) <= 2) {
    final appointment = next.first;
    final when =
        '${Format.relativeDay(appointment.dateTime, from: today).toLowerCase()}, às '
        '${Format.time(appointment.dateTime)}';
    return (
      text: '${appointment.type.label} $when',
      color: appointment.companionId == null
          ? AppColors.orange
          : AppColors.teal,
      icon: Icons.event_rounded,
    );
  }

  if (hasDoses && fill != null) {
    return (
      text:
          'Caixinha cheia até '
          '${Format.relativeDay(fill.fullUntil, from: today).toLowerCase()}',
      color: AppColors.teal,
      icon: box,
    );
  }
  if (snapshot.medications.isEmpty) {
    return (
      text: 'Nenhum medicamento cadastrado',
      color: AppColors.inkSoft,
      icon: Icons.medication_rounded,
    );
  }
  if (hasDoses) {
    return (text: 'Caixinha sem registro', color: AppColors.inkSoft, icon: box);
  }
  return (
    text: 'Tudo em dia',
    color: AppColors.teal,
    icon: Icons.check_circle_rounded,
  );
}

/// Loads what [careStatusOf] needs and shows the line.
class CareStatusLine extends StatelessWidget {
  const CareStatusLine({super.key, required this.careRecipientId});

  final String careRecipientId;

  @override
  Widget build(BuildContext context) {
    final medications = context.read<MedicationsRepository>();
    final appointments = context.read<AppointmentsRepository>();
    return BlocProvider(
      create: (_) => DataCubit<CareStatusData>(() async {
        final results = await Future.wait<Object>([
          medications.fetchAll(careRecipientId),
          appointments.fetchAll(careRecipientId),
        ]);
        return (
          medications: results[0] as MedicationsSnapshot,
          appointments: results[1] as List<Appointment>,
        );
      })..load(),
      child: BlocBuilder<DataCubit<CareStatusData>, DataState<CareStatusData>>(
        builder: (context, state) {
          final data = state.data;
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: data == null
                ? const SizedBox(height: 20)
                : _Line(status: careStatusOf(data, DateTime.now())),
          );
        },
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.status});

  final CareStatus status;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(status.icon, size: 17, color: status.color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            status.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: status.color, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
