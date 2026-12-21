import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/inputs.dart';
import '../data/medication.dart';
import 'medication_visuals.dart';

/// Edits the doses of a medication: period, quantity and days of each one.
class DoseEditor extends StatelessWidget {
  const DoseEditor({
    super.key,
    required this.doses,
    required this.unit,
    required this.onChanged,
  });

  final List<Dose> doses;
  final MedicationUnit unit;
  final ValueChanged<List<Dose>> onChanged;

  /// Two doses in the same period can't share a day (database rule).
  static String? validate(List<Dose> doses) {
    for (var i = 0; i < doses.length; i++) {
      for (var j = i + 1; j < doses.length; j++) {
        final a = doses[i];
        final b = doses[j];
        if (a.period == b.period &&
            a.weekdays.intersection(b.weekdays).isNotEmpty) {
          return 'Há duas doses na ${a.period.label.toLowerCase()} no mesmo '
              'dia. Junte as duas ou escolha dias diferentes.';
        }
      }
    }
    return null;
  }

  void _update(int index, Dose dose) {
    onChanged([...doses]..[index] = dose);
  }

  void _add() {
    // Most common times first: morning, then night.
    const preference = [
      Period.morning,
      Period.evening,
      Period.lunch,
      Period.fasting,
      Period.afternoon,
      Period.bedtime,
    ];
    final used = doses.map((dose) => dose.period).toSet();
    final period = preference.firstWhere(
      (period) => !used.contains(period),
      orElse: () => Period.morning,
    );
    onChanged([...doses, Dose(period: period, quantity: 1)]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (doses.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.sand,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Text(
              'Sem horário fixo: só quando precisa. Não entra na caixinha.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        for (final (index, dose) in doses.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _DoseCard(
              dose: dose,
              unit: unit,
              onChanged: (value) => _update(index, value),
              onRemove: () => onChanged([...doses]..removeAt(index)),
            ),
          ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add_alarm_rounded),
            label: Text(doses.isEmpty ? 'Adicionar horário' : 'Outro horário'),
          ),
        ),
      ],
    );
  }
}

class _DoseCard extends StatelessWidget {
  const _DoseCard({
    required this.dose,
    required this.unit,
    required this.onChanged,
    required this.onRemove,
  });

  final Dose dose;
  final MedicationUnit unit;
  final ValueChanged<Dose> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PeriodBadge(dose.period, size: 36),
              const SizedBox(width: 10),
              DropdownButtonHideUnderline(
                child: DropdownButton<Period>(
                  value: dose.period,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  style: Theme.of(context).textTheme.titleMedium,
                  items: [
                    for (final period in Period.values)
                      DropdownMenuItem(
                        value: period,
                        child: Text(period.label),
                      ),
                  ],
                  onChanged: (period) {
                    if (period == null) return;
                    onChanged(dose.copyWith(period: period));
                  },
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Tirar este horário',
                onPressed: onRemove,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Quanto',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.inkSoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                QuantityStepper(
                  value: dose.quantity,
                  min: 0.25,
                  max: 99,
                  step: switch (unit) {
                    MedicationUnit.pill => 0.5,
                    _ => 1,
                  },
                  label: unit.label,
                  onChanged: (value) =>
                      onChanged(dose.copyWith(quantity: value)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: WeekdayPicker(
              selected: dose.weekdays,
              onChanged: (days) => onChanged(dose.copyWith(weekdays: days)),
            ),
          ),
        ],
      ),
    );
  }
}
