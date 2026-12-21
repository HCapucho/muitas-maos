import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/supabase_errors.dart';
import 'care_recipient.dart';
import 'care_recipients_repository.dart';

class SupabaseCareRecipientsRepository implements CareRecipientsRepository {
  SupabaseCareRecipientsRepository(this._client);

  final SupabaseClient _client;

  static const _careRecipientColumns =
      'tp_papel, pessoa:tbl_pessoas_cuidadas!inner('
      'id, nm_pessoa_cuidada, ds_observacao, '
      'cuidadores:tbl_cuidadores(count))';

  String get _userId => _client.auth.currentUser!.id;

  @override
  Future<List<CareRecipient>> fetchAll() => guardSupabase(() async {
    final rows = await _client
        .from('tbl_cuidadores')
        .select(_careRecipientColumns)
        .eq('id_usuario', _userId);
    return rows.map(_toCareRecipient).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  });

  @override
  Future<CareRecipient> fetchById(String id) => guardSupabase(() async {
    final row = await _client
        .from('tbl_cuidadores')
        .select(_careRecipientColumns)
        .eq('id_usuario', _userId)
        .eq('id_pessoa_cuidada', id)
        .maybeSingle();
    if (row == null) throw const AppException('Pessoa não encontrada.');
    return _toCareRecipient(row);
  });

  @override
  Future<List<Caregiver>> fetchCaregivers(String careRecipientId) =>
      guardSupabase(() async {
        final rows = await _client
            .from('tbl_cuidadores')
            .select(
              'id_usuario, tp_papel, '
              'usuario:tbl_usuarios!tbl_cuidadores_id_usuario_fkey(nm_usuario)',
            )
            .eq('id_pessoa_cuidada', careRecipientId);
        final caregivers = rows
            .map(
              (row) => Caregiver(
                userId: row['id_usuario'] as String,
                name:
                    (row['usuario'] as Map<String, dynamic>)['nm_usuario']
                        as String,
                isAdmin: row['tp_papel'] == 'admin',
              ),
            )
            .toList();
        caregivers.sort((a, b) {
          if (a.isAdmin != b.isAdmin) return a.isAdmin ? -1 : 1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
        return caregivers;
      });

  @override
  Future<String> create({required String name, String? notes}) =>
      guardSupabase(() async {
        final trimmedNotes = notes?.trim();
        final id = await _client.rpc<String>(
          'fn_criar_pessoa_cuidada',
          params: {
            'p_nm_pessoa_cuidada': name.trim(),
            'p_ds_observacao': (trimmedNotes == null || trimmedNotes.isEmpty)
                ? null
                : trimmedNotes,
          },
        );
        return id;
      });

  static CareRecipient _toCareRecipient(Map<String, dynamic> row) {
    final person = row['pessoa'] as Map<String, dynamic>;
    // The embedded count comes as [{count: n}].
    final counts = person['cuidadores'] as List<dynamic>? ?? const [];
    return CareRecipient(
      id: person['id'] as String,
      name: person['nm_pessoa_cuidada'] as String,
      notes: person['ds_observacao'] as String?,
      isAdmin: row['tp_papel'] == 'admin',
      caregiverCount: counts.isEmpty
          ? 1
          : (counts.first as Map<String, dynamic>)['count'] as int,
    );
  }
}
