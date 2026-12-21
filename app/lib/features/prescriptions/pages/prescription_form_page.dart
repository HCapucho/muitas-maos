import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/format/format.dart';
import '../../../core/state/submit_cubit.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/inputs.dart';
import '../../../core/widgets/submit_button.dart';
import '../../care_recipients/cubit/care_recipient_cubit.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../../medications/cubit/medications_cubit.dart';
import '../cubit/prescriptions_cubit.dart';
import '../data/prescription.dart';
import '../data/prescriptions_repository.dart';
import '../widgets/prescription_photo.dart';

class PrescriptionFormPage extends StatelessWidget {
  const PrescriptionFormPage({super.key, this.prescriptionId});

  final String? prescriptionId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: _FormView(prescriptionId: prescriptionId),
    );
  }
}

class _FormView extends StatefulWidget {
  const _FormView({this.prescriptionId});

  final String? prescriptionId;

  @override
  State<_FormView> createState() => _FormViewState();
}

class _FormViewState extends State<_FormView> {
  final _doctor = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _issuedOn = Format.today();
  DateTime? _validUntil;
  Set<String> _medicationIds = {};
  bool _filled = false;

  /// Saved photo, the one on screen, and whether it changed.
  String? _photoPath;
  Uint8List? _photoBytes;
  String _photoExtension = 'jpg';
  bool _photoChanged = false;
  bool _loadingPhoto = false;

  bool get _editing => widget.prescriptionId != null;

  @override
  void dispose() {
    _doctor.dispose();
    _notes.dispose();
    super.dispose();
  }

  Prescription? _current(List<Prescription>? items) {
    if (!_editing || items == null) return null;
    for (final item in items) {
      if (item.id == widget.prescriptionId) return item;
    }
    return null;
  }

  void _fill(Prescription? prescription) {
    if (_filled || prescription == null) return;
    _filled = true;
    _doctor.text = prescription.doctor ?? '';
    _notes.text = prescription.notes ?? '';
    _issuedOn = prescription.issuedOn;
    _validUntil = prescription.validUntil;
    _medicationIds = prescription.medicationIds.toSet();
    _photoPath = prescription.photoPath;
    if (_photoPath != null) _downloadPhoto(_photoPath!);
  }

