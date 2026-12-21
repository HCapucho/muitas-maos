import 'package:equatable/equatable.dart';

import '../../../core/format/format.dart';

/// A medical prescription (tbl_receitas) and the medications it covers.
class Prescription extends Equatable {
  const Prescription({
    required this.id,
    this.doctor,
    this.issuedOn,
    this.validUntil,
    this.notes,
    this.medicationIds = const [],
  });

  final String id;
  final String? doctor;
  final DateTime? issuedOn;
  final DateTime? validUntil;
  final String? notes;
  final List<String> medicationIds;

  /// Days until it expires (negative: expired). Null without a date.
  int? daysLeft(DateTime today) {
    final until = validUntil;
    return until == null ? null : Format.daysBetween(today, until);
  }

  @override
  List<Object?> get props => [
    id,
    doctor,
    issuedOn,
    validUntil,
    notes,
    medicationIds,
  ];
}

class PrescriptionDraft extends Equatable {
  const PrescriptionDraft({
    this.doctor,
    this.issuedOn,
    this.validUntil,
    this.notes,
    this.medicationIds = const [],
  });

  final String? doctor;
  final DateTime? issuedOn;
  final DateTime? validUntil;
  final String? notes;
  final List<String> medicationIds;

  @override
  List<Object?> get props => [
    doctor,
    issuedOn,
    validUntil,
    notes,
    medicationIds,
  ];
}
