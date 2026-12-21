abstract interface class InvitesRepository {
  /// Creates a single-use invite (valid for 7 days). Returns its code.
  Future<String> create(String careRecipientId);

  /// Uses the invite: the logged user starts taking care of the person.
  /// Returns the person's id.
  Future<String> accept(String code);
}
