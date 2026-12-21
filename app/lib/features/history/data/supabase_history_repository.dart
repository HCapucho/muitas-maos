import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_errors.dart';
import 'care_action.dart';
import 'history_repository.dart';

class SupabaseHistoryRepository implements HistoryRepository {
  SupabaseHistoryRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<CareAction>> fetch(
    String careRecipientId, {
    String? medicationId,
    int limit = 100,
  }) => guardSupabase(() async {
    var query = _client
        .from('tbl_acoes')
        .select(
          'id, tp_acao, id_medicamento, nr_dias, vl_compra, id_pago_por, '
          'fl_pago_pela_pessoa, js_detalhe, dt_criado_em, id_criado_por, '
          'medicamento:tbl_medicamentos!tbl_acoes_id_medicamento_fkey'
          '(ds_medicamento), '
          'movimentos:tbl_movimentos_estoque(qt_movimento)',
        )
        .eq('id_pessoa_cuidada', careRecipientId);
    if (medicationId != null) {
      query = query.eq('id_medicamento', medicationId);
    }
    final rows = await query
        .order('dt_criado_em', ascending: false)
        .limit(limit);

    return [
      for (final row in rows)
        CareAction(
          id: row['id'] as String,
          type: CareActionType.fromCode(row['tp_acao'] as String),
          at: DateTime.parse(row['dt_criado_em'] as String).toLocal(),
          byUserId: row['id_criado_por'] as String?,
          medicationId: row['id_medicamento'] as String?,
          medicationName:
              (row['medicamento'] as Map<String, dynamic>?)?['ds_medicamento']
                  as String? ??
              (row['js_detalhe'] as Map<String, dynamic>?)?['ds_medicamento']
                  as String?,
          days: row['nr_dias'] as int?,
          price: (row['vl_compra'] as num?)?.toDouble(),
          paidBy: row['id_pago_por'] as String?,
          paidByCareRecipient: row['fl_pago_pela_pessoa'] as bool,
          quantity: _sum(row['movimentos'] as List<dynamic>),
          detail: (row['js_detalhe'] as Map<String, dynamic>?) ?? const {},
        ),
    ];
  });

  static double? _sum(List<dynamic> movements) {
    if (movements.isEmpty) return null;
    return movements.fold<double>(
      0,
      (sum, row) =>
          sum + ((row as Map<String, dynamic>)['qt_movimento'] as num),
    );
  }
}
