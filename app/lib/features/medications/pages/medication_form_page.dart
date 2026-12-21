import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/format/format.dart';
import '../../../core/state/submit_cubit.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/photo_field.dart';
import '../../../core/widgets/submit_button.dart';
import '../../../core/widgets/tag.dart';
import '../../care_recipients/cubit/care_recipient_cubit.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../cubit/cmed_search_bloc.dart';
import '../cubit/medications_cubit.dart';
import '../data/medication.dart';
import '../data/medications_repository.dart';
import '../widgets/dose_editor.dart';
import 'barcode_scanner_page.dart';

/// Registers a medication (searching the ANVISA list first) or edits one.
class MedicationFormPage extends StatelessWidget {
  const MedicationFormPage({super.key, this.medicationId});

  /// Null to register a new one.
  final String? medicationId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SubmitCubit()),
        BlocProvider(create: (context) => CmedSearchBloc(context.read())),
      ],
      child: _FormView(medicationId: medicationId),
    );
  }
}

class _FormView extends StatefulWidget {
  const _FormView({this.medicationId});

  final String? medicationId;

  @override
  State<_FormView> createState() => _FormViewState();
}

class _FormViewState extends State<_FormView> {
  final _formKey = GlobalKey<FormState>();
  final _search = TextEditingController();
  final _name = TextEditingController();
  final _strength = TextEditingController();
  final _ingredient = TextEditingController();
  final _perBox = TextEditingController();
  final _notes = TextEditingController();
  final _initialStock = TextEditingController();

  late bool _searching = widget.medicationId == null;
  bool _filled = false;
  MedicationUnit _unit = MedicationUnit.pill;
  List<Dose> _doses = const [Dose(period: Period.morning, quantity: 1)];
  String? _cmedCode;
  String? _dosesError;

  /// Saved photo, the one on screen, and whether it changed.
  String? _photoPath;
  Uint8List? _photoBytes;
  String _photoExtension = 'jpg';
  bool _photoChanged = false;
  bool _loadingPhoto = false;

  bool get _editing => widget.medicationId != null;

