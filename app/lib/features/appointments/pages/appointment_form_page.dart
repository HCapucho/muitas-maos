import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/format/format.dart';
import '../../../core/state/submit_cubit.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/form_error.dart';
import '../../../core/widgets/inputs.dart';
import '../../../core/widgets/submit_button.dart';
import '../../care_recipients/cubit/care_recipient_cubit.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../cubit/appointments_cubit.dart';
import '../data/appointment.dart';
import '../data/appointments_repository.dart';

/// Schedules an appointment or exam, or edits one.
class AppointmentFormPage extends StatelessWidget {
  const AppointmentFormPage({super.key, this.appointmentId});

  final String? appointmentId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: _FormView(appointmentId: appointmentId),
    );
  }
}

class _FormView extends StatefulWidget {
  const _FormView({this.appointmentId});

  final String? appointmentId;

  @override
  State<_FormView> createState() => _FormViewState();
}

/// Value for "nobody yet" in the companion choice.
const _nobody = '';

class _FormViewState extends State<_FormView> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _place = TextEditingController();
  final _notes = TextEditingController();
  AppointmentType _type = AppointmentType.consultation;
  DateTime? _date;
  TimeOfDay? _time;
  String _companion = _nobody;
  String? _dateError;
  bool _filled = false;

  bool get _editing => widget.appointmentId != null;

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _notes.dispose();
    super.dispose();
  }

  Appointment? _current(List<Appointment>? items) {
    if (!_editing || items == null) return null;
    for (final item in items) {
      if (item.id == widget.appointmentId) return item;
    }
    return null;
  }

  void _fill(Appointment? appointment) {
    if (_filled || appointment == null) return;
    _filled = true;
    _type = appointment.type;
    _title.text = appointment.title;
    _place.text = appointment.place ?? '';
    _notes.text = appointment.notes ?? '';
    _date = Format.dateOnly(appointment.dateTime);
    _time = TimeOfDay.fromDateTime(appointment.dateTime);
    _companion = appointment.companionId ?? _nobody;
  }

  Future<void> _pickDate() async {
    final today = Format.today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null) {
      setState(() {
        _time = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _save() async {
    final date = _date;
    final time = _time;
    setState(
      () => _dateError = date == null || time == null
          ? 'Escolha o dia e o horário.'
          : null,
    );
    if (!_formKey.currentState!.validate() || date == null || time == null) {
      return;
    }
    final draft = AppointmentDraft(
      type: _type,
      title: _title.text,
      dateTime: DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
      place: _place.text,
      companionId: _companion == _nobody ? null : _companion,
      notes: _notes.text,
    );
    final repository = context.read<AppointmentsRepository>();
    final cubit = context.read<AppointmentsCubit>();
    final careRecipientId = context.read<CareRecipientCubit>().careRecipientId;
    final back = '${context.personPath}/consultas';

    final ok = await context.read<SubmitCubit>().run(() async {
      if (_editing) {
        await repository.update(widget.appointmentId!, draft);
      } else {
        await repository.create(careRecipientId, draft);
      }
      await cubit.load(quiet: true);
    });
    if (!ok || !mounted) return;
    showMessage(
      context,
      _editing
          ? 'Alterações salvas.'
          : _type == AppointmentType.exam
          ? 'Exame agendado.'
          : 'Consulta agendada.',
    );
    context.go(back);
  }

  Future<void> _changeStatus(
    Appointment appointment,
    AppointmentStatus status,
  ) async {
    final repository = context.read<AppointmentsRepository>();
    final cubit = context.read<AppointmentsCubit>();
    final back = '${context.personPath}/consultas';
    try {
      await repository.setStatus(appointment.id, status);
      await cubit.load(quiet: true);
      if (!mounted) return;
      showMessage(
        context,
        status == AppointmentStatus.done
            ? 'Marcado como realizado.'
            : status == AppointmentStatus.canceled
            ? 'Compromisso cancelado.'
            : 'Compromisso reaberto.',
      );
      context.go(back);
    } on AppException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  Future<void> _delete(Appointment appointment) async {
    final confirmed = await confirmAction(
      context,
      title: 'Apagar ${appointment.title}?',
      message: 'Some da lista de todo mundo. Se só mudou de data, edite.',
      confirmLabel: 'Apagar',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final repository = context.read<AppointmentsRepository>();
    final cubit = context.read<AppointmentsCubit>();
    final back = '${context.personPath}/consultas';
    try {
      await repository.delete(appointment.id);
      await cubit.load(quiet: true);
      if (!mounted) return;
      showMessage(context, 'Compromisso apagado.');
      context.go(back);
    } on AppException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final circle = CareCircle.of(context);
    final current = _current(context.watch<AppointmentsCubit>().state.data);
    _fill(current);
    final date = _date;
    final time = _time;

    return HeaderPage(
      leading: HeaderBackButton(
        onPressed: () => context.go('${context.personPath}/consultas'),
      ),
      title: _editing ? 'Editar' : 'Agendar',
      heroHeight: 84,
      hero: SectionHero(
        title: _editing ? (current?.title ?? 'Editar') : 'Agendar',
        context: circle.personName,
      ),
      slivers: [
        SliverContent(
          top: 8,
          sliver: SliverToBoxAdapter(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<AppointmentType>(
                    segments: const [
                      ButtonSegment(
                        value: AppointmentType.consultation,
                        label: Text('Consulta'),
                        icon: Icon(Icons.medical_services_rounded),
                      ),
                      ButtonSegment(
                        value: AppointmentType.exam,
                        label: Text('Exame'),
                        icon: Icon(Icons.biotech_rounded),
                      ),
                    ],
                    selected: {_type},
                    showSelectedIcon: false,
                    onSelectionChanged: (value) =>
                        setState(() => _type = value.first),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    validator: Validators.required(
                      _type == AppointmentType.exam
                          ? 'Informe o exame.'
                          : 'Informe com quem é a consulta.',
                    ),
                    decoration: InputDecoration(
                      labelText: _type == AppointmentType.exam
                          ? 'Exame'
                          : 'Médico ou especialidade',
                      hintText: _type == AppointmentType.exam
                          ? 'Ex.: Hemograma'
                          : 'Ex.: Cardiologista',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: PickerField(
                          label: 'Dia',
                          icon: Icons.event_rounded,
                          value: date == null
                              ? null
                              : '${Format.weekdaysShort[Format.weekdayIndex(date)]}, '
                                    '${Format.fullDate(date)}',
                          onTap: _pickDate,
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 136,
                        child: PickerField(
                          label: 'Hora',
                          icon: Icons.schedule_rounded,
                          value: time == null
                              ? null
                              : '${time.hour.toString().padLeft(2, '0')}:'
                                    '${time.minute.toString().padLeft(2, '0')}',
                          onTap: _pickTime,
                        ),
                      ),
                    ],
                  ),
                  if (_dateError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 14),
                      child: Text(
                        _dateError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _place,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Onde (opcional)',
                      prefixIcon: Icon(Icons.place_rounded),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Quem vai acompanhar',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                  ChoicePills<String>(
                    selected: _companion,
                    onSelected: (value) => setState(() => _companion = value),
                    options: [
                      for (final caregiver in circle.caregivers)
                        (caregiver.userId, circle.nameOf(caregiver.userId)),
                      (_nobody, 'Ninguém ainda'),
                    ],
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    controller: _notes,
                    minLines: 2,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Observações (opcional)',
                      hintText: 'Ex.: jejum de 8 horas, levar exames',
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
                          label: _editing ? 'Salvar alterações' : 'Agendar',
                          isLoading: state.isSubmitting,
                          onPressed: _save,
                        ),
                      ],
                    ),
                  ),
                  if (current != null) ...[
                    const SizedBox(height: 28),
                    const Divider(),
                    const SizedBox(height: 16),
                    if (current.status == AppointmentStatus.scheduled) ...[
                      OutlinedButton.icon(
                        onPressed: () =>
                            _changeStatus(current, AppointmentStatus.done),
                        icon: const Icon(Icons.check_circle_rounded),
                        label: const Text('Marcar como realizado'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () =>
                            _changeStatus(current, AppointmentStatus.canceled),
                        icon: const Icon(Icons.event_busy_rounded),
                        label: const Text('Foi cancelado'),
                      ),
                    ] else
                      OutlinedButton.icon(
                        onPressed: () =>
                            _changeStatus(current, AppointmentStatus.scheduled),
                        icon: const Icon(Icons.undo_rounded),
                        label: const Text('Voltar para agendado'),
                      ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: () => _delete(current),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Apagar'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
