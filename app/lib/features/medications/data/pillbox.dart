import 'medication.dart';

/// One medication to put in a slot of the pillbox.
typedef PillboxItem = ({Medication medication, double quantity});

/// What goes in each period of [day], for the active medications.
/// Periods without anything are left out; order follows the day.
Map<Period, List<PillboxItem>> pillboxFor(
  List<Medication> medications,
  DateTime day,
) {
  final slots = <Period, List<PillboxItem>>{};
  for (final medication in medications) {
    if (!medication.active) continue;
    for (final dose in medication.doses) {
      if (!dose.takenOn(day)) continue;
      slots.putIfAbsent(dose.period, () => []).add((
        medication: medication,
        quantity: dose.quantity,
      ));
    }
  }
  for (final items in slots.values) {
    items.sort(
      (a, b) => a.medication.name.toLowerCase().compareTo(
        b.medication.name.toLowerCase(),
      ),
    );
  }
  return {for (final period in Period.values) period: ?slots[period]};
}

/// How much of each medication fills the pillbox for [days] from [start].
List<PillboxItem> neededForFill(
  List<Medication> medications,
  DateTime start,
  int days,
) {
  final needed = <PillboxItem>[];
  for (final medication in medications) {
    if (!medication.active) continue;
    var total = 0.0;
    for (var i = 0; i < days; i++) {
      final day = start.add(Duration(days: i));
      for (final dose in medication.doses) {
        if (dose.takenOn(day)) total += dose.quantity;
      }
    }
    if (total > 0) needed.add((medication: medication, quantity: total));
  }
  needed.sort(
    (a, b) => a.medication.name.toLowerCase().compareTo(
      b.medication.name.toLowerCase(),
    ),
  );
  return needed;
}
