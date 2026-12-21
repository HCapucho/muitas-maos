import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/format/format.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/inputs.dart';
import '../../care_recipients/cubit/care_recipient_cubit.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../cubit/medications_cubit.dart';
import '../data/medication.dart';
import '../data/medications_repository.dart';
import '../data/pillbox.dart';

CareCircle _circle(BuildContext context) {
  final state = context.read<CareRecipientCubit>().state;
  return CareCircle(
    careRecipient: state.careRecipient,
    caregivers: state.caregivers,
    myId: context.read<AuthCubit>().state.user?.id,
  );
}

Future<void> _afterSave(
  BuildContext context,
  bool? saved,
  String message,
) async {
  if (saved != true || !context.mounted) return;
  await context.read<MedicationsCubit>().load(quiet: true);
  if (context.mounted) showMessage(context, message);
}

/// "Comprei": adds to the stock, with price and who paid.
Future<void> showPurchaseSheet(
  BuildContext context,
  Medication medication,
) async {
  final saved = await showAppSheet<bool>(
    context,
    _PurchaseSheet(
      medication: medication,
      repository: context.read<MedicationsRepository>(),
      circle: _circle(context),
    ),
  );
  if (context.mounted) await _afterSave(context, saved, 'Compra registrada.');
}

/// "Contei o que tem em casa": sets the stock to what was counted.
Future<void> showCountSheet(BuildContext context, Medication medication) async {
  final saved = await showAppSheet<bool>(
    context,
    _CountSheet(
      medication: medication,
      repository: context.read<MedicationsRepository>(),
    ),
  );
  if (context.mounted) await _afterSave(context, saved, 'Estoque atualizado.');
}

/// "Enchi a caixinha": takes the doses of the next days from the stock.
Future<void> showFillSheet(BuildContext context) async {
  final careRecipientId = context.read<CareRecipientCubit>().careRecipientId;
  final snapshot = context.read<MedicationsCubit>().state.data;
  if (snapshot == null) return;
  final saved = await showAppSheet<bool>(
    context,
    _FillSheet(
      careRecipientId: careRecipientId,
      snapshot: snapshot,
      repository: context.read<MedicationsRepository>(),
    ),
  );
  if (context.mounted) await _afterSave(context, saved, 'Caixinha registrada.');
}

class _PurchaseSheet extends StatefulWidget {
  const _PurchaseSheet({
    required this.medication,
    required this.repository,
    required this.circle,
  });

  final Medication medication;
  final MedicationsRepository repository;
  final CareCircle circle;

  @override
  State<_PurchaseSheet> createState() => _PurchaseSheetState();
}

/// Who paid: a caregiver id, or the person themself.
const _paidByPerson = '__pessoa__';

class _PurchaseSheetState extends State<_PurchaseSheet> {
  late double _amount = widget.medication.perBox == null ? 30 : 1;
  late String _payer = widget.circle.myId ?? _paidByPerson;
  final _price = TextEditingController();

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  double get _quantity {
    final perBox = widget.medication.perBox;
    return perBox == null ? _amount : _amount * perBox;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final medication = widget.medication;
    final perBox = medication.perBox;
    final circle = widget.circle;

    return SheetFrame(
      title: 'Comprei',
      subtitle: medication.fullName,
      submitLabel: 'Registrar compra',
      submitColor: AppColors.orange,
      onSubmit: () => widget.repository.registerPurchase(
        medication.id,
        quantity: _quantity,
        price: Format.parseNumber(_price.text),
        paidBy: _payer == _paidByPerson ? null : _payer,
        paidByCareRecipient: _payer == _paidByPerson,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    perBox == null ? 'Quantidade' : 'Caixas',
                    style: theme.textTheme.titleSmall,
                  ),
                  if (perBox != null)
                    Text(
                      '${medication.unit.amount(_quantity)} no total',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.inkSoft,
                      ),
                    ),
                ],
              ),
            ),
            QuantityStepper(
              value: _amount,
              min: 1,
              max: perBox == null ? 999 : 20,
              label: perBox == null
                  ? medication.unit.label
                  : (value) => value >= 2 ? 'caixas' : 'caixa',
              onChanged: (value) => setState(() => _amount = value),
            ),
          ],
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Quanto custou (opcional)',
            prefixText: r'R$ ',
          ),
        ),
        const SizedBox(height: 20),
        Text('Quem pagou', style: theme.textTheme.titleSmall),
        const SizedBox(height: 10),
        ChoicePills<String>(
          selected: _payer,
          onSelected: (value) => setState(() => _payer = value),
          options: [
            for (final caregiver in circle.caregivers)
              (caregiver.userId, circle.nameOf(caregiver.userId)),
            (_paidByPerson, circle.personName),
          ],
        ),
      ],
    );
  }
}

class _CountSheet extends StatefulWidget {
  const _CountSheet({required this.medication, required this.repository});

  final Medication medication;
  final MedicationsRepository repository;

  @override
  State<_CountSheet> createState() => _CountSheetState();
}

class _CountSheetState extends State<_CountSheet> {
  late final _count = TextEditingController(
    text: widget.medication.stock > 0
        ? Format.number(widget.medication.stock)
        : '',
  );
  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final medication = widget.medication;
    return SheetFrame(
      title: 'Contei o que tem em casa',
      subtitle:
          '${medication.fullName}. Some o que está nas caixas, fora da '
          'caixinha.',
      submitLabel: 'Salvar quantidade',
      onSubmit: () async {
        final value = Format.parseNumber(_count.text);
        if (value == null || value < 0) {
          throw const AppException('Informe quantos tem em casa.');
        }
        await widget.repository.adjustStock(medication.id, value);
      },
      children: [
        TextField(
          controller: _count,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Quantidade',
            suffixText: ' ${medication.unit.plural}',
          ),
        ),
      ],
    );
  }
}

class _FillSheet extends StatefulWidget {
  const _FillSheet({
    required this.careRecipientId,
    required this.snapshot,
    required this.repository,
  });

  final String careRecipientId;
  final MedicationsSnapshot snapshot;
  final MedicationsRepository repository;

  @override
  State<_FillSheet> createState() => _FillSheetState();
}

class _FillSheetState extends State<_FillSheet> {
  double _days = 7;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = Format.today();
    final days = _days.round();
    final lastDay = today.add(Duration(days: days - 1));
    final needed = neededForFill(widget.snapshot.medications, today, days);

    return SheetFrame(
      title: 'Enchi a caixinha',
      subtitle:
          'O que vai na caixinha sai do estoque de casa. '
          'De hoje até ${Format.relativeDay(lastDay).toLowerCase()}.',
      submitLabel: 'Registrar caixinha cheia',
      submitColor: AppColors.orange,
      onSubmit: () =>
          widget.repository.registerFill(widget.careRecipientId, days),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Para quantos dias',
                style: theme.textTheme.titleSmall,
              ),
            ),
            QuantityStepper(
              value: _days,
              min: 1,
              max: 31,
              label: (value) => value >= 2 ? 'dias' : 'dia',
              onChanged: (value) => setState(() => _days = value),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('Separe', style: theme.textTheme.titleSmall),
              ),
              if (needed.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Nenhum medicamento com horário nesses dias.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              for (final item in needed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.medication.fullName,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (item.medication.stock < item.quantity)
                              Text(
                                item.medication.stock <= 0
                                    ? 'Não tem em casa'
                                    : 'Só tem ${Format.quantity(item.medication.stock)} em casa',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.danger,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        item.medication.unit.amount(item.quantity),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.teal,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
