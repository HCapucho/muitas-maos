import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/format/format.dart';
import '../../../core/widgets/tag.dart';
import '../data/medication.dart';

extension PeriodLook on Period {
  IconData get icon => switch (this) {
    Period.fasting => Icons.local_drink_rounded,
    Period.morning => Icons.wb_sunny_rounded,
    Period.lunch => Icons.restaurant_rounded,
    Period.afternoon => Icons.wb_twilight_rounded,
    Period.evening => Icons.nightlight_round,
    Period.bedtime => Icons.bedtime_rounded,
  };

  /// Warm in the day, teal at night: helps finding the right slot.
  Color get color => switch (this) {
    Period.fasting => AppColors.peach,
    Period.morning || Period.lunch => AppColors.orange,
    Period.afternoon => AppColors.peach,
    Period.evening => AppColors.teal,
    Period.bedtime => AppColors.tealDeep,
  };
}

/// Round icon of a period of the day.
class PeriodBadge extends StatelessWidget {
  const PeriodBadge(this.period, {super.key, this.size = 40});

  final Period period;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          period.color.withValues(alpha: 0.16),
          AppColors.white,
        ),
        shape: BoxShape.circle,
      ),
      child: Icon(period.icon, color: period.color, size: size * 0.5),
    );
  }
}

/// Tile with a pill icon, colored by how the medication is taken.
class MedicationIcon extends StatelessWidget {
  const MedicationIcon(this.medication, {super.key, this.size = 48});

  final Medication medication;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = medication.active
        ? (medication.asNeeded
              ? AppColors.inkSoft
              : medication.doses.first.period.color)
        : AppColors.inkSoft;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.14), AppColors.white),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(
        switch (medication.unit) {
          MedicationUnit.drop || MedicationUnit.ml => Icons.water_drop_rounded,
          MedicationUnit.patch => Icons.healing_rounded,
          MedicationUnit.ampoule => Icons.vaccines_rounded,
          _ => Icons.medication_rounded,
        },
        color: color,
        size: size * 0.5,
      ),
    );
  }
}

/// "Manhã 1, Noite 1" or "Só quando precisa".
String doseSummary(Medication medication) {
  if (medication.asNeeded) return 'Só quando precisa';
  return medication.doses
      .map((dose) {
        final days = dose.weekdays.length == 7
            ? ''
            : ' (${Format.weekdays(dose.weekdays)})';
        return '${dose.period.label} ${Format.quantity(dose.quantity)}$days';
      })
      .join(', ');
}

/// How long the stock lasts, as text and color.
({String label, Color color, int? days}) stockStatus(
  MedicationsSnapshot snapshot,
  Medication medication,
  DateTime today,
) {
  final runsOut = snapshot.runsOutOn(medication, today);
  if (runsOut == null) {
    final stock = medication.stock;
    return (
      label: stock <= 0 ? 'Nada em casa' : '${Format.quantity(stock)} em casa',
      color: stock <= 0 ? AppColors.danger : AppColors.inkSoft,
      days: null,
    );
  }
  final days = Format.daysBetween(today, runsOut);
  if (days <= 0) {
    return (label: 'Acabou', color: AppColors.danger, days: days);
  }
  return (
    label: days == 1 ? 'Dá para 1 dia' : 'Dá para $days dias',
    color: days <= 7 ? AppColors.orange : AppColors.teal,
    days: days,
  );
}

class StockTag extends StatelessWidget {
  const StockTag({super.key, required this.snapshot, required this.medication});

  final MedicationsSnapshot snapshot;
  final Medication medication;

  @override
  Widget build(BuildContext context) {
    final status = stockStatus(snapshot, medication, Format.today());
    return Tag(status.label, color: status.color);
  }
}
