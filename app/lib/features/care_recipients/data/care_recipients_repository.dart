import 'care_recipient.dart';

abstract interface class CareRecipientsRepository {
  /// People the logged user takes care of, sorted by name.
  Future<List<CareRecipient>> fetchAll();

  Future<CareRecipient> fetchById(String id);

  /// Everyone who takes care of the person, admin first.
  Future<List<Caregiver>> fetchCaregivers(String careRecipientId);

  /// Creates the person with the logged user as admin. Returns the new id.
  Future<String> create({required String name, String? notes});
}
