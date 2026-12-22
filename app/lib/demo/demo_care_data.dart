import 'dart:typed_data';

import '../core/errors/app_exception.dart';
import '../core/format/format.dart';
import '../features/appointments/data/appointment.dart';
import '../features/appointments/data/appointments_repository.dart';
import '../features/history/data/care_action.dart';
import '../features/history/data/history_repository.dart';
import '../features/medications/data/medication.dart';
import '../features/medications/data/medications_repository.dart';
import '../features/prescriptions/data/prescription.dart';
import '../features/prescriptions/data/prescriptions_repository.dart';

/// In-memory medications, pillbox, appointments, prescriptions and history
/// for the demo mode (lib/main_demo.dart). Mimics what the database does.
/// The repositories below read and change this shared data.
class DemoCareData {
  DemoCareData() {
    _seed();
  }

  static const _delay = Duration(milliseconds: 500);
  static const _me = 'demo-hugo';
  static const _maria = 'demo-maria';
  static const _joao = 'demo-joao';

  final _medications = <String, List<Medication>>{};
  final _fills = <String, PillboxFill>{};
  final _appointments = <String, List<Appointment>>{};
  final _prescriptions = <String, List<Prescription>>{};
  final _actions = <String, List<CareAction>>{};
  final _photos = <String, Uint8List>{};
  var _nextId = 1;

  String _id(String prefix) => 'demo-$prefix-${_nextId++}';

  Future<void> _wait() => Future<void>.delayed(_delay);

  // ---------------------------------------------------------------------------

  (String, Medication) _find(String medicationId) {
    for (final entry in _medications.entries) {
      for (final medication in entry.value) {
        if (medication.id == medicationId) return (entry.key, medication);
      }
    }
    throw const AppException('Medicamento não encontrado.');
  }

  void _replace(String personId, Medication medication) {
    final list = _medications[personId]!;
    list[list.indexWhere((item) => item.id == medication.id)] = medication;
  }

  void _log(
    String personId,
    CareActionType type, {
    String by = _me,
    DateTime? at,
    String? medicationId,
    String? medicationName,
    int? days,
    double? quantity,
    double? price,
    String? paidBy,
    bool paidByCareRecipient = false,
    Map<String, dynamic> detail = const {},
  }) {
    _actions
        .putIfAbsent(personId, () => [])
        .add(
          CareAction(
            id: _id('acao'),
            type: type,
            at: at ?? DateTime.now(),
            byUserId: by,
            medicationId: medicationId,
            medicationName: medicationName,
            days: days,
            quantity: quantity,
            price: price,
            paidBy: paidBy,
            paidByCareRecipient: paidByCareRecipient,
            detail: detail,
          ),
        );
  }

  static List<Map<String, Object>> _dosesJson(List<Dose> doses) => [
    for (final dose in doses)
      {
        'tp_periodo': dose.period.code,
        'qt_dose': dose.quantity,
        'nr_dia_semana': dose.weekdays.toList()..sort(),
      },
  ];

  static Medication _fromDraft(
    String id,
    MedicationDraft draft, {
    required double stock,
    DateTime? createdAt,
  }) => Medication(
    id: id,
    name: draft.name.trim(),
    strength: _blankToNull(draft.strength),
    activeIngredient: _blankToNull(draft.activeIngredient),
    unit: draft.unit,
    perBox: draft.perBox,
    cmedCode: draft.cmedCode,
    notes: _blankToNull(draft.notes),
    doses: [...draft.doses]
      ..sort((a, b) => a.period.index.compareTo(b.period.index)),
    stock: stock,
    createdAt: createdAt ?? DateTime.now(),
    photoPath: draft.photoPath,
  );

  static Medication _copy(Medication m, {bool? active, double? stock}) =>
      Medication(
        id: m.id,
        name: m.name,
        strength: m.strength,
        activeIngredient: m.activeIngredient,
        unit: m.unit,
        perBox: m.perBox,
        cmedCode: m.cmedCode,
        active: active ?? m.active,
        notes: m.notes,
        doses: m.doses,
        stock: stock ?? m.stock,
        createdAt: m.createdAt,
        photoPath: m.photoPath,
      );

