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
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => _logIn();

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

  static const _caregivers = {
    'demo-maria': [
      Caregiver(userId: 'demo-hugo', name: 'Hugo', isAdmin: true),
      Caregiver(userId: 'demo-ana', name: 'Ana', isAdmin: false),
      Caregiver(userId: 'demo-bia', name: 'Bia', isAdmin: false),
      Caregiver(userId: 'demo-pedro', name: 'Pedro', isAdmin: false),
    ],
    'demo-joao': [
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
