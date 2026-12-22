import 'dart:async';

import '../core/errors/app_exception.dart';
import '../features/auth/data/app_user.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/care_recipients/data/care_recipient.dart';
import '../features/care_recipients/data/care_recipients_repository.dart';
import '../features/invites/data/invites_repository.dart';

/// In-memory data to see the app without Supabase (lib/main_demo.dart).
/// Any e-mail and password log in.
const _delay = Duration(milliseconds: 700);

const _me = AppUser(id: 'demo-hugo', email: 'hugo@exemplo.com', name: 'Hugo');

class DemoAuthRepository implements AuthRepository {
  final _changes = StreamController<AuthChange>.broadcast();

  @override
  AppUser? currentUser;

  @override
  Stream<AuthChange> get changes => _changes.stream;

  Future<void> _logIn() async {
    await Future<void>.delayed(_delay);
    currentUser = _me;
    _changes.add(const AuthChange(user: _me));
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (password == 'errada') {
      await Future<void>.delayed(_delay);
      throw const AppException('E-mail ou senha incorretos.');
    }
    await _logIn();
  }

  @override
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    String? from,
  }) async {
    await Future<void>.delayed(_delay);
    return true;
  }

  @override
  Future<void> resendConfirmation(String email, {String? from}) =>
      Future.delayed(_delay);

  @override
  Future<bool> useEmailLink(EmailLinkType type, String tokenHash) async {
    await Future<void>.delayed(_delay);
    if (tokenHash == 'vencido') {
      throw const AppException(
        'Este link já foi usado ou venceu. Peça um novo.',
      );
    }
    currentUser = _me;
    _changes.add(
      AuthChange(user: _me, isPasswordRecovery: type == EmailLinkType.recovery),
    );
    return true;
  }

  @override
  Future<void> sendPasswordReset(String email) => Future.delayed(_delay);

  @override
  Future<void> updatePassword(String newPassword) => Future.delayed(_delay);

  @override
  Future<void> signOut() async {
    currentUser = null;
    _changes.add(const AuthChange());
  }
}

class DemoCareRecipientsRepository implements CareRecipientsRepository {
  final _items = <CareRecipient>[
    const CareRecipient(
      id: 'demo-maria',
      name: 'Dona Maria',
      notes: 'Alérgica a dipirona. Toma os remédios sozinha.',
      isAdmin: true,
      caregiverCount: 4,
    ),
    const CareRecipient(
      id: 'demo-joao',
      name: 'Seu João',
      isAdmin: false,
      caregiverCount: 2,
    ),
  ];

  final _caregivers = <String, List<Caregiver>>{
    'demo-maria': const [
      Caregiver(userId: 'demo-hugo', name: 'Hugo', isAdmin: true),
      Caregiver(userId: 'demo-ana', name: 'Ana', isAdmin: false),
      Caregiver(userId: 'demo-bia', name: 'Bia', isAdmin: false),
      Caregiver(userId: 'demo-pedro', name: 'Pedro', isAdmin: false),
    ],
    'demo-joao': const [
      Caregiver(userId: 'demo-ana', name: 'Ana', isAdmin: true),
      Caregiver(userId: 'demo-hugo', name: 'Hugo', isAdmin: false),
    ],
  };

  @override
  Future<List<CareRecipient>> fetchAll() async {
    await Future<void>.delayed(_delay);
    return List.of(_items);
  }

  @override
  Future<CareRecipient> fetchById(String id) async {
    await Future<void>.delayed(_delay);
    return _items.firstWhere((item) => item.id == id);
  }

  @override
  Future<List<Caregiver>> fetchCaregivers(String careRecipientId) async =>
      _caregivers[careRecipientId] ??
      [Caregiver(userId: _me.id, name: _me.name, isAdmin: true)];

  @override
  Future<String> create({required String name, String? notes}) async {
    await Future<void>.delayed(_delay);
    final id = 'demo-${_items.length + 1}';
    _items.add(
      CareRecipient(
        id: id,
        name: name.trim(),
        notes: (notes == null || notes.trim().isEmpty) ? null : notes.trim(),
        isAdmin: true,
      ),
    );
    return id;
  }

  void _replace(String id, {String? name, String? notes, bool keep = true}) {
    final index = _items.indexWhere((item) => item.id == id);
    final old = _items[index];
    final caregivers = _caregivers[id];
    _items[index] = CareRecipient(
      id: id,
      name: name ?? old.name,
      notes: keep ? old.notes : notes,
      isAdmin:
          caregivers?.any((c) => c.userId == _me.id && c.isAdmin) ??
          old.isAdmin,
      caregiverCount: caregivers?.length ?? old.caregiverCount,
    );
  }

  void _requireAdmin(List<Caregiver> caregivers) {
    if (!caregivers.any((caregiver) => caregiver.isAdmin)) {
      throw const AppException(
        'É preciso ter alguém na administração. Passe a administração para '
        'outra pessoa antes.',
      );
    }
  }

  @override
  Future<void> update(String id, {required String name, String? notes}) async {
    await Future<void>.delayed(_delay);
    final trimmed = notes?.trim() ?? '';
    _replace(
      id,
      name: name.trim(),
      notes: trimmed.isEmpty ? null : trimmed,
      keep: false,
    );
  }

  @override
  Future<void> delete(String id) async {
    await Future<void>.delayed(_delay);
    _items.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> setAdmin(
    String careRecipientId,
    String userId, {
    required bool isAdmin,
  }) async {
    await Future<void>.delayed(_delay);
    final next = [
      for (final c in await fetchCaregivers(careRecipientId))
        c.userId == userId
            ? Caregiver(userId: c.userId, name: c.name, isAdmin: isAdmin)
            : c,
    ];
    _requireAdmin(next);
    _caregivers[careRecipientId] = next;
    _replace(careRecipientId);
  }

  @override
  Future<void> removeCaregiver(String careRecipientId, String userId) async {
    await Future<void>.delayed(_delay);
    final next = [
      for (final c in await fetchCaregivers(careRecipientId))
        if (c.userId != userId) c,
    ];
    _requireAdmin(next);
    _caregivers[careRecipientId] = next;
    if (userId == _me.id) {
      _items.removeWhere((item) => item.id == careRecipientId);
    } else {
      _replace(careRecipientId);
    }
  }
}

class DemoInvitesRepository implements InvitesRepository {
  @override
  Future<String> create(String careRecipientId) async {
    await Future<void>.delayed(_delay);
    return 'exemplo123';
  }

  @override
  Future<String> accept(String code) async {
    await Future<void>.delayed(_delay);
    return 'demo-maria';
  }
}