  static String? _blankToNull(String? text) {
    final trimmed = text?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  // ---------------------------------------------------------------------------
  // Sample data

  void _seed() {
    final today = Format.today();
    DateTime ago(int days, [int hour = 9]) =>
        today.subtract(Duration(days: days)).add(Duration(hours: hour));
    DateTime ahead(int days, [int hour = 9, int minute = 0]) =>
        today.add(Duration(days: days, hours: hour, minutes: minute));

    const daily = Dose.allWeekdays;
    _medications[_maria] = [
      const Medication(
        id: 'demo-losartana',
        name: 'Losartana Potássica',
        strength: '50 mg',
        perBox: 30,
        notes: 'Para pressão.',
        doses: [
          Dose(period: Period.morning, quantity: 1),
          Dose(period: Period.evening, quantity: 1),
        ],
        stock: 22,
      ),
      const Medication(
        id: 'demo-sinvastatina',
        name: 'Sinvastatina',
        strength: '20 mg',
        perBox: 30,
        doses: [Dose(period: Period.evening, quantity: 1)],
        stock: 2,
      ),
      const Medication(
        id: 'demo-puran',
        name: 'Puran T4',
        strength: '50 mcg',
        activeIngredient: 'Levotiroxina Sódica',
        perBox: 30,
        notes: 'Em jejum, 30 minutos antes do café.',
        doses: [Dose(period: Period.fasting, quantity: 1)],
        stock: 41,
      ),
      const Medication(
        id: 'demo-hidro',
        name: 'Hidroclorotiazida',
        strength: '25 mg',
        perBox: 30,
        doses: [Dose(period: Period.morning, quantity: 0.5)],
        stock: 12,
      ),
      const Medication(
        id: 'demo-vitd',
        name: 'Vitamina D3',
        strength: '7.000 UI',
        unit: MedicationUnit.capsule,
        perBox: 8,
        doses: [
          Dose(period: Period.lunch, quantity: 1, weekdays: {6}),
        ],
        stock: 5,
      ),
      const Medication(
        id: 'demo-paracetamol',
        name: 'Paracetamol',
        strength: '750 mg',
        perBox: 20,
        notes: 'Se tiver dor ou febre. Nunca dipirona.',
        stock: 14,
      ),
      const Medication(
        id: 'demo-omeprazol',
        name: 'Omeprazol',
        strength: '20 mg',
        unit: MedicationUnit.capsule,
        perBox: 28,
        active: false,
        doses: [Dose(period: Period.fasting, quantity: 1, weekdays: daily)],
        stock: 9,
      ),
    ];
    _medications[_joao] = [
      const Medication(
        id: 'demo-metformina',
        name: 'Metformina',
        strength: '850 mg',
        perBox: 30,
        doses: [
          Dose(period: Period.lunch, quantity: 1),
          Dose(period: Period.evening, quantity: 1),
        ],
        stock: 50,
      ),
    ];

    _fills[_maria] = PillboxFill(
      filledAt: ago(2, 19),
      filledBy: 'demo-ana',
      days: 7,
      fullUntil: today.add(const Duration(days: 4)),
    );

    _appointments[_maria] = [
      Appointment(
        id: 'demo-cardio',
        type: AppointmentType.consultation,
        title: 'Cardiologista',
        place: 'Clínica Coração, Praia da Costa',
        dateTime: ahead(6, 14, 30),
        companionId: _me,
        notes: 'Levar os exames de sangue.',
      ),
      Appointment(
        id: 'demo-hemograma',
        type: AppointmentType.exam,
        title: 'Hemograma e glicemia',
        place: 'Laboratório Central',
        dateTime: ahead(2, 7),
        notes: 'Jejum de 8 horas.',
      ),
      Appointment(
        id: 'demo-geriatra',
        type: AppointmentType.consultation,
        title: 'Geriatra',
        place: 'Hospital Santa Mônica',
        dateTime: ago(20, 10),
        companionId: 'demo-ana',
        status: AppointmentStatus.done,
      ),
    ];

    _prescriptions[_maria] = [
      Prescription(
        id: 'demo-receita-1',
        doctor: 'Dr. Paulo Mendes',
        issuedOn: today.subtract(const Duration(days: 80)),
        validUntil: today.add(const Duration(days: 10)),
        medicationIds: const ['demo-losartana', 'demo-sinvastatina'],
      ),
      Prescription(
        id: 'demo-receita-2',
        doctor: 'Dra. Lúcia Prado',
        issuedOn: today.subtract(const Duration(days: 12)),
        validUntil: today.add(const Duration(days: 168)),
        medicationIds: const ['demo-puran'],
        notes: 'Endocrinologista.',
      ),
    ];

    _log(
      _maria,
      CareActionType.caregiverJoined,
      by: 'demo-pedro',
      at: ago(30, 20),
    );
    _log(
      _maria,
      CareActionType.medicationSuspended,
      at: ago(12, 21),
      medicationId: 'demo-omeprazol',
      medicationName: 'Omeprazol',
    );
    _log(
      _maria,
      CareActionType.medicationChanged,
      by: 'demo-pedro',
      at: ago(8, 18),
      medicationId: 'demo-hidro',
      medicationName: 'Hidroclorotiazida',
      detail: {
        'antes': {
          'doses': [
            {
              'tp_periodo': 'manha',
              'qt_dose': 1,
              'nr_dia_semana': [0, 1, 2, 3, 4, 5, 6],
            },
          ],
        },
        'depois': {
          'doses': [
            {
              'tp_periodo': 'manha',
              'qt_dose': 0.5,
              'nr_dia_semana': [0, 1, 2, 3, 4, 5, 6],
            },
          ],
        },
      },
    );
    _log(
      _maria,
      CareActionType.appointmentScheduled,
      by: 'demo-bia',
      at: ago(6, 15),
      detail: {
        'tp_compromisso': 'consulta',
        'ds_compromisso': 'Cardiologista',
        'dt_compromisso': ahead(6, 14, 30).toUtc().toIso8601String(),
      },
    );
    _log(
      _maria,
      CareActionType.purchase,
      at: ago(5, 17),
      medicationId: 'demo-losartana',
      medicationName: 'Losartana Potássica',
      quantity: 60,
      price: 23.9,
      paidByCareRecipient: true,
    );
    _log(
      _maria,
      CareActionType.stockAdjustment,
      by: 'demo-ana',
      at: ago(3, 10),
      medicationId: 'demo-sinvastatina',
      medicationName: 'Sinvastatina',
      quantity: -4,
      detail: {'antes': 13, 'depois': 9},
    );
    _log(_maria, CareActionType.fill, by: 'demo-ana', at: ago(2, 19), days: 7);
  }

  static const _cmed = [
    CmedProduct(
      code: '1',
      product: 'LOSARTANA POTÁSSICA',
      substance: 'LOSARTANA POTÁSSICA',
      presentation: '50 MG COM REV CT BL AL PLAS INC X 30',
      laboratory: 'EMS S/A',
      type: 'Genérico',
    ),
    CmedProduct(
      code: '2',
      product: 'LOSARTANA POTÁSSICA',
      substance: 'LOSARTANA POTÁSSICA',
      presentation: '100 MG COM REV CT BL AL PLAS INC X 30',
      laboratory: 'MEDLEY INDÚSTRIA FARMACÊUTICA LTDA',
      type: 'Genérico',
    ),
    CmedProduct(
      code: '3',
      product: 'PURAN T4',
      substance: 'LEVOTIROXINA SÓDICA',
      presentation: '50 MCG COM CT BL AL PLAS PVC/PVDC TRANS X 30',
      laboratory: 'SANOFI MEDLEY FARMACÊUTICA LTDA.',
      type: 'Novo',
    ),
    CmedProduct(
      code: '4',
      product: 'SINVASTATINA',
      substance: 'SINVASTATINA',
      presentation: '20 MG COM REV CT BL AL PLAS PVC TRANS X 30',
      laboratory: 'EUROFARMA LABORATÓRIOS S.A.',
      type: 'Genérico',
    ),
    CmedProduct(
      code: '5',
      product: 'METFORMINA',
      substance: 'CLORIDRATO DE METFORMINA',
      presentation: '850 MG COM REV CT BL AL PLAS PVC/PVDC X 30',
      laboratory: 'PRATI DONADUZZI',
      type: 'Genérico',
    ),
    CmedProduct(
      code: '6',
      product: 'OMEPRAZOL',
      substance: 'OMEPRAZOL',
      presentation: '20 MG CAP DURA LIB RETARD CT FR PLAS X 28',
      laboratory: 'EMS S/A',
      type: 'Genérico',
    ),
    CmedProduct(
      code: '7',
      product: 'DIPIRONA MONOIDRATADA',
      substance: 'DIPIRONA MONOIDRATADA',
      presentation: '500 MG/ML SOL OR GTS CT FR PLAS OPC GOT X 20 ML',
      laboratory: 'TEUTO',
      type: 'Genérico',
    ),
  ];
}

class DemoMedicationsRepository implements MedicationsRepository {
  DemoMedicationsRepository(this._data);

