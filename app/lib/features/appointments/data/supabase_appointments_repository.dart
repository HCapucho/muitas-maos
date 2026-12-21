import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_errors.dart';
import 'appointment.dart';
import 'appointments_repository.dart';

class SupabaseAppointmentsRepository implements AppointmentsRepository {
  SupabaseAppointmentsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Appointment>> fetchAll(String careRecipientId) =>
      guardSupabase(() async {
        final rows = await _client
            .from('tbl_compromissos')
            .select(
              'id, tp_compromisso, ds_compromisso, ds_local, dt_compromisso, '
              'id_acompanhante, tp_situacao, ds_observacao',
            )
            .eq('id_pessoa_cuidada', careRecipientId)
            .order('dt_compromisso');
        return [
          for (final row in rows)
            Appointment(
              id: row['id'] as String,
              type: AppointmentType.fromCode(row['tp_compromisso'] as String),
              title: row['ds_compromisso'] as String,
              place: row['ds_local'] as String?,
              dateTime: DateTime.parse(row['dt_compromisso'] as String)
                  .toLocal(),
              companionId: row['id_acompanhante'] as String?,
              status: AppointmentStatus.fromCode(row['tp_situacao'] as String),
              notes: row['ds_observacao'] as String?,
            ),
        ];
      });

  @override
  Future<String> create(String careRecipientId, AppointmentDraft draft) =>
      guardSupabase(() async {
        final row = await _client
            .from('tbl_compromissos')
            .insert({'id_pessoa_cuidada': careRecipientId, ..._columns(draft)})
            .select('id')
            .single();
        return row['id'] as String;
      });

  @override
  Future<void> update(String appointmentId, AppointmentDraft draft) =>
      guardSupabase(
        () => _client
            .from('tbl_compromissos')
            .update(_columns(draft))
            .eq('id', appointmentId),
      );

  @override
  Future<void> setCompanion(String appointmentId, String? userId) =>
      guardSupabase(
        () => _client
            .from('tbl_compromissos')
            .update({'id_acompanhante': userId})
            .eq('id', appointmentId),
      );

  @override
  Future<void> setStatus(String appointmentId, AppointmentStatus status) =>
      guardSupabase(
        () => _client
            .from('tbl_compromissos')
            .update({'tp_situacao': status.code})
            .eq('id', appointmentId),
      );

  @override
  Future<void> delete(String appointmentId) => guardSupabase(
    () => _client.from('tbl_compromissos').delete().eq('id', appointmentId),
  );

  static Map<String, Object?> _columns(AppointmentDraft draft) => {
    'tp_compromisso': draft.type.code,
    'ds_compromisso': draft.title.trim(),
    'ds_local': _blankToNull(draft.place),
    'dt_compromisso': draft.dateTime.toUtc().toIso8601String(),
    'id_acompanhante': draft.companionId,
    'ds_observacao': _blankToNull(draft.notes),
  };

  static String? _blankToNull(String? text) {
    final trimmed = text?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
