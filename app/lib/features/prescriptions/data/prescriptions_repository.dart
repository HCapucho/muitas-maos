import 'prescription.dart';

abstract interface class PrescriptionsRepository {
  /// Newest first.
  Future<List<Prescription>> fetchAll(String careRecipientId);

  /// Creates when [prescriptionId] is null. Returns the id.
  Future<String> save(
    String careRecipientId,
    PrescriptionDraft draft, {
    String? prescriptionId,
  });

  Future<void> delete(String prescriptionId);
}
