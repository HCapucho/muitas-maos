import 'dart:async';

import 'package:muitas_maos/core/errors/app_exception.dart';
import 'package:muitas_maos/features/auth/data/app_user.dart';
import 'package:muitas_maos/features/auth/data/auth_repository.dart';
import 'package:muitas_maos/features/care_recipients/data/care_recipient.dart';
import 'package:muitas_maos/features/care_recipients/data/care_recipients_repository.dart';

const ana = AppUser(id: 'ana-id', email: 'ana@exemplo.com', name: 'Ana');

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.currentUser});

  @override
  AppUser? currentUser;

  final _changes = StreamController<AuthChange>.broadcast();

  /// When set, the next call fails with this message.
  String? failWith;

  void emit(AuthChange change) => _changes.add(change);

  @override
  Stream<AuthChange> get changes => _changes.stream;

  Future<void> _maybeFail() async {
    final message = failWith;
    if (message != null) throw AppException(message);
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      _maybeFail();

  @override
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    String? from,
  }) async {
    await _maybeFail();
    return signUpNeedsConfirmation;
  }

  bool signUpNeedsConfirmation = false;

  @override
  Future<void> resendConfirmation(String email, {String? from}) => _maybeFail();

  @override
  Future<bool> useEmailLink(EmailLinkType type, String tokenHash) async {
    await _maybeFail();
    return true;
  }

  @override
  Future<void> sendPasswordReset(String email) => _maybeFail();

  @override
  Future<void> updatePassword(String newPassword) => _maybeFail();

  @override
  Future<void> signOut() => _maybeFail();
}

class FakeCareRecipientsRepository implements CareRecipientsRepository {
  FakeCareRecipientsRepository({this.items = const []});

  List<CareRecipient> items;
  String? failWith;

  @override
  Future<List<CareRecipient>> fetchAll() async {
    final message = failWith;
    if (message != null) throw AppException(message);
    return items;
  }

  @override
  Future<CareRecipient> fetchById(String id) async =>
      items.firstWhere((item) => item.id == id);

  @override
  Future<List<Caregiver>> fetchCaregivers(String careRecipientId) async => [];

  @override
  Future<String> create({required String name, String? notes}) async =>
      'new-id';

  @override
  Future<void> update(String id, {required String name, String? notes}) async {}

  @override
  Future<void> delete(String id) async {}

  @override
  Future<void> setAdmin(
    String careRecipientId,
    String userId, {
    required bool isAdmin,
  }) async {}

  @override
  Future<void> removeCaregiver(String careRecipientId, String userId) async {}
}