  Future<void> _downloadPhoto(String path) async {
    final repository = context.read<PrescriptionsRepository>();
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
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final mime = file.mimeType ?? '';
      setState(() {
        _photoBytes = bytes;
        _photoExtension = switch (mime) {
          'image/png' => 'png',
          'image/webp' => 'webp',
          'image/heic' => 'heic',
          _ => 'jpg',
        };
        _photoChanged = true;
        _loadingPhoto = false;
      });
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Não foi possível abrir a câmera ou a galeria.');
      }
    }
  }

  void _removePhoto() => setState(() {
    _photoBytes = null;
    _photoChanged = true;
    _loadingPhoto = false;
  });

  Future<DateTime?> _pick(DateTime? initial) {
    final today = Format.today();
    return showDatePicker(
      context: context,
      initialDate: initial ?? today,
      firstDate: today.subtract(const Duration(days: 730)),
      lastDate: today.add(const Duration(days: 1095)),
    );
  }

  Future<void> _save() async {
    final repository = context.read<PrescriptionsRepository>();
    final cubit = context.read<PrescriptionsCubit>();
    final careRecipientId = context.read<CareRecipientCubit>().careRecipientId;
    final back = '${context.personPath}/receitas';

    final ok = await context.read<SubmitCubit>().run(() async {
      final issued = _issuedOn;
      final until = _validUntil;
      if (issued != null && until != null && until.isBefore(issued)) {
        throw const AppException(
          'A validade não pode ser antes da data da receita.',
        );
      }

      // A new photo goes up first; the prescription then points to it.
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
        await repository.save(
          careRecipientId,
          PrescriptionDraft(
            doctor: _doctor.text,
            issuedOn: _issuedOn,
            validUntil: _validUntil,
            notes: _notes.text,
            medicationIds: _medicationIds.toList(),
            photoPath: photoPath,
          ),
          prescriptionId: widget.prescriptionId,
        );
      } on AppException {
        if (uploaded != null) await _deleteQuietly(repository, uploaded);
        rethrow;
      }
      if (_photoChanged && oldPhoto != null) {
        await _deleteQuietly(repository, oldPhoto);
      }
      await cubit.load(quiet: true);
    });
    if (!ok || !mounted) return;
    showMessage(context, _editing ? 'Receita salva.' : 'Receita cadastrada.');
    context.go(back);
  }

  Future<void> _delete() async {
    final confirmed = await confirmAction(
      context,
      title: 'Apagar receita?',
      message: 'Ela some para todos que cuidam.',
      confirmLabel: 'Apagar',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final repository = context.read<PrescriptionsRepository>();
    final cubit = context.read<PrescriptionsCubit>();
    final back = '${context.personPath}/receitas';
    try {
      await repository.delete(widget.prescriptionId!);
      final photo = _photoPath;
      if (photo != null) await _deleteQuietly(repository, photo);
      await cubit.load(quiet: true);
      if (!mounted) return;
      showMessage(context, 'Receita apagada.');
      context.go(back);
    } on AppException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  /// A leftover file is not worth an error on screen.
  static Future<void> _deleteQuietly(
    PrescriptionsRepository repository,
    String path,
  ) async {
    try {
      await repository.deletePhoto(path);
    } on AppException {
      // Ignored on purpose.
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final circle = CareCircle.of(context);
    _fill(_current(context.watch<PrescriptionsCubit>().state.data));
    final medications =
        context.watch<MedicationsCubit>().state.data?.medications ?? const [];
    final issued = _issuedOn;
    final until = _validUntil;

    return HeaderPage(
      leading: HeaderBackButton(
        onPressed: () => context.go('${context.personPath}/receitas'),
      ),
      title: _editing ? 'Receita' : 'Nova receita',
      heroHeight: 84,
      hero: SectionHero(
        title: _editing ? 'Receita' : 'Nova receita',
        context: circle.personName,
      ),
      slivers: [
        SliverContent(
          top: 8,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _doctor,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Médico (opcional)',
                    hintText: 'Ex.: Dra. Lúcia Prado',
                    prefixIcon: Icon(Icons.person_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                PickerField(
                  label: 'Data da receita',
                  icon: Icons.event_rounded,
                  value: issued == null ? null : Format.fullDate(issued),
                  onTap: () async {
                    final picked = await _pick(issued);
                    if (picked != null) setState(() => _issuedOn = picked);
                  },
                  onClear: () => setState(() => _issuedOn = null),
                ),
                const SizedBox(height: 14),
                PickerField(
                  label: 'Vale até',
                  icon: Icons.event_available_rounded,
                  value: until == null ? null : Format.fullDate(until),
                  onTap: () async {
                    final picked = await _pick(until ?? issued);
                    if (picked != null) setState(() => _validUntil = picked);
                  },
                  onClear: () => setState(() => _validUntil = null),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (days, label) in const [
                      (30, '30 dias'),
                      (60, '60 dias'),
                      (90, '90 dias'),
                      (180, '6 meses'),
                    ])
                      ActionChip(
                        label: Text(label),
                        backgroundColor: AppColors.white,
                        side: const BorderSide(color: AppColors.line),
                        onPressed: () => setState(
                          () => _validUntil = (issued ?? Format.today()).add(
                            Duration(days: days),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Toque para somar à data da receita. Confira o prazo '
                  'escrito nela.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 24),
                Text('Foto da receita', style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                PrescriptionPhotoField(
                  bytes: _photoBytes,
                  loading: _loadingPhoto,
                  onPick: _pickPhoto,
                  onRemove: _removePhoto,
                ),
                const SizedBox(height: 24),
                Text(
                  'Medicamentos da receita',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 10),
                if (medications.isEmpty)
                  Text(
                    'Nenhum medicamento cadastrado ainda.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.inkSoft,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final medication in medications)
                        if (medication.active ||
                            _medicationIds.contains(medication.id))
                          FilterChip(
                            label: Text(medication.fullName),
                            selected: _medicationIds.contains(medication.id),
                            selectedColor: AppColors.teal,
                            checkmarkColor: AppColors.white,
                            backgroundColor: AppColors.white,
                            side: BorderSide(
                              color: _medicationIds.contains(medication.id)
                                  ? AppColors.teal
                                  : AppColors.line,
                            ),
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _medicationIds.contains(medication.id)
                                  ? AppColors.white
                                  : AppColors.ink,
                            ),
                            onSelected: (selected) => setState(() {
                              _medicationIds = {..._medicationIds};
                              if (selected) {
                                _medicationIds.add(medication.id);
                              } else {
                                _medicationIds.remove(medication.id);
                              }
                            }),
                          ),
                    ],
                  ),
                const SizedBox(height: 22),
                TextField(
                  controller: _notes,
                  minLines: 2,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Observações (opcional)',
                    hintText: 'Ex.: receita controlada, duas vias',
                    alignLabelWithHint: true,
                  ),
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
                            ? 'Salvar receita'
                            : 'Cadastrar receita',
                        isLoading: state.isSubmitting,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
                if (_editing) ...[
                  const SizedBox(height: 16),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Apagar receita'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