  final DemoCareData _data;

  @override
  Future<String> uploadPhoto(
    String careRecipientId,
    Uint8List bytes, {
    required String extension,
  }) async {
    await _data._wait();
    final path = '$careRecipientId/${_data._id('foto')}.$extension';
    _data._photos[path] = bytes;
    return path;
  }

  @override
  Future<Uint8List> downloadPhoto(String path) async {
    await _data._wait();
    final bytes = _data._photos[path];
    if (bytes == null) throw const AppException('Foto não encontrada.');
    return bytes;
  }

  @override
  Future<void> deletePhoto(String path) async {
    _data._photos.remove(path);
  }

  @override
  Future<MedicationsSnapshot> fetchAll(String careRecipientId) async {
    await _data._wait();
    final list = [...?_data._medications[careRecipientId]]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return MedicationsSnapshot(
      medications: list,
      lastFill: _data._fills[careRecipientId],
    );
  }

  @override
  Future<String> create(String careRecipientId, MedicationDraft draft) async {
    await _data._wait();
    final id = _data._id('med');
    _data._medications
        .putIfAbsent(careRecipientId, () => [])
        .add(
          DemoCareData._fromDraft(id, draft, stock: draft.initialStock ?? 0),
        );
    _data._log(
      careRecipientId,
      CareActionType.medicationAdded,
      medicationId: id,
      medicationName: draft.name,
    );
    return id;
  }

