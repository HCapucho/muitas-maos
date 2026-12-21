import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/format/format.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../../medications/data/medication.dart';
import '../data/care_action.dart';

/// Text and look of one history entry.
typedef ActionText = ({
  String title,
  String? detail,
  IconData icon,
  Color color,
});

/// Turns a history entry into a sentence: "Ana encheu a caixinha para 7 dias".
ActionText describeAction(
  CareAction action,
  CareCircle circle,
  List<Medication> medications,
) {
  final who = circle.nameOf(action.byUserId);
  final medication = action.medicationName ?? 'um medicamento';
  final unit = _unitOf(action.medicationId, medications);
  final detail = action.detail;

  switch (action.type) {
    case CareActionType.fill:
      final days = action.days ?? 0;
      return (
        title:
            '$who encheu a caixinha para $days ${days == 1 ? 'dia' : 'dias'}',
        detail: null,
        icon: Icons.calendar_view_week_rounded,
        color: AppColors.teal,
      );
    case CareActionType.purchase:
      final parts = <String>[
        if (action.quantity case final quantity?) unit.amount(quantity),
        if (action.price case final price?) Format.money(price),
        if (action.paidByCareRecipient)
          'pago por ${circle.personName}'
        else if (action.paidBy != null)
          'pago por ${_lower(circle.nameOf(action.paidBy))}',
      ];
      return (
        title: '$who comprou $medication',
        detail: parts.isEmpty ? null : _sentence(parts.join(', ')),
        icon: Icons.shopping_bag_rounded,
        color: AppColors.orange,
      );
    case CareActionType.stockAdjustment:
      final before = (detail['antes'] as num?)?.toDouble();
      final after = (detail['depois'] as num?)?.toDouble();
      return (
        title: '$who contou $medication',
        detail: before == null || after == null
            ? null
            : 'Tinha ${Format.quantity(before)}, agora ${unit.amount(after)}.',
        icon: Icons.inventory_2_rounded,
        color: AppColors.peach,
      );
    case CareActionType.medicationAdded:
      return (
        title: '$who cadastrou $medication',
        detail: null,
        icon: Icons.add_circle_rounded,
        color: AppColors.teal,
      );
    case CareActionType.medicationSuspended:
      return (
        title: '$who suspendeu $medication',
        detail: null,
        icon: Icons.pause_circle_rounded,
        color: AppColors.inkSoft,
      );
    case CareActionType.medicationChanged:
      return _medicationChange(who, medication, detail);
    case CareActionType.prescriptionAdded:
      final doctor = detail['nm_medico'] as String?;
      final until = detail['dt_validade'] as String?;
      final parts = [
        ?doctor,
        if (until != null) 'vale até ${Format.fullDate(DateTime.parse(until))}',
      ];
      return (
        title: '$who cadastrou uma receita',
        detail: parts.isEmpty ? null : _sentence(parts.join(', ')),
        icon: Icons.description_rounded,
        color: AppColors.teal,
      );
    case CareActionType.appointmentScheduled:
      final type = detail['tp_compromisso'] == 'exame' ? 'exame' : 'consulta';
      final when = detail['dt_compromisso'] as String?;
      return (
        title: '$who agendou $type: ${detail['ds_compromisso'] ?? ''}',
        detail: when == null ? null : _whenText(DateTime.parse(when).toLocal()),
        icon: Icons.event_rounded,
        color: AppColors.orange,
      );
    case CareActionType.appointmentChanged:
      return _appointmentChange(who, circle, detail);
    case CareActionType.caregiverJoined:
      return (
        title: '$who passou a cuidar junto',
        detail: null,
        icon: Icons.volunteer_activism_rounded,
        color: AppColors.orange,
      );
  }
}

ActionText _medicationChange(
  String who,
  String medication,
  Map<String, dynamic> detail,
) {
  final before = (detail['antes'] as Map<String, dynamic>?) ?? const {};
  final after = (detail['depois'] as Map<String, dynamic>?) ?? const {};

  if (before['fl_ativo'] == false && after['fl_ativo'] == true) {
    return (
      title: '$who voltou a dar $medication',
      detail: null,
      icon: Icons.play_circle_rounded,
      color: AppColors.teal,
    );
  }
  if (after.containsKey('doses')) {
    return (
      title: '$who mudou a dose de $medication',
      detail:
          'Antes: ${_dosesText(before['doses'])}. '
          'Agora: ${_dosesText(after['doses'])}.',
      icon: Icons.tune_rounded,
      color: AppColors.orange,
    );
  }
  const names = {
    'ds_medicamento': 'o nome',
    'ds_apresentacao': 'a dosagem',
    'ds_principio_ativo': 'o princípio ativo',
    'tp_unidade': 'a unidade',
    'qt_por_caixa': 'a quantidade na caixa',
    'ds_observacao': 'as observações',
    'ds_caminho_foto': 'a foto',
  };
  final changed = [for (final key in after.keys) ?names[key]];
  return (
    title: '$who alterou $medication',
    detail: changed.isEmpty ? null : _sentence('Mudou ${_joinAnd(changed)}'),
    icon: Icons.edit_rounded,
    color: AppColors.teal,
  );
}

