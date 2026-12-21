import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_errors.dart';
import 'invites_repository.dart';

class SupabaseInvitesRepository implements InvitesRepository {
  SupabaseInvitesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<String> create(String careRecipientId) => guardSupabase(() async {
    final row = await _client
        .from('tbl_convites')
        .insert({'id_pessoa_cuidada': careRecipientId})
        .select('cd_convite')
        .single();
    return row['cd_convite'] as String;
  });

  @override
  Future<String> accept(String code) => guardSupabase(
    () => _client.rpc<String>(
      'fn_aceitar_convite',
      params: {'p_cd_convite': code},
    ),
  );
}