  @override
  Future<void> update(String medicationId, MedicationDraft draft) async {
    await _data._wait();
    final (personId, old) = _data._find(medicationId);
    _data._replace(
      personId,
      DemoCareData._fromDraft(
        medicationId,
        draft,
        stock: old.stock,
        createdAt: old.createdAt,
      ),
    );
    if (old.doses != draft.doses) {
      _data._log(
        personId,
        CareActionType.medicationChanged,
        medicationId: medicationId,
        medicationName: draft.name,
        detail: {
          'antes': {'doses': DemoCareData._dosesJson(old.doses)},
          'depois': {'doses': DemoCareData._dosesJson(draft.doses)},
        },
      );
    }
  }

  @override
  Future<void> setActive(String medicationId, {required bool active}) async {
    await _data._wait();
    final (personId, old) = _data._find(medicationId);
    _data._replace(personId, DemoCareData._copy(old, active: active));
    _data._log(
      personId,
      active
          ? CareActionType.medicationChanged
          : CareActionType.medicationSuspended,
      medicationId: medicationId,
      medicationName: old.name,
      detail: active
          ? {
              'antes': {'fl_ativo': false},
              'depois': {'fl_ativo': true},
            }
          : const {},
    );
  }

  @override
  Future<void> registerPurchase(
    String medicationId, {
    required double quantity,
    double? price,
    String? paidBy,
    bool paidByCareRecipient = false,
  }) async {
    await _data._wait();
    final (personId, old) = _data._find(medicationId);
    _data._replace(
      personId,
      DemoCareData._copy(old, stock: old.stock + quantity),
    );
    _data._log(
      personId,
      CareActionType.purchase,
      medicationId: medicationId,
      medicationName: old.name,
      quantity: quantity,
      price: price,
      paidBy: paidByCareRecipient ? null : paidBy,
      paidByCareRecipient: paidByCareRecipient,
    );
  }

  @override
  Future<void> registerPurchases(
    List<Purchase> purchases, {
    String? paidBy,
    bool paidByCareRecipient = false,
  }) => Future.wait([
    for (final purchase in purchases)
      registerPurchase(
        purchase.medicationId,
        quantity: purchase.quantity,
        price: purchase.price,
        paidBy: paidBy,
        paidByCareRecipient: paidByCareRecipient,
      ),
  ]);

  @override
  Future<void> adjustStocks(Map<String, double> quantities) => Future.wait([
    for (final MapEntry(key: id, value: quantity) in quantities.entries)
      adjustStock(id, quantity),
  ]);

