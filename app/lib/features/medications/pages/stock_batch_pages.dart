import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/format/format.dart';
import '../../../core/state/submit_cubit.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/inputs.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/submit_button.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../cubit/medications_cubit.dart';
import '../data/medication.dart';
import '../data/medications_repository.dart';
import '../widgets/medication_visuals.dart';
import '../widgets/stock_sheets.dart' show paidByPerson;

/// "Comprei" for several medications at once.
class BatchPurchasePage extends StatefulWidget {
  const BatchPurchasePage({super.key});

  @override
  State<BatchPurchasePage> createState() => _BatchPurchasePageState();
}

class _BatchPurchasePageState extends State<BatchPurchasePage> {
  /// Boxes by medication; or units, when the box size is unknown.
  final _boxes = <String, double>{};
  final _units = <String, TextEditingController>{};
  final _prices = <String, TextEditingController>{};
  String? _payer;

  @override
  void dispose() {
    for (final controller in [..._units.values, ..._prices.values]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _isChosen(Medication medication) => medication.perBox == null
      ? _text(_units, medication).text.trim().isNotEmpty
      : (_boxes[medication.id] ?? 0) > 0;

  Future<void> _save(List<Medication> medications, String payer) async {
    final purchases = <Purchase>[];
    for (final medication in medications.where(_isChosen)) {
      final perBox = medication.perBox;
      purchases.add((
        medicationId: medication.id,
        quantity: perBox == null
            ? _parse(_text(_units, medication), medication, min: 0.01)
            : _boxes[medication.id]! * perBox,
        price: _text(_prices, medication).text.trim().isEmpty
            ? null
            : _parse(_text(_prices, medication), medication),
      ));
    }
    if (purchases.isEmpty) {
      throw const AppException('Marque o que você comprou.');
    }
    await context.read<MedicationsRepository>().registerPurchases(
      purchases,
      paidBy: payer == paidByPerson ? null : payer,
      paidByCareRecipient: payer == paidByPerson,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final circle = CareCircle.of(context);
    final payer = _payer ?? circle.myId ?? paidByPerson;

    return _BatchPage(
      title: 'Comprei',
      hint: 'Marque as caixas de cada um. O que ficar em zero não muda.',
      submitLabel: 'Registrar compras',
      savedMessage: 'Compras registradas.',
      onSubmit: (medications) => _save(medications, payer),
      rowBuilder: (medication) {
        final perBox = medication.perBox;
        final boxes = _boxes[medication.id] ?? 0;
        return Column(
          children: [
            Row(
              children: [
                Expanded(child: _NameAndStock(medication: medication)),
                const SizedBox(width: 8),
                if (perBox == null)
                  SizedBox(
                    width: 130,
                    child: _NumberField(
                      controller: _text(_units, medication),
                      label: 'Quantos',
                      onChanged: (_) => setState(() {}),
                    ),
                  )
                else
                  QuantityStepper(
                    value: boxes,
                    max: 20,
                    label: (value) => value == 1 ? 'caixa' : 'caixas',
                    onChanged: (value) =>
                        setState(() => _boxes[medication.id] = value),
                  ),
              ],
            ),
            if (_isChosen(medication)) ...[
              const SizedBox(height: 12),
              _NumberField(
                controller: _text(_prices, medication),
                label: perBox == null
                    ? 'Quanto custou (opcional)'
                    : 'Quanto custou tudo (opcional)',
                prefix: r'R$ ',
              ),
            ],
          ],
        );
      },
      footer: [
        Text('Quem pagou', style: theme.textTheme.titleSmall),
        const SizedBox(height: 10),
        ChoicePills<String>(
          selected: payer,
          onSelected: (value) => setState(() => _payer = value),
          options: [
            for (final caregiver in circle.caregivers)
              (caregiver.userId, circle.nameOf(caregiver.userId)),
            (paidByPerson, circle.personName),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// "Contei" for several medications at once.
class BatchCountPage extends StatefulWidget {
  const BatchCountPage({super.key});

  @override
  State<BatchCountPage> createState() => _BatchCountPageState();
}

class _BatchCountPageState extends State<BatchCountPage> {
  final _counts = <String, TextEditingController>{};

  @override
  void dispose() {
    for (final controller in _counts.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save(List<Medication> medications) async {
    final counted = {
      for (final medication in medications)
        if (_text(_counts, medication).text.trim().isNotEmpty)
          medication.id: _parse(_text(_counts, medication), medication),
    };
    if (counted.isEmpty) {
      throw const AppException('Preencha a quantidade de pelo menos um.');
    }
    await context.read<MedicationsRepository>().adjustStocks(counted);
  }

  @override
  Widget build(BuildContext context) {
    return _BatchPage(
      title: 'Contei',
      hint:
          'Quanto tem de cada um nas caixas, fora da caixinha. O que ficar em '
          'branco não muda.',
      submitLabel: 'Salvar quantidades',
      savedMessage: 'Estoque atualizado.',
      onSubmit: _save,
      rowBuilder: (medication) => Row(
        children: [
          Expanded(child: _NameAndStock(medication: medication)),
          const SizedBox(width: 12),
          SizedBox(
            width: 130,
            child: _NumberField(
              controller: _text(_counts, medication),
              label: 'Quantos',
            ),
          ),
        ],
      ),
    );
  }
}

TextEditingController _text(
  Map<String, TextEditingController> controllers,
  Medication medication,
) => controllers.putIfAbsent(medication.id, TextEditingController.new);

double _parse(
  TextEditingController controller,
  Medication medication, {
  double min = 0,
}) {
  final value = Format.parseNumber(controller.text);
  if (value == null || value < min) {
    throw AppException('Confira o número de ${medication.fullName}.');
  }
  return value;
}

/// List of the medications in use, one row each, and a single save button.
class _BatchPage extends StatelessWidget {
  const _BatchPage({
    required this.title,
    required this.hint,
    required this.submitLabel,
    required this.savedMessage,
    required this.onSubmit,
    required this.rowBuilder,
    this.footer = const [],
  });

  final String title;
  final String hint;
  final String submitLabel;
  final String savedMessage;
  final Future<void> Function(List<Medication> medications) onSubmit;
  final Widget Function(Medication medication) rowBuilder;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MedicationsCubit>().state;
    final medications = state.data?.active;
    final back = '${context.personPath}/medicamentos';

    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: HeaderPage(
        leading: HeaderBackButton(onPressed: () => context.go(back)),
        title: title,
        heroHeight: 84,
        hero: SectionHero(
          title: title,
          context: CareCircle.of(context).personName,
        ),
        slivers: [
          if (medications == null && state.status == LoadStatus.failure)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                title: 'Não foi possível carregar',
                message: state.errorMessage ?? 'Verifique sua conexão.',
                action: 'Tentar de novo',
                onAction: () => context.read<MedicationsCubit>().load(),
              ),
            )
          else if (medications == null)
            const SliverContent(
              sliver: SliverToBoxAdapter(child: SkeletonBox(height: 240)),
            )
          else if (medications.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                title: 'Nenhum medicamento em uso',
                message: 'Cadastre os medicamentos primeiro.',
                action: 'Ver medicamentos',
                onAction: () => context.go(back),
              ),
            )
          else
            SliverContent(
              top: 8,
              sliver: SliverList.list(
                children: [
                  Text(
                    hint,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 16),
                  for (final medication in medications)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: rowBuilder(medication),
                      ),
                    ),
                  const SizedBox(height: 14),
                  ...footer,
                  BlocBuilder<SubmitCubit, SubmitState>(
                    builder: (context, submit) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (submit.errorMessage != null) ...[
                          FormError(submit.errorMessage!),
                          const SizedBox(height: 14),
                        ],
                        SubmitButton(
                          label: submitLabel,
                          isLoading: submit.isSubmitting,
                          onPressed: () async {
                            final cubit = context.read<MedicationsCubit>();
                            final ok = await context.read<SubmitCubit>().run(
                              () async {
                                await onSubmit(medications);
                                await cubit.load(quiet: true);
                              },
                            );
                            if (!ok || !context.mounted) return;
                            showMessage(context, savedMessage);
                            context.go(back);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _NameAndStock extends StatelessWidget {
  const _NameAndStock({required this.medication});

  final Medication medication;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final snapshot = context.watch<MedicationsCubit>().state.data;
    final stock = medication.stock < 0 ? 0.0 : medication.stock;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(medication.fullName, style: theme.textTheme.titleSmall),
        Text(
          'Tem ${Format.quantity(stock)} '
          '${medication.unit.label(stock == 0 ? 2 : stock)}',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: snapshot == null
                ? AppColors.inkSoft
                : stockStatus(snapshot, medication, Format.today()).color,
          ),
        ),
      ],
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    this.prefix,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? prefix;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      // "Next" on the keyboard goes straight to the following medication.
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefix,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
    );
  }
}
