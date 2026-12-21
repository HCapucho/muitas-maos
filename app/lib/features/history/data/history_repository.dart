import 'care_action.dart';

abstract interface class HistoryRepository {
  /// Newest first. With [medicationId], only what concerns that medication.
  Future<List<CareAction>> fetch(
    String careRecipientId, {
    String? medicationId,
    int limit = 100,
  });
}