  @override
  Future<void> adjustStock(String medicationId, double quantity) async {
    await _data._wait();
    final (personId, old) = _data._find(medicationId);
    if (old.stock == quantity) return;
    _data._replace(personId, DemoCareData._copy(old, stock: quantity));
    _data._log(
      personId,
      CareActionType.stockAdjustment,
      medicationId: medicationId,
      medicationName: old.name,
      quantity: quantity - old.stock,
      detail: {'antes': old.stock, 'depois': quantity},
    );
  }

  @override
  Future<void> registerFill(String careRecipientId, int days) async {
    await _data._wait();
    if (days < 1 || days > 31) {
      throw const AppException('Informe de 1 a 31 dias.');
    }
    final today = Format.today();
    final list = _data._medications[careRecipientId] ?? [];
    for (final medication in [...list]) {
      if (!medication.active) continue;
      var used = 0.0;
      for (var i = 0; i < days; i++) {
        final day = today.add(Duration(days: i));
        for (final dose in medication.doses) {
          if (dose.takenOn(day)) used += dose.quantity;
        }
      }
      if (used > 0) {
        _data._replace(
          careRecipientId,
          DemoCareData._copy(medication, stock: medication.stock - used),
        );
      }
    }
    _data._fills[careRecipientId] = PillboxFill(
      filledAt: DateTime.now(),
      filledBy: DemoCareData._me,
      days: days,
      fullUntil: today.add(Duration(days: days - 1)),
    );
    _data._log(careRecipientId, CareActionType.fill, days: days);
  }

  @override
  Future<List<CmedProduct>> searchCmed(String query) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final words = Format.plain(query).split(RegExp(r'\s+'))
      ..removeWhere((word) => word.length < 2);
    if (words.isEmpty) return const [];
    return [
      for (final product in DemoCareData._cmed)
        if (words.every(
          (word) => Format.plain(
            '${product.product} ${product.substance} ${product.laboratory}',
          ).contains(word),
        ))
          product,
    ];
  }
}

class DemoAppointmentsRepository implements AppointmentsRepository {
  DemoAppointmentsRepository(this._data);

  final DemoCareData _data;

  @override
  Future<List<Appointment>> fetchAll(String careRecipientId) async {
    await _data._wait();
    return [...?_data._appointments[careRecipientId]]
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  @override
  Future<String> create(String careRecipientId, AppointmentDraft draft) async {
    await _data._wait();
    final id = _data._id('compromisso');
    _data._appointments
        .putIfAbsent(careRecipientId, () => [])
        .add(_fromDraft(id, draft));
    _data._log(
      careRecipientId,
      CareActionType.appointmentScheduled,
      detail: {
        'tp_compromisso': draft.type.code,
        'ds_compromisso': draft.title,
        'dt_compromisso': draft.dateTime.toUtc().toIso8601String(),
      },
    );
    return id;
  }

  @override
  Future<void> update(String appointmentId, AppointmentDraft draft) async {
    await _data._wait();
    final (personId, old) = _find(appointmentId);
    _put(personId, _fromDraft(appointmentId, draft, status: old.status));
    _data._log(
      personId,
      CareActionType.appointmentChanged,
      detail: {'ds_compromisso': draft.title},
    );
  }

  @override
  Future<void> setCompanion(String appointmentId, String? userId) async {
    await _data._wait();
    final (personId, old) = _find(appointmentId);
    _put(personId, _copy(old, companionId: userId, clearCompanion: true));
    _data._log(
      personId,
      CareActionType.appointmentChanged,
      detail: {
        'ds_compromisso': old.title,
        'antes': {'id_acompanhante': old.companionId},
        'depois': {'id_acompanhante': userId},
      },
    );
  }

  @override
  Future<void> setStatus(String appointmentId, AppointmentStatus status) async {
    await _data._wait();
    final (personId, old) = _find(appointmentId);
    _put(personId, _copy(old, status: status));
    _data._log(
      personId,
      CareActionType.appointmentChanged,
      detail: {
        'ds_compromisso': old.title,
        'antes': {'tp_situacao': old.status.code},
        'depois': {'tp_situacao': status.code},
      },
    );
  }

  @override
  Future<void> delete(String appointmentId) async {
    await _data._wait();
    final (personId, _) = _find(appointmentId);
    _data._appointments[personId]!.removeWhere(
      (item) => item.id == appointmentId,
    );
  }

  (String, Appointment) _find(String id) {
    for (final entry in _data._appointments.entries) {
      for (final item in entry.value) {
        if (item.id == id) return (entry.key, item);
      }
    }
    throw const AppException('Compromisso não encontrado.');
  }

  void _put(String personId, Appointment appointment) {
    final list = _data._appointments[personId]!;
    list[list.indexWhere((item) => item.id == appointment.id)] = appointment;
  }

  static Appointment _fromDraft(
    String id,
    AppointmentDraft draft, {
    AppointmentStatus status = AppointmentStatus.scheduled,
  }) => Appointment(
    id: id,
    type: draft.type,
    title: draft.title.trim(),
    dateTime: draft.dateTime,
    place: DemoCareData._blankToNull(draft.place),
    companionId: draft.companionId,
    status: status,
    notes: DemoCareData._blankToNull(draft.notes),
  );

  static Appointment _copy(
    Appointment a, {
    String? companionId,
    bool clearCompanion = false,
    AppointmentStatus? status,
  }) => Appointment(
    id: a.id,
    type: a.type,
    title: a.title,
    dateTime: a.dateTime,
    place: a.place,
    companionId: clearCompanion ? companionId : a.companionId,
    status: status ?? a.status,
    notes: a.notes,
  );
}

class DemoPrescriptionsRepository implements PrescriptionsRepository {
  DemoPrescriptionsRepository(this._data);

