import 'package:equatable/equatable.dart';

/// Kinds of things people do (tp_acao).
enum CareActionType {
  fill('enchimento'),
  purchase('compra'),
  stockAdjustment('ajuste_estoque'),
  medicationAdded('medicamento_cadastrado'),
  medicationChanged('medicamento_alterado'),
  medicationSuspended('medicamento_suspenso'),
  prescriptionAdded('receita_cadastrada'),
  appointmentScheduled('compromisso_agendado'),
  appointmentChanged('compromisso_alterado'),
  caregiverJoined('cuidador_entrou');

  const CareActionType(this.code);

  final String code;

  static CareActionType fromCode(String code) =>
      values.firstWhere((type) => type.code == code);
}

/// One entry of the history (tbl_acoes): who did what, and when.
class CareAction extends Equatable {
  const CareAction({
    required this.id,
    required this.type,
    required this.at,
    this.byUserId,
    this.medicationId,
    this.medicationName,
    this.days,
    this.price,
    this.paidBy,
    this.paidByCareRecipient = false,
    this.quantity,
    this.detail = const {},
  });

  final String id;
  final CareActionType type;
  final DateTime at;
  final String? byUserId;
  final String? medicationId;
  final String? medicationName;

  /// Fill: for how many days.
  final int? days;

  /// Purchase: price, who paid.
  final double? price;
  final String? paidBy;
  final bool paidByCareRecipient;

  /// Purchase or adjustment: how much entered or left the stock.
  final double? quantity;

  /// Before and after of a change, notes (js_detalhe).
  final Map<String, dynamic> detail;

  @override
  List<Object?> get props => [id];
}
