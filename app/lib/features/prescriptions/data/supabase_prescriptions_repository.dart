import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_errors.dart';
import 'prescription.dart';
import 'prescriptions_repository.dart';

class SupabasePrescriptionsRepository implements PrescriptionsRepository {
  SupabasePrescriptionsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Prescription>> fetchAll(String careRecipientId) =>
      guardSupabase(() async {
        final rows = await _client
            .from('tbl_receitas')
            .select(
              'id, nm_medico, dt_emissao, dt_validade, ds_observacao, '
              'medicamentos:crz_receitas_medicamentos(id_medicamento)',
            )
            .eq('id_pessoa_cuidada', careRecipientId)
            .order('dt_emissao', ascending: false, nullsFirst: false)
            .order('dt_criado_em', ascending: false);
        return [
          for (final row in rows)
            Prescription(
              id: row['id'] as String,
              doctor: row['nm_medico'] as String?,
              issuedOn: _date(row['dt_emissao']),
              validUntil: _date(row['dt_validade']),
              notes: row['ds_observacao'] as String?,
              medicationIds: [
                for (final link in row['medicamentos'] as List<dynamic>)
                  (link as Map<String, dynamic>)['id_medicamento'] as String,
              ],
            ),
        ];
      });

  @override
  Future<String> save(
    String careRecipientId,
    PrescriptionDraft draft, {
    String? prescriptionId,
  }) => guardSupabase(() async {
    final id = await _client.rpc<String>(
      'fn_salvar_receita',
      params: {
        'p_id_pessoa_cuidada': careRecipientId,
        'p_id_receita': prescriptionId,
        'p_nm_medico': _blankToNull(draft.doctor),
        'p_dt_emissao': _dateText(draft.issuedOn),
        'p_dt_validade': _dateText(draft.validUntil),
        'p_ds_observacao': _blankToNull(draft.notes),
        'p_id_medicamentos': draft.medicationIds,
      },
    );
    return id;
  });

  @override
  Future<void> delete(String prescriptionId) => guardSupabase(
    () => _client.from('tbl_receitas').delete().eq('id', prescriptionId),
  );

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String);

  static String? _dateText(DateTime? date) => date == null
      ? null
      : '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}';

  static String? _blankToNull(String? text) {
    final trimmed = text?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
