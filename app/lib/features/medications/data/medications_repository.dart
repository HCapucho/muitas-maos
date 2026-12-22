import 'dart:typed_data';

import 'medication.dart';

/// One medication of a purchase; [quantity] in the medication unit.
typedef Purchase = ({String medicationId, double quantity, double? price});

abstract interface class MedicationsRepository {
  /// All medications of the person (active and suspended), with doses and
  /// stock, and the last time the pillbox was filled.
  Future<MedicationsSnapshot> fetchAll(String careRecipientId);

  /// Returns the new id.
  Future<String> create(String careRecipientId, MedicationDraft draft);

  /// Changes the data and replaces all doses.
  Future<void> update(String medicationId, MedicationDraft draft);

  /// Suspends (false) or takes the medication again (true).
  Future<void> setActive(String medicationId, {required bool active});

  /// [quantity] in the medication unit (boxes × units per box).
  /// [paidBy] is a caregiver; [paidByCareRecipient] the person themself.
  Future<void> registerPurchase(
    String medicationId, {
    required double quantity,
    double? price,
    String? paidBy,
    bool paidByCareRecipient = false,
  });

  /// Several purchases paid by the same person. All or nothing.
  Future<void> registerPurchases(
    List<Purchase> purchases, {
    String? paidBy,
    bool paidByCareRecipient = false,
  });

  /// Counts of several medications, by id. All or nothing.
  Future<void> adjustStocks(Map<String, double> quantities);

  /// Someone counted what is at home: sets the stock to [quantity].
  Future<void> adjustStock(String medicationId, double quantity);

  /// "Enchi a caixinha": takes from the stock the doses of the next [days].
  Future<void> registerFill(String careRecipientId, int days);

  /// ANVISA products by name, active ingredient or barcode.
  Future<List<CmedProduct>> searchCmed(String query);

  /// Photo of the box. Returns where it was stored.
  Future<String> uploadPhoto(
    String careRecipientId,
    Uint8List bytes, {
    required String extension,
  });

  Future<Uint8List> downloadPhoto(String path);

  Future<void> deletePhoto(String path);
}
