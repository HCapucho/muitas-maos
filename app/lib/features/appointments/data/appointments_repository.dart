import 'appointment.dart';

abstract interface class AppointmentsRepository {
  /// All appointments and exams of the person, oldest first.
  Future<List<Appointment>> fetchAll(String careRecipientId);

  Future<String> create(String careRecipientId, AppointmentDraft draft);

  Future<void> update(String appointmentId, AppointmentDraft draft);

  /// Who takes the person; null clears it.
  Future<void> setCompanion(String appointmentId, String? userId);

  Future<void> setStatus(String appointmentId, AppointmentStatus status);

  Future<void> delete(String appointmentId);
}