  final DemoCareData _data;

  @override
  Future<List<Prescription>> fetchAll(String careRecipientId) async {
    await _data._wait();
    return [...?_data._prescriptions[careRecipientId]]..sort(
      (a, b) => (b.issuedOn ?? DateTime(1900)).compareTo(
        a.issuedOn ?? DateTime(1900),
      ),
    );
  }

  @override
  Future<String> save(
    String careRecipientId,
    PrescriptionDraft draft, {
    String? prescriptionId,
  }) async {
    await _data._wait();
    final list = _data._prescriptions.putIfAbsent(careRecipientId, () => []);
    final id = prescriptionId ?? _data._id('receita');
    final prescription = Prescription(
      id: id,
      doctor: DemoCareData._blankToNull(draft.doctor),
      issuedOn: draft.issuedOn,
      validUntil: draft.validUntil,
      notes: DemoCareData._blankToNull(draft.notes),
      medicationIds: draft.medicationIds,
      photoPath: draft.photoPath,
    );
    final index = list.indexWhere((item) => item.id == id);
    if (index == -1) {
      list.add(prescription);
      _data._log(
        careRecipientId,
        CareActionType.prescriptionAdded,
        detail: {
          'nm_medico': prescription.doctor,
          'dt_validade': prescription.validUntil?.toIso8601String(),
        },
      );
    } else {
      list[index] = prescription;
    }
    return id;
  }

  @override
  Future<void> delete(String prescriptionId) async {
    await _data._wait();
    for (final list in _data._prescriptions.values) {
      list.removeWhere((item) => item.id == prescriptionId);
    }
  }

  @override
  Future<String> uploadPhoto(
    String careRecipientId,
    Uint8List bytes, {
    required String extension,
  }) async {
    await _data._wait();
    final path = '$careRecipientId/${_data._id('foto')}.$extension';
    _data._photos[path] = bytes;
    return path;
  }

  @override
  Future<Uint8List> downloadPhoto(String path) async {
    await _data._wait();
    final bytes = _data._photos[path];
    if (bytes == null) throw const AppException('Foto não encontrada.');
    return bytes;
  }

  @override
  Future<void> deletePhoto(String path) async {
    _data._photos.remove(path);
  }
}

class DemoHistoryRepository implements HistoryRepository {
  DemoHistoryRepository(this._data);

  final DemoCareData _data;

  @override
  Future<List<CareAction>> fetch(
    String careRecipientId, {
    String? medicationId,
    int limit = 100,
  }) async {
    await _data._wait();
    final list = [...?_data._actions[careRecipientId]]
      ..retainWhere(
        (action) => medicationId == null || action.medicationId == medicationId,
      )
      ..sort((a, b) => b.at.compareTo(a.at));
    return list.take(limit).toList();
  }
}
