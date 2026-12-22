import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_errors.dart';
import '../../../core/format/format.dart';
import '../../../core/storage/supabase_photo_storage.dart';
import 'medication.dart';
import 'medications_repository.dart';

class SupabaseMedicationsRepository implements MedicationsRepository {
  SupabaseMedicationsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<MedicationsSnapshot> fetchAll(String careRecipientId) =>
      guardSupabase(() async {
        final medicationsQuery = _client
            .from('tbl_medicamentos')
            .select(
              'id, ds_medicamento, ds_principio_ativo, ds_apresentacao, '
              'tp_unidade, qt_por_caixa, cd_ggrem, fl_ativo, ds_observacao, '
              'dt_criado_em, ds_caminho_foto, '
              'doses:tbl_doses(tp_periodo, qt_dose, nr_dia_semana)',
            )
            .eq('id_pessoa_cuidada', careRecipientId)
            .order('ds_medicamento');
        final stockQuery = _client
            .from('vw_estoques_medicamentos')
            .select('id_medicamento, qt_estoque')
            .eq('id_pessoa_cuidada', careRecipientId);
        final fillQuery = _client
            .from('vw_caixinhas')
            .select('dt_enchimento, id_enchido_por, nr_dias, dt_cheia_ate')
            .eq('id_pessoa_cuidada', careRecipientId)
            .maybeSingle();

        final results = await Future.wait<Object?>([
          medicationsQuery,
          stockQuery,
          fillQuery,
        ]);
        final rows = results[0]! as List<Map<String, dynamic>>;
        final stockRows = results[1]! as List<Map<String, dynamic>>;
        final fillRow = results[2] as Map<String, dynamic>?;

        final stock = {
          for (final row in stockRows)
            row['id_medicamento'] as String: _toDouble(row['qt_estoque']),
        };

        return MedicationsSnapshot(
          medications: [
            for (final row in rows) _toMedication(row, stock[row['id']] ?? 0),
          ],
          lastFill: fillRow == null
              ? null
              : PillboxFill(
                  filledAt: DateTime.parse(fillRow['dt_enchimento'] as String)
                      .toLocal(),
                  filledBy: fillRow['id_enchido_por'] as String?,
                  days: fillRow['nr_dias'] as int,
                  fullUntil: DateTime.parse(fillRow['dt_cheia_ate'] as String),
                ),
        );
      });

  @override
  Future<String> create(String careRecipientId, MedicationDraft draft) =>
      guardSupabase(() async {
        final row = await _client
            .from('tbl_medicamentos')
            .insert({'id_pessoa_cuidada': careRecipientId, ..._columns(draft)})
            .select('id')
            .single();
        final id = row['id'] as String;
        await _saveDoses(id, draft.doses);
        final initialStock = draft.initialStock;
        if (initialStock != null) {
          await _client.rpc<void>(
            'fn_ajustar_estoque',
            params: {'p_id_medicamento': id, 'p_qt_atual': initialStock},
          );
        }
        return id;
      });

  @override
  Future<void> update(String medicationId, MedicationDraft draft) =>
      guardSupabase(() async {
        await _client
            .from('tbl_medicamentos')
            .update(_columns(draft))
            .eq('id', medicationId);
        await _saveDoses(medicationId, draft.doses);
      });

  @override
  Future<void> setActive(String medicationId, {required bool active}) =>
      guardSupabase(
        () => _client
            .from('tbl_medicamentos')
            .update({'fl_ativo': active})
            .eq('id', medicationId),
      );

  @override
  Future<void> registerPurchase(
    String medicationId, {
    required double quantity,
    double? price,
    String? paidBy,
    bool paidByCareRecipient = false,
  }) => guardSupabase(
    () => _client.rpc<void>(
      'fn_registrar_compra',
      params: {
        'p_id_medicamento': medicationId,
        'p_qt_compra': quantity,
        'p_vl_compra': price,
        'p_id_pago_por': paidByCareRecipient ? null : paidBy,
        'p_fl_pago_pela_pessoa': paidByCareRecipient,
      },
    ),
  );

  @override
  Future<void> registerPurchases(
    List<Purchase> purchases, {
    String? paidBy,
    bool paidByCareRecipient = false,
  }) => guardSupabase(
    () => _client.rpc<void>(
      'fn_registrar_compras',
      params: {
        'p_compras': [
          for (final purchase in purchases)
            {
              'id_medicamento': purchase.medicationId,
              'qt_compra': purchase.quantity,
              'vl_compra': purchase.price,
            },
        ],
        'p_id_pago_por': paidByCareRecipient ? null : paidBy,
        'p_fl_pago_pela_pessoa': paidByCareRecipient,
      },
    ),
  );

