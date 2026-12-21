import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import '../../../core/format/format.dart';

/// When a dose is taken (tp_periodo). Order follows the day.
enum Period {
  fasting('jejum', 'Jejum'),
  morning('manha', 'Manhã'),
  lunch('almoco', 'Almoço'),
  afternoon('tarde', 'Tarde'),
  evening('noite', 'Noite'),
  bedtime('ao_deitar', 'Ao deitar');

  const Period(this.code, this.label);

  final String code;
  final String label;

  static Period fromCode(String code) =>
      values.firstWhere((period) => period.code == code);
}

/// How the medication is counted (tp_unidade).
enum MedicationUnit {
  pill('comprimido', 'comprimido', 'comprimidos'),
  capsule('capsula', 'cápsula', 'cápsulas'),
  drop('gota', 'gota', 'gotas'),
  ml('ml', 'ml', 'ml'),
  sachet('sache', 'sachê', 'sachês'),
  ampoule('ampola', 'ampola', 'ampolas'),
  patch('adesivo', 'adesivo', 'adesivos'),
  application('aplicacao', 'aplicação', 'aplicações'),
  unit('unidade', 'unidade', 'unidades');

  const MedicationUnit(this.code, this.singular, this.plural);

  final String code;
  final String singular;
  final String plural;

  String label(double quantity) => quantity >= 2 ? plural : singular;

  /// "1½ comprimido", "2 comprimidos".
  String amount(double quantity) =>
      '${Format.quantity(quantity)} ${label(quantity)}';

  static MedicationUnit fromCode(String code) =>
      values.firstWhere((unit) => unit.code == code);
}

/// How much to take in a period, on which days (tbl_doses).
class Dose extends Equatable {
  const Dose({
    required this.period,
    required this.quantity,
    this.weekdays = allWeekdays,
  });

  static const allWeekdays = {0, 1, 2, 3, 4, 5, 6};

  final Period period;
  final double quantity;

  /// 0 = Sunday ... 6 = Saturday.
  final Set<int> weekdays;

  bool takenOn(DateTime day) => weekdays.contains(Format.weekdayIndex(day));

  Dose copyWith({Period? period, double? quantity, Set<int>? weekdays}) => Dose(
    period: period ?? this.period,
    quantity: quantity ?? this.quantity,
    weekdays: weekdays ?? this.weekdays,
  );

  @override
  List<Object?> get props => [period, quantity, weekdays];
}

/// A medication of the person (tbl_medicamentos), with its doses and stock.
class Medication extends Equatable {
  const Medication({
    required this.id,
    required this.name,
    this.strength,
    this.activeIngredient,
    this.unit = MedicationUnit.pill,
    this.perBox,
    this.cmedCode,
    this.active = true,
    this.notes,
    this.doses = const [],
    this.stock = 0,
    this.createdAt,
    this.photoPath,
  });

  /// Photo of the box in the storage (null without photo).
  final String? photoPath;

  final String id;
  final String name;

  /// When it was registered: a pillbox filled before doesn't have it.
  final DateTime? createdAt;

  /// Dosage shown next to the name, e.g. "50 mg" (ds_apresentacao).
  final String? strength;
  final String? activeIngredient;
  final MedicationUnit unit;

  /// Units in one box (qt_por_caixa), to register purchases in boxes.
  final double? perBox;
  final String? cmedCode;
  final bool active;
  final String? notes;
  final List<Dose> doses;

  /// What is at home, outside the pillbox (can go below zero if not counted).
  final double stock;

  /// No fixed doses: taken only when needed.
  bool get asNeeded => doses.isEmpty;

  /// Average per day, from the doses of the week.
  double get dailyUse =>
      doses.fold(
        0.0,
        (sum, dose) => sum + dose.quantity * dose.weekdays.length,
      ) /
      7;

  String get fullName => strength == null ? name : '$name $strength';

  /// First day without medication, counting what is in the pillbox.
  /// Null when it is taken only when needed.
  DateTime? runsOutOn({required DateTime today, DateTime? pillboxFullUntil}) {
    final daily = dailyUse;
    if (!active || daily <= 0) return null;
    var start = Format.dateOnly(today);
    if (pillboxFullUntil != null && !pillboxFullUntil.isBefore(start)) {
      start = Format.dateOnly(pillboxFullUntil).add(const Duration(days: 1));
    }
    final days = (math.max(stock, 0) / daily).floor();
    return start.add(Duration(days: days));
  }

  @override
  List<Object?> get props => [
    id,
    name,
    strength,
    activeIngredient,
    unit,
    perBox,
    cmedCode,
    active,
    notes,
    doses,
    stock,
    createdAt,
    photoPath,
  ];
}

/// The last time someone filled the pillbox (vw_caixinhas).
class PillboxFill extends Equatable {
  const PillboxFill({
    required this.filledAt,
    required this.filledBy,
    required this.days,
    required this.fullUntil,
  });

  final DateTime filledAt;
  final String? filledBy;
  final int days;

