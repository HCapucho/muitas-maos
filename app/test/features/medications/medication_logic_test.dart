import 'package:flutter_test/flutter_test.dart';
import 'package:muitas_maos/core/format/format.dart';
import 'package:muitas_maos/features/medications/data/medication.dart';
import 'package:muitas_maos/features/medications/data/pillbox.dart';
import 'package:muitas_maos/features/medications/widgets/dose_editor.dart';

void main() {
  // A Monday.
  final monday = DateTime(2026, 12, 21);

  const losartana = Medication(
    id: 'los',
    name: 'Losartana',
    doses: [
      Dose(period: Period.morning, quantity: 1),
      Dose(period: Period.evening, quantity: 1),
    ],
    stock: 10,
  );
  const vitaminD = Medication(
    id: 'vitd',
    name: 'Vitamina D',
    unit: MedicationUnit.capsule,
    doses: [
      Dose(period: Period.lunch, quantity: 1, weekdays: {6}),
    ],
  );
  const paracetamol = Medication(id: 'para', name: 'Paracetamol', stock: 8);
  const suspended = Medication(
    id: 'ome',
    name: 'Omeprazol',
    active: false,
    doses: [Dose(period: Period.fasting, quantity: 1)],
  );
  const all = [losartana, vitaminD, paracetamol, suspended];

  group('pillbox', () {
    test('puts each dose in its period, only on its days', () {
      final mondaySlots = pillboxFor(all, monday);
      expect(mondaySlots.keys, [Period.morning, Period.evening]);

      final saturday = monday.add(const Duration(days: 5));
      final saturdaySlots = pillboxFor(all, saturday);
      expect(saturdaySlots.keys, [
        Period.morning,
        Period.lunch,
        Period.evening,
      ]);
      expect(saturdaySlots[Period.lunch]!.single.medication.id, 'vitd');
    });

    test('fill takes the doses of every day, skipping suspended ones', () {
      final needed = neededForFill(all, monday, 7);
      final byId = {
        for (final item in needed) item.medication.id: item.quantity,
      };
      expect(byId, {'los': 14, 'vitd': 1});
    });
  });

  group('stock forecast', () {
    test('counts what is in the pillbox before the stock at home', () {
      const medication = Medication(
        id: 'x',
        name: 'X',
        doses: [Dose(period: Period.morning, quantity: 1)],
        stock: 2,
      );
      final runsOut = medication.runsOutOn(
        today: monday,
        pillboxFullUntil: monday.add(const Duration(days: 4)),
      );
      // Pillbox until Friday, then 2 days of stock: first day without is Sunday.
      expect(Format.daysBetween(monday, runsOut!), 7);
    });

    test('medication taken only when needed has no forecast', () {
      expect(paracetamol.runsOutOn(today: monday), isNull);
    });

    test('medication added after the fill is not in the pillbox', () {
      final snapshot = MedicationsSnapshot(
        medications: [
          Medication(
            id: 'new',
            name: 'Nova',
            doses: const [Dose(period: Period.morning, quantity: 1)],
            createdAt: monday.add(const Duration(hours: 10)),
          ),
        ],
        lastFill: PillboxFill(
          filledAt: monday.add(const Duration(hours: 8)),
          filledBy: 'ana',
          days: 7,
          fullUntil: monday.add(const Duration(days: 6)),
        ),
      );
      final runsOut = snapshot.runsOutOn(snapshot.medications.first, monday);
      expect(runsOut, monday);
    });
  });

  group('doses', () {
    test('two doses in the same period on the same day are refused', () {
      expect(
        DoseEditor.validate(const [
          Dose(period: Period.afternoon, quantity: 1, weekdays: {1, 3, 5}),
          Dose(period: Period.afternoon, quantity: 0.5, weekdays: {2, 4}),
        ]),
        isNull,
      );
      expect(
        DoseEditor.validate(const [
          Dose(period: Period.afternoon, quantity: 1, weekdays: {1, 3}),
          Dose(period: Period.afternoon, quantity: 0.5, weekdays: {3}),
        ]),
        isNotNull,
      );
    });

    test('units read in singular and plural', () {
      expect(MedicationUnit.pill.amount(0.5), '½ comprimido');
      expect(MedicationUnit.pill.amount(1.5), '1½ comprimido');
      expect(MedicationUnit.pill.amount(14), '14 comprimidos');
    });
  });

  group('ANVISA product', () {
    CmedProduct product(String presentation, {String name = 'PRODUTO'}) =>
        CmedProduct(
          code: '1',
          product: name,
          substance: name,
          presentation: presentation,
          laboratory: 'EMS S/A',
        );

    test('reads strength, box size and unit from the presentation', () {
      final pills = product('50 MG COM REV CT BL AL PLAS INC X 30');
      expect(pills.strength, '50 mg');
      expect(pills.perBox, 30);
      expect(pills.unit, MedicationUnit.pill);

      final capsules = product('20 MG CAP DURA LIB RETARD CT FR PLAS X 28');
      expect(capsules.unit, MedicationUnit.capsule);
      expect(capsules.perBox, 28);

      final combined = product('(5 + 100) MG CAP DURA CT BL AL X 10');
      expect(combined.strength, '5+100 mg');

      final micrograms = product('50 MCG COM CT BL AL PLAS X 30');
      expect(micrograms.strength, '50 mcg');
    });

    test('drops keep the unit but not the box size in ml', () {
      final drops = product('500 MG/ML SOL OR GTS CT FR PLAS OPC GOT X 20 ML');
      expect(drops.unit, MedicationUnit.drop);
      expect(drops.toDraft().perBox, isNull);
      expect(drops.strength, '500 mg/ml');
    });

    test('active ingredient is left out when it is the name itself', () {
      final generic = CmedProduct(
        code: '1',
        product: 'LOSARTANA POTÁSSICA',
        substance: 'LOSARTANA POTÁSSICA',
        presentation: '50 MG COM X 30',
        laboratory: 'EMS S/A',
      );
      expect(generic.toDraft().activeIngredient, isNull);

      final brand = CmedProduct(
        code: '2',
        product: 'PURAN T4',
        substance: 'LEVOTIROXINA SÓDICA',
        presentation: '50 MCG COM X 30',
        laboratory: 'SANOFI',
      );
      expect(brand.toDraft().name, 'Puran T4');
      expect(brand.toDraft().activeIngredient, 'Levotiroxina Sódica');
    });
  });
}