ActionText _appointmentChange(
  String who,
  CareCircle circle,
  Map<String, dynamic> detail,
) {
  final title = detail['ds_compromisso'] as String? ?? 'o compromisso';
  final after = (detail['depois'] as Map<String, dynamic>?) ?? const {};

  if (after['tp_situacao'] == 'realizado') {
    return (
      title: '$who marcou $title como realizado',
      detail: null,
      icon: Icons.check_circle_rounded,
      color: AppColors.teal,
    );
  }
  if (after['tp_situacao'] == 'cancelado') {
    return (
      title: '$who cancelou $title',
      detail: null,
      icon: Icons.cancel_rounded,
      color: AppColors.inkSoft,
    );
  }
  if (after.containsKey('id_acompanhante') && after.length == 1) {
    final companion = after['id_acompanhante'] as String?;
    return (
      title: companion == null
          ? '$title ficou sem acompanhante'
          : '${circle.nameOf(companion)} vai acompanhar $title',
      detail: companion == null ? 'Mudança feita por ${_lower(who)}.' : null,
      icon: Icons.directions_car_rounded,
      color: AppColors.orange,
    );
  }
  final when = after['dt_compromisso'] as String?;
  return (
    title: '$who alterou $title',
    detail: when == null
        ? null
        : 'Nova data: ${_whenText(DateTime.parse(when).toLocal())}',
    icon: Icons.edit_calendar_rounded,
    color: AppColors.teal,
  );
}

MedicationUnit _unitOf(String? medicationId, List<Medication> medications) {
  for (final medication in medications) {
    if (medication.id == medicationId) return medication.unit;
  }
  return MedicationUnit.unit;
}

String _dosesText(Object? doses) {
  final list = (doses as List<dynamic>?) ?? const [];
  if (list.isEmpty) return 'só quando precisa';
  return list
      .cast<Map<String, dynamic>>()
      .map((dose) {
        final period = Period.fromCode(dose['tp_periodo'] as String);
        final quantity = (dose['qt_dose'] as num).toDouble();
        final days = (dose['nr_dia_semana'] as List<dynamic>)
            .cast<int>()
            .toSet();
        final daysText = days.length == 7 ? '' : ' (${Format.weekdays(days)})';
        return '${period.label} ${Format.quantity(quantity)}$daysText';
      })
      .join(', ');
}

String _whenText(DateTime date) =>
    '${Format.relativeDay(date)}, às ${Format.time(date)}';

String _lower(String name) => name == 'Você' ? 'você' : name;

String _sentence(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}.';

String _joinAnd(List<String> items) => items.length == 1
    ? items.first
    : '${items.sublist(0, items.length - 1).join(', ')} e ${items.last}';

/// History grouped by day, as widgets for a list.
List<Widget> historyTimeline(
  BuildContext context, {
  required List<CareAction> actions,
  required CareCircle circle,
  required List<Medication> medications,
}) {
  final widgets = <Widget>[];
  DateTime? currentDay;
  for (final action in actions) {
    final day = Format.dateOnly(action.at);
    if (day != currentDay) {
      currentDay = day;
      widgets.add(
        Padding(
          padding: EdgeInsets.only(top: widgets.isEmpty ? 0 : 18, bottom: 8),
          child: Text(
            Format.relativeDay(day),
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AppColors.inkSoft),
          ),
        ),
      );
    }
    widgets.add(
      _ActionTile(
        action: action,
        text: describeAction(action, circle, medications),
      ),
    );
  }
  return widgets;
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.action, required this.text});

  final CareAction action;
  final ActionText text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detail = text.detail;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                text.color.withValues(alpha: 0.14),
                AppColors.white,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(text.icon, color: text.color, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(
                  text.title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (detail != null)
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.inkSoft,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              Format.time(action.at),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