  /// Last day with medication in the pillbox.
  final DateTime fullUntil;

  /// Days left including today; zero or less means empty.
  int daysLeft(DateTime today) => Format.daysBetween(today, fullUntil) + 1;

  @override
  List<Object?> get props => [filledAt, filledBy, days, fullUntil];
}

/// Medications of a person and the pillbox state, loaded together.
class MedicationsSnapshot extends Equatable {
  const MedicationsSnapshot({this.medications = const [], this.lastFill});

  final List<Medication> medications;
  final PillboxFill? lastFill;

  List<Medication> get active =>
      medications.where((medication) => medication.active).toList();

  List<Medication> get suspended =>
      medications.where((medication) => !medication.active).toList();

  Medication? byId(String id) {
    for (final medication in medications) {
      if (medication.id == id) return medication;
    }
    return null;
  }

  DateTime? runsOutOn(Medication medication, DateTime today) {
    final fill = lastFill;
    final createdAt = medication.createdAt;
    final inPillbox =
        fill != null &&
        fill.daysLeft(today) > 0 &&
        (createdAt == null || createdAt.isBefore(fill.filledAt));
    return medication.runsOutOn(
      today: today,
      pillboxFullUntil: inPillbox ? fill.fullUntil : null,
    );
  }

  @override
  List<Object?> get props => [medications, lastFill];
}

/// What the form sends to save a medication.
class MedicationDraft extends Equatable {
  const MedicationDraft({
    required this.name,
    this.strength,
    this.activeIngredient,
    this.unit = MedicationUnit.pill,
    this.perBox,
    this.cmedCode,
    this.notes,
    this.doses = const [],
    this.initialStock,
    this.photoPath,
  });

  final String? photoPath;

  final String name;
  final String? strength;
  final String? activeIngredient;
  final MedicationUnit unit;
  final double? perBox;
  final String? cmedCode;
  final String? notes;
  final List<Dose> doses;

  /// Only when registering: what is at home now.
  final double? initialStock;

  @override
  List<Object?> get props => [
    name,
    strength,
    activeIngredient,
    unit,
    perBox,
    cmedCode,
    notes,
    doses,
    initialStock,
    photoPath,
  ];
}

/// A row of the ANVISA price table (tbl_medicamentos_cmed), used as a
/// suggestion when registering a medication.
class CmedProduct extends Equatable {
  const CmedProduct({
    required this.code,
    required this.product,
    required this.substance,
    required this.presentation,
    required this.laboratory,
    this.type,
  });

  final String code;
  final String product;
  final String substance;

  /// Abbreviated by ANVISA, e.g. "50 MG COM REV CT BL AL X 30".
  final String presentation;
  final String laboratory;

  /// Genérico, Similar, Novo...
  final String? type;

  /// "50 mg" from the start of the presentation.
  String? get strength {
    final match = RegExp(
      r'^\(?\s*([\d.,]+(?:\s*\+\s*[\d.,]+)*)\s*\)?\s*(MG/ML|MCG|MG|G|UI|%)',
      caseSensitive: false,
    ).firstMatch(presentation);
    if (match == null) return null;
    final value = match.group(1)!.replaceAll(RegExp(r'\s+'), '');
    return '$value ${match.group(2)!.toLowerCase()}';
  }

  /// Units in the box, from the end of the presentation ("X 30").
  double? get perBox {
    final match = RegExp(
      r'X\s*(\d+(?:[.,]\d+)?)\s*(ML)?\s*$',
      caseSensitive: false,
    ).firstMatch(presentation.trim());
    if (match == null) return null;
    return double.tryParse(match.group(1)!.replaceAll(',', '.'));
  }

  MedicationUnit get unit {
    final text = ' ${presentation.toUpperCase()} ';
    if (RegExp(r'X\s*[\d.,]+\s*ML\s*$').hasMatch(text.trim())) {
      return text.contains(' GTS') || text.contains(' GOT')
          ? MedicationUnit.drop
          : MedicationUnit.ml;
    }
    if (text.contains(' CAP')) return MedicationUnit.capsule;
    if (text.contains(' COM') || text.contains(' DRG')) {
      return MedicationUnit.pill;
    }
    if (text.contains(' ENV') || text.contains(' SACH')) {
      return MedicationUnit.sachet;
    }
    if (text.contains(' AMP')) return MedicationUnit.ampoule;
    if (text.contains(' ADES')) return MedicationUnit.patch;
    return MedicationUnit.unit;
  }

  MedicationDraft toDraft() {
    final name = Format.titleCase(product);
    final ingredient = Format.titleCase(substance.replaceAll(';', ' + '));
    return MedicationDraft(
      name: name,
      strength: strength,
      activeIngredient: Format.plain(ingredient) == Format.plain(name)
          ? null
          : ingredient,
      unit: unit,
      // Drops are sold by volume: the box size in ml doesn't count drops.
      perBox: unit == MedicationUnit.drop ? null : perBox,
      cmedCode: code,
    );
  }

  @override
  List<Object?> get props => [code];
}
