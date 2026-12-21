import 'dart:typed_data';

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

  /// Sends the photo of a prescription. Returns where it was stored.
  Future<String> uploadPhoto(
    String careRecipientId,
    Uint8List bytes, {
    required String extension,
  });

  Future<Uint8List> downloadPhoto(String path);

  Future<void> deletePhoto(String path);
}
