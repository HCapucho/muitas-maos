import 'care_recipient.dart';

abstract interface class CareRecipientsRepository {
  /// People the logged user takes care of, sorted by name.
  Future<List<CareRecipient>> fetchAll();

  Future<CareRecipient> fetchById(String id);

  /// Everyone who takes care of the person, admin first.
  Future<List<Caregiver>> fetchCaregivers(String careRecipientId);

  /// Creates the person with the logged user as admin. Returns the new id.
  Future<String> create({required String name, String? notes});

  Future<void> update(String id, {required String name, String? notes});

  /// Deletes the person and everything about them, photos included.
  /// Only the admin can.
  Future<void> delete(String id);

  /// There must always be at least one admin.
  Future<void> setAdmin(
    String careRecipientId,
    String userId, {
    required bool isAdmin,
  });

  /// The admin removes anyone; the others can only remove themselves.
  Future<void> removeCaregiver(String careRecipientId, String userId);
}
