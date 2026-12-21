import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:muitas_maos/features/appointments/data/appointment.dart';
import 'package:muitas_maos/features/care_recipients/widgets/care_status_line.dart';
import 'package:muitas_maos/features/medications/data/medication.dart';

void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'pt_BR';
    await initializeDateFormatting('pt_BR');
  });

  final now = DateTime(2026, 12, 21, 10);
  final today = DateTime(2026, 12, 21);
  const daily = Medication(
    id: 'a',
    name: 'A',
    doses: [Dose(period: Period.morning, quantity: 1)],
    stock: 60,
  );

  PillboxFill fill(int lastDayFromToday) => PillboxFill(
    filledAt: today.subtract(const Duration(days: 3)),
    filledBy: 'ana',
    days: 7,
    fullUntil: today.add(Duration(days: lastDayFromToday)),
  );

  String statusOf(
    List<Medication> medications, {
    PillboxFill? lastFill,
    List<Appointment> appointments = const [],
  }) => careStatusOf((
    medications: MedicationsSnapshot(
      medications: medications,
      lastFill: lastFill,
    ),
    appointments: appointments,
  ), now).text;

  test('an empty pillbox comes first', () {
    expect(statusOf([daily], lastFill: fill(-1)), 'Caixinha precisa encher');
    expect(statusOf([daily], lastFill: fill(0)), 'Caixinha acaba hoje');
    expect(statusOf([daily], lastFill: fill(1)), 'Caixinha acaba amanhã');
  });

  test('then medications running out', () {
    const low = Medication(
      id: 'b',
      name: 'B',
      doses: [Dose(period: Period.evening, quantity: 1)],
      stock: 1,
    );
    expect(statusOf([daily, low], lastFill: fill(3)), '1 medicamento acabando');
  });

  test('then an appointment in the next two days', () {
    final exam = Appointment(
      id: 'x',
      type: AppointmentType.exam,
      title: 'Hemograma',
      dateTime: DateTime(2026, 12, 22, 7),
    );
    expect(
      statusOf([daily], lastFill: fill(4), appointments: [exam]),
      'Exame amanhã, às 07:00',
    );
  });

  test('otherwise until when the pillbox is full', () {
    expect(
      statusOf([daily], lastFill: fill(4)),
      startsWith('Caixinha cheia até'),
    );
    expect(statusOf(const []), 'Nenhum medicamento cadastrado');
  });
}
