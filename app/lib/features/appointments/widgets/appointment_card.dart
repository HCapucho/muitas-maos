import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/format/format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/person_figure.dart';
import '../../../core/widgets/tag.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../cubit/appointments_cubit.dart';
import '../data/appointment.dart';
import '../data/appointments_repository.dart';

const _months = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];

/// Appointment with date block, place and who takes the person.
class AppointmentCard extends StatelessWidget {
  const AppointmentCard({super.key, required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final circle = CareCircle.of(context);
    final now = DateTime.now();
    final upcoming = appointment.isUpcoming(now);
    final date = appointment.dateTime;
    final daysAway = Format.daysBetween(now, date);
    final color = appointment.type == AppointmentType.exam
        ? AppColors.orange
        : AppColors.teal;

    return Opacity(
      opacity: upcoming ? 1 : 0.72,
      child: AppCard(
        onTap: () =>
            context.go('${context.personPath}/consultas/${appointment.id}'),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 58,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      color.withValues(alpha: 0.12),
                      AppColors.white,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${date.day}',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: color,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _months[date.month - 1],
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Tag(appointment.type.label, color: color),
                          if (appointment.status != AppointmentStatus.scheduled)
                            Tag(
                              appointment.status.label,
                              color: AppColors.inkSoft,
                            )
                          else if (upcoming && daysAway <= 1)
                            Tag(
                              Format.relativeDay(date),
                              color: AppColors.danger,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        appointment.title,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${Format.relativeDay(date)}, às ${Format.time(date)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.inkSoft,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (appointment.place case final place?)
                        Text(
                          place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.inkSoft,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (upcoming) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 10),
              _Companion(appointment: appointment, circle: circle),
            ],
          ],
        ),
      ),
    );
  }
}

class _Companion extends StatelessWidget {
  const _Companion({required this.appointment, required this.circle});

  final Appointment appointment;
  final CareCircle circle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final companion = appointment.companionId;
    if (companion == null) {
      return Row(
        children: [
          const Icon(
            Icons.directions_car_rounded,
            color: AppColors.orange,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ninguém vai acompanhar ainda',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.orange,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              backgroundColor: AppColors.orange,
            ),
            onPressed: () => setCompanion(context, appointment, circle.myId),
            child: const Text('Eu vou'),
          ),
        ],
      );
    }
    final index = circle.indexOf(companion);
    return Row(
      children: [
        PersonFigure(
          seed: companion,
          size: 28,
          circle: true,
          color: index < 0
              ? null
              : AppColors.people[index % AppColors.people.length],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            companion == circle.myId
                ? 'Você vai acompanhar'
                : '${circle.nameOf(companion)} vai acompanhar',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Sets who takes the person and refreshes the list.
Future<void> setCompanion(
  BuildContext context,
  Appointment appointment,
  String? userId,
) async {
  final repository = context.read<AppointmentsRepository>();
  final cubit = context.read<AppointmentsCubit>();
  try {
    await repository.setCompanion(appointment.id, userId);
    await cubit.load(quiet: true);
    if (context.mounted && userId != null) {
      showMessage(context, 'Combinado: você vai acompanhar.');
    }
  } on AppException catch (error) {
    if (context.mounted) showMessage(context, error.message);
  }
}