  @override
  Future<void> adjustStocks(Map<String, double> quantities) => guardSupabase(
    () => _client.rpc<void>(
      'fn_ajustar_estoques',
      params: {
        'p_contagens': [
          for (final MapEntry(key: id, value: quantity) in quantities.entries)
            {'id_medicamento': id, 'qt_atual': quantity},
        ],
      },
    ),
  );

  @override
  Future<void> adjustStock(String medicationId, double quantity) =>
      guardSupabase(
        () => _client.rpc<void>(
          'fn_ajustar_estoque',
          params: {'p_id_medicamento': medicationId, 'p_qt_atual': quantity},
        ),
      );

  @override
  Future<void> registerFill(String careRecipientId, int days) => guardSupabase(
    () => _client.rpc<void>(
      'fn_registrar_enchimento',
      params: {'p_id_pessoa_cuidada': careRecipientId, 'p_nr_dias': days},
    ),
  );

  @override
  Future<List<CmedProduct>> searchCmed(String query) => guardSupabase(() async {
    final text = Format.plain(query.trim());
    if (text.length < 3) return const [];

    var request = _client
        .from('tbl_medicamentos_cmed')
        .select(
          'cd_ggrem, ds_produto, ds_substancia, ds_apresentacao, '
          'nm_laboratorio, ds_tipo_produto',
        );
    final digits = text.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 8 && digits.length == text.length) {
      request = request.contains('cd_ean', [digits]);
    } else {
      for (final word in text.split(RegExp(r'\s+'))) {
        if (word.length >= 2) {
          request = request.ilike('ds_busca', '%$word%');
        }
      }
    }
    final rows = await request
        .eq('fl_restricao_hospitalar', false)
        .order('ds_produto')
        .order('ds_apresentacao')
        .limit(40);
    return [
      for (final row in rows)
        CmedProduct(
          code: row['cd_ggrem'] as String,
          product: row['ds_produto'] as String,
          substance: row['ds_substancia'] as String,
          presentation: row['ds_apresentacao'] as String,
          laboratory: row['nm_laboratorio'] as String,
          type: row['ds_tipo_produto'] as String?,
        ),
    ];
  });

  late final _photos = SupabasePhotoStorage(_client, 'medicamentos');

  @override
  Future<String> uploadPhoto(
    String careRecipientId,
    Uint8List bytes, {
    required String extension,
  }) => _photos.upload(careRecipientId, bytes, extension: extension);

  @override
  Future<Uint8List> downloadPhoto(String path) => _photos.download(path);

  @override
  Future<void> deletePhoto(String path) => _photos.delete(path);

  Future<void> _saveDoses(String medicationId, List<Dose> doses) =>
      _client.rpc<void>(
        'fn_salvar_doses',
        params: {
          'p_id_medicamento': medicationId,
          'p_doses': [
            for (final dose in doses)
              {
                'tp_periodo': dose.period.code,
                'qt_dose': dose.quantity,
                'nr_dia_semana': dose.weekdays.toList()..sort(),
              },
          ],
        },
      );

  static Map<String, Object?> _columns(MedicationDraft draft) => {
    'ds_medicamento': draft.name.trim(),
    'ds_apresentacao': _blankToNull(draft.strength),
    'ds_principio_ativo': _blankToNull(draft.activeIngredient),
    'tp_unidade': draft.unit.code,
    'qt_por_caixa': draft.perBox,
    'cd_ggrem': draft.cmedCode,
    'ds_observacao': _blankToNull(draft.notes),
    'ds_caminho_foto': draft.photoPath,
  };

  static String? _blankToNull(String? text) {
    final trimmed = text?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static double _toDouble(Object? value) => switch (value) {
    num number => number.toDouble(),
    String text => double.tryParse(text) ?? 0,
    _ => 0,
  };

  static Medication _toMedication(Map<String, dynamic> row, double stock) {
    final doses =
        (row['doses'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(
              (dose) => Dose(
                period: Period.fromCode(dose['tp_periodo'] as String),
                quantity: _toDouble(dose['qt_dose']),
                weekdays: (dose['nr_dia_semana'] as List<dynamic>)
                    .cast<int>()
                    .toSet(),
              ),
            )
            .toList()
          ..sort((a, b) => a.period.index.compareTo(b.period.index));
    return Medication(
      id: row['id'] as String,
      name: row['ds_medicamento'] as String,
      strength: row['ds_apresentacao'] as String?,
      activeIngredient: row['ds_principio_ativo'] as String?,
      unit: MedicationUnit.fromCode(row['tp_unidade'] as String),
      perBox: row['qt_por_caixa'] == null
          ? null
          : _toDouble(row['qt_por_caixa']),
      cmedCode: row['cd_ggrem'] as String?,
      active: row['fl_ativo'] as bool,
      notes: row['ds_observacao'] as String?,
      doses: doses,
      stock: stock,
      createdAt: DateTime.parse(row['dt_criado_em'] as String).toLocal(),
      photoPath: row['ds_caminho_foto'] as String?,
    );
  }
}