  @override
  void dispose() {
    for (final controller in [
      _search,
      _name,
      _strength,
      _ingredient,
      _perBox,
      _notes,
      _initialStock,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _fillFrom(MedicationDraft draft, {List<Dose>? doses}) {
    _name.text = draft.name;
    _strength.text = draft.strength ?? '';
    _ingredient.text = draft.activeIngredient ?? '';
    _perBox.text = draft.perBox == null ? '' : Format.number(draft.perBox!);
    _notes.text = draft.notes ?? '';
    _unit = draft.unit;
    _cmedCode = draft.cmedCode;
    if (doses != null) _doses = doses;
  }

  /// When editing, copies the medication into the fields once it is loaded.
  void _fillForEdit(MedicationsSnapshot? snapshot) {
    if (!_editing || _filled || snapshot == null) return;
    final medication = snapshot.byId(widget.medicationId!);
    if (medication == null) return;
    _filled = true;
    _fillFrom(
      MedicationDraft(
        name: medication.name,
        strength: medication.strength,
        activeIngredient: medication.activeIngredient,
        unit: medication.unit,
        perBox: medication.perBox,
        cmedCode: medication.cmedCode,
        notes: medication.notes,
      ),
      doses: medication.doses,
    );
    _photoPath = medication.photoPath;
    if (_photoPath != null) _downloadPhoto(_photoPath!);
  }

  Future<void> _downloadPhoto(String path) async {
    final repository = context.read<MedicationsRepository>();
    _loadingPhoto = true;
    try {
      final bytes = await repository.downloadPhoto(path);
      if (mounted && !_photoChanged) setState(() => _photoBytes = bytes);
    } on AppException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loadingPhoto = false);
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final photo = await pickPhoto(context, source);
    if (photo == null || !mounted) return;
    setState(() {
      _photoBytes = photo.bytes;
      _photoExtension = photo.extension;
      _photoChanged = true;
      _loadingPhoto = false;
    });
  }

  void _removePhoto() => setState(() {
    _photoBytes = null;
    _photoChanged = true;
    _loadingPhoto = false;
  });

  /// A leftover file is not worth an error on screen.
  static Future<void> _deleteQuietly(
    MedicationsRepository repository,
    String path,
  ) async {
    try {
      await repository.deletePhoto(path);
    } on AppException {
      // Ignored on purpose.
    }
  }

  /// Barcode read by the camera: picks the result when it is the only one.
  String? _scanned;

  Future<void> _scan() async {
    final digits = await scanBarcode(context);
    if (digits == null || !mounted) return;
    _search.text = digits;
    _scanned = digits;
    context.read<CmedSearchBloc>().add(CmedQueryChanged(digits));
  }

  void _choose(CmedProduct product) {
    setState(() {
      _fillFrom(product.toDraft());
      _searching = false;
    });
  }

  void _typeByHand() {
    setState(() {
      final typed = _search.text.trim();
      if (_name.text.isEmpty &&
          typed.isNotEmpty &&
          !RegExp(r'^\d+$').hasMatch(typed)) {
        _name.text = Format.titleCase(typed);
      }
      _cmedCode = null;
      _searching = false;
    });
  }

  Future<void> _save() async {
    final dosesError = DoseEditor.validate(_doses);
    setState(() => _dosesError = dosesError);
    if (!_formKey.currentState!.validate() || dosesError != null) return;

    MedicationDraft draftWith(String? photoPath) => MedicationDraft(
      name: _name.text,
      strength: _strength.text,
      activeIngredient: _ingredient.text,
      unit: _unit,
      perBox: Format.parseNumber(_perBox.text),
      cmedCode: _cmedCode,
      notes: _notes.text,
      doses: _doses,
      initialStock: _editing ? null : Format.parseNumber(_initialStock.text),
      photoPath: photoPath,
    );
    final repository = context.read<MedicationsRepository>();
    final medications = context.read<MedicationsCubit>();
    final careRecipientId = context.read<CareRecipientCubit>().careRecipientId;
    final base = '${context.personPath}/medicamentos';
    String? id = widget.medicationId;

    final ok = await context.read<SubmitCubit>().run(() async {
      // A new photo goes up first; the medication then points to it.
      final oldPhoto = _photoPath;
      var photoPath = _photoChanged ? null : oldPhoto;
      String? uploaded;
      final bytes = _photoBytes;
      if (_photoChanged && bytes != null) {
        uploaded = await repository.uploadPhoto(
          careRecipientId,
          bytes,
          extension: _photoExtension,
        );
        photoPath = uploaded;
      }
      try {
        if (id == null) {
          id = await repository.create(careRecipientId, draftWith(photoPath));
        } else {
          await repository.update(id!, draftWith(photoPath));
        }
      } on AppException {
        if (uploaded != null) await _deleteQuietly(repository, uploaded);
        rethrow;
      }
      if (_photoChanged && oldPhoto != null) {
        await _deleteQuietly(repository, oldPhoto);
      }
      await medications.load(quiet: true);
    });
    if (!ok || !mounted) return;
    showMessageAndGo(
      context,
      _editing ? 'Alterações salvas.' : 'Medicamento cadastrado.',
      '$base/$id',
    );
  }

  void showMessageAndGo(BuildContext context, String message, String path) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    context.go(path);
  }

  @override
  Widget build(BuildContext context) {
    final circle = CareCircle.of(context);
    final snapshot = context.watch<MedicationsCubit>().state.data;
    _fillForEdit(snapshot);
    final editingName = _editing
        ? snapshot?.byId(widget.medicationId!)?.name
        : null;
    final base = '${context.personPath}/medicamentos';

    return HeaderPage(
      leading: HeaderBackButton(
        onPressed: () =>
            context.go(_editing ? '$base/${widget.medicationId}' : base),
      ),
      title: _editing ? 'Editar' : 'Novo medicamento',
      heroHeight: 112,
      hero: SectionHero(
        title: _editing ? 'Editar' : 'Novo medicamento',
        context: editingName ?? circle.personName,
      ),
      slivers: [
        SliverContent(
          top: 8,
          sliver: SliverToBoxAdapter(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _searching
                  ? BlocListener<CmedSearchBloc, CmedSearchState>(
                      listenWhen: (previous, current) =>
                          current.status == CmedSearchStatus.done &&
                          current.query == _scanned,
                      listener: (context, state) {
                        _scanned = null;
                        if (state.results.length == 1) {
                          _choose(state.results.single);
                        }
                      },
                      child: _SearchStep(
                        key: const ValueKey('search'),
                        controller: _search,
                        onChoose: _choose,
                        onTypeByHand: _typeByHand,
                        onScan: _scan,
                      ),
                    )
                  : _form(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _form(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('form'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_editing)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(
                children: [
                  if (_cmedCode != null)
                    const Tag('Da lista da ANVISA')
                  else
                    const Tag('Cadastro à mão', color: AppColors.orange),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => setState(() => _searching = true),
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Buscar de novo'),
                  ),
                ],
              ),
            ),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            validator: Validators.required('Informe o nome.'),
            decoration: const InputDecoration(
              labelText: 'Nome',
              hintText: 'Ex.: Losartana',
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _strength,
                  decoration: const InputDecoration(
                    labelText: 'Dosagem',
                    hintText: 'Ex.: 50 mg',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<MedicationUnit>(
                  initialValue: _unit,
                  isExpanded: true,
                  style: theme.textTheme.bodyLarge,
                  decoration: const InputDecoration(labelText: 'Conta em'),
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  items: [
                    for (final unit in MedicationUnit.values)
                      DropdownMenuItem(value: unit, child: Text(unit.plural)),
                  ],
                  onChanged: (unit) {
                    if (unit != null) setState(() => _unit = unit);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _ingredient,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Princípio ativo (opcional)',
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _perBox,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Vem na caixa',
                    suffixText: ' ${_unit.plural}',
                  ),
                ),
              ),
              if (!_editing) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _initialStock,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Tem em casa',
                      suffixText: ' ${_unit.plural}',
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 28),
          Text('Como toma', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Cada horário vira um espaço da caixinha.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 14),
          DoseEditor(
            doses: _doses,
            unit: _unit,
            onChanged: (doses) => setState(() {
              _doses = doses;
              _dosesError = null;
            }),
          ),
          if (_dosesError != null) ...[
            const SizedBox(height: 8),
            FormError(_dosesError!),
          ],
          const SizedBox(height: 20),
          TextFormField(
            controller: _notes,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Observações (opcional)',
              hintText: 'Ex.: tomar depois do café',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 24),
          Text('Foto da caixa (opcional)', style: theme.textTheme.titleSmall),
          const SizedBox(height: 10),
          PhotoField(
            emptyText:
                'Ajuda a achar a caixa certa na hora de encher a caixinha.',
            bytes: _photoBytes,
            loading: _loadingPhoto,
            onPick: _pickPhoto,
            onRemove: _removePhoto,
          ),
          const SizedBox(height: 28),
          BlocBuilder<SubmitCubit, SubmitState>(
            builder: (context, state) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.errorMessage != null) ...[
                  FormError(state.errorMessage!),
                  const SizedBox(height: 16),
                ],
                SubmitButton(
                  label: _editing
                      ? 'Salvar alterações'
                      : 'Cadastrar medicamento',
                  isLoading: state.isSubmitting,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchStep extends StatelessWidget {
  const _SearchStep({
    super.key,
    required this.controller,
    required this.onChoose,
    required this.onTypeByHand,
    required this.onScan,
  });

  final TextEditingController controller;
  final ValueChanged<CmedProduct> onChoose;
  final VoidCallback onTypeByHand;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (text) =>
              context.read<CmedSearchBloc>().add(CmedQueryChanged(text)),
          decoration: InputDecoration(
            labelText: 'Nome ou código de barras',
            hintText: 'Ex.: losartana 50',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              tooltip: 'Ler código de barras com a câmera',
              onPressed: onScan,
              icon: const Icon(Icons.qr_code_scanner_rounded),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
          onPressed: onScan,
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: const Text('Ler código de barras da caixa'),
        ),
        const SizedBox(height: 8),
        BlocBuilder<CmedSearchBloc, CmedSearchState>(
          builder: (context, state) {
            final busy = state.status == CmedSearchStatus.searching;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 3,
                  child: busy
                      ? const LinearProgressIndicator(
                          backgroundColor: AppColors.sand,
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                switch (state.status) {
                  CmedSearchStatus.idle => _Hint(
                    text:
                        'Busque na lista de medicamentos da ANVISA pelo nome, '
                        'pelo princípio ativo ou pelos números do código de '
                        'barras da caixa. Ela traz dosagem e quantidade na caixa.',
                  ),
                  CmedSearchStatus.failure => _Hint(
                    text: state.errorMessage ?? 'Não foi possível buscar.',
                  ),
                  _ when state.results.isEmpty && !busy => _Hint(
                    text: RegExp(r'^\d+$').hasMatch(state.query)
                        ? 'Esse código não está na lista da ANVISA. Busque '
                              'pelo nome ou cadastre à mão.'
                        : 'Nada encontrado. Confira o nome ou cadastre à mão: '
                              'remédio manipulado não está na lista.',
                  ),
                  _ => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final product in state.results)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ResultCard(
                            product: product,
                            onTap: () => onChoose(product),
                          ),
                        ),
                    ],
                  ),
                },
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onTypeByHand,
          icon: const Icon(Icons.edit_note_rounded),
          label: const Text('Cadastrar à mão'),
        ),
        const SizedBox(height: 6),
        Text(
          'Os dados vêm da tabela pública de preços da ANVISA (CMED). '
          'Confira com a caixa antes de salvar.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
        ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: AppColors.inkSoft),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.product, required this.onTap});

  final CmedProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final draft = product.toDraft();
    final perBox = draft.perBox;
    final summary = [
      ?draft.strength,
      if (perBox != null) draft.unit.amount(perBox),
    ].join(', ');
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(draft.name, style: theme.textTheme.titleSmall),
                if (summary.isNotEmpty)
                  Text(
                    summary,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.teal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  [
                    Format.titleCase(product.laboratory),
                    ?product.type,
                  ].join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.add_circle_outline_rounded, color: AppColors.teal),
        ],
      ),
    );
  }
}
