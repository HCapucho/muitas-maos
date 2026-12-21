import 'package:equatable/equatable.dart';

/// A person the family takes care of (tbl_pessoas_cuidadas).
class CareRecipient extends Equatable {
  const CareRecipient({
    required this.id,
    required this.name,
    this.notes,
    required this.isAdmin,
    this.caregiverCount = 1,
  });

  final String id;
  final String name;
  final String? notes;

  /// The logged user is the admin of this person (created it).
  final bool isAdmin;

  /// How many people take care of this person, the logged user included.
  final int caregiverCount;

  @override
  List<Object?> get props => [id, name, notes, isAdmin, caregiverCount];
}

/// Someone who takes care of a person (tbl_cuidadores + tbl_usuarios).
class Caregiver extends Equatable {
  const Caregiver({
    required this.userId,
    required this.name,
    required this.isAdmin,
  });

  final String userId;
  final String name;
  final bool isAdmin;

  @override
  List<Object?> get props => [userId, name, isAdmin];
}
