import 'package:equatable/equatable.dart';

enum AppointmentType {
  consultation('consulta', 'Consulta'),
  exam('exame', 'Exame');

  const AppointmentType(this.code, this.label);

  final String code;
  final String label;

  static AppointmentType fromCode(String code) =>
      values.firstWhere((type) => type.code == code);
}

enum AppointmentStatus {
  scheduled('agendado', 'Agendado'),
  done('realizado', 'Realizado'),
  canceled('cancelado', 'Cancelado');

  const AppointmentStatus(this.code, this.label);

  final String code;
  final String label;

  static AppointmentStatus fromCode(String code) =>
      values.firstWhere((status) => status.code == code);
}

/// A medical appointment or exam (tbl_compromissos).
class Appointment extends Equatable {
  const Appointment({
    required this.id,
    required this.type,
    required this.title,
    required this.dateTime,
    this.place,
    this.companionId,
    this.status = AppointmentStatus.scheduled,
    this.notes,
  });

  final String id;
  final AppointmentType type;

  /// E.g. "Cardiologista", "Hemograma".
  final String title;
  final DateTime dateTime;
  final String? place;

  /// Caregiver who takes the person (id_acompanhante).
  final String? companionId;
  final AppointmentStatus status;
  final String? notes;

  bool isUpcoming(DateTime now) =>
      status == AppointmentStatus.scheduled &&
      !dateTime.isBefore(DateTime(now.year, now.month, now.day));

  @override
  List<Object?> get props => [
    id,
    type,
    title,
    dateTime,
    place,
    companionId,
    status,
    notes,
  ];
}

class AppointmentDraft extends Equatable {
  const AppointmentDraft({
    required this.type,
    required this.title,
    required this.dateTime,
    this.place,
    this.companionId,
    this.notes,
  });

  final AppointmentType type;
  final String title;
  final DateTime dateTime;
  final String? place;
  final String? companionId;
  final String? notes;

  @override
  List<Object?> get props => [type, title, dateTime, place, companionId, notes];
}
