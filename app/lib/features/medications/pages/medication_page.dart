import 'dart:typed_data';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/format/format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/photo_field.dart';
import '../../../core/widgets/skeleton.dart';
import '../../care_recipients/cubit/care_recipient_cubit.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../../history/cubit/history_cubit.dart';
import '../../history/widgets/history_timeline.dart';
import '../cubit/medications_cubit.dart';
import '../data/medication.dart';
import '../data/medications_repository.dart';
import '../widgets/medication_visuals.dart';
import '../widgets/stock_sheets.dart';

class MedicationPage extends StatelessWidget {
  const MedicationPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final careRecipientId = context.read<CareRecipientCubit>().careRecipientId;
    return BlocProvider(
      create: (context) => HistoryCubit(
        context.read(),
        careRecipientId,
        medicationId: id,
        limit: 15,
      )..load(),
      // Any change to the medications (purchase, count, doses) adds history.
      child: BlocListener<MedicationsCubit, DataState<MedicationsSnapshot>>(
        listenWhen: (previous, current) =>
            previous.data != current.data && current.isLoaded,
        listener: (context, _) =>
            context.read<HistoryCubit>().load(quiet: true),
        child: _MedicationView(id: id),
      ),
    );
  }
}

class _MedicationView extends StatelessWidget {
  const _MedicationView({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MedicationsCubit>().state;
    final snapshot = state.data;
    final medication = snapshot?.byId(id);
    final back = '${context.personPath}/medicamentos';

    return HeaderPage(
      leading: HeaderBackButton(onPressed: () => context.go(back)),
      title: medication?.name,
      trailing: medication == null
          ? null
          : IconButton(
              tooltip: 'Editar',
              onPressed: () => context.go('$back/$id/editar'),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.white.withValues(alpha: 0.12),
                foregroundColor: AppColors.cream,
              ),
              icon: const Icon(Icons.edit_rounded),
            ),
      heroHeight: 112,
      hero: medication == null
          ? const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: SkeletonBox.onDark(width: 220, height: 30),
            )
          : SectionHero(
              title: medication.fullName,
              context:
                  medication.activeIngredient ??
                  CareCircle.of(context).personName,
            ),
      slivers: switch (state.status) {
        LoadStatus.loading => const [_Loading()],
        LoadStatus.failure => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Não foi possível abrir',
              message: state.errorMessage ?? 'Verifique sua conexão.',
              action: 'Tentar de novo',
              onAction: () => context.read<MedicationsCubit>().load(),
            ),
          ),
        ],
        LoadStatus.success when medication == null => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Medicamento não encontrado',
              message: 'Ele pode ter sido apagado por outra pessoa.',
              action: 'Ver medicamentos',
              onAction: () => context.go(back),
            ),
          ),
        ],
        LoadStatus.success => [
          _Details(snapshot: snapshot!, medication: medication!),
        ],
      },
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.snapshot, required this.medication});

  final MedicationsSnapshot snapshot;
  final Medication medication;

  @override
  Widget build(BuildContext context) {
    final animate = !reduceMotion(context);
    final sections = <Widget>[
      if (!medication.active) _SuspendedBanner(medication: medication),
      if (medication.photoPath case final path?)
        _BoxPhoto(key: ValueKey(path), path: path),
      _StockCard(snapshot: snapshot, medication: medication),
      _Doses(medication: medication),
      if (medication.notes != null || medication.perBox != null)
        _Info(medication: medication),
      _History(medications: snapshot.medications),
      if (medication.active) _SuspendButton(medication: medication),
    ];
    return SliverContent(
      sliver: SliverList.separated(
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 24),
        itemBuilder: (context, index) => animate
            ? sections[index]
                  .animate(delay: (60 * index).ms)
                  .fadeIn(duration: 280.ms)
                  .slideY(begin: 0.06, curve: Curves.easeOutCubic)
            : sections[index],
      ),
    );
  }
}

/// Photo of the box, to recognize it. Tap to enlarge.
class _BoxPhoto extends StatefulWidget {
  const _BoxPhoto({super.key, required this.path});

  final String path;

  @override
  State<_BoxPhoto> createState() => _BoxPhotoState();
}

class _BoxPhotoState extends State<_BoxPhoto> {
  late final Future<Uint8List> _bytes = context
      .read<MedicationsRepository>()
      .downloadPhoto(widget.path);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _bytes,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (snapshot.hasError) return const SizedBox.shrink();
        if (bytes == null) {
          return const SkeletonBox(height: 170, radius: AppRadius.card);
        }
        return Semantics(
          button: true,
          label: 'Ampliar a foto da caixa',
          child: GestureDetector(
            onTap: () => showPhoto(context, bytes),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Image.memory(
                bytes,
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StockCard extends StatelessWidget {
  const _StockCard({required this.snapshot, required this.medication});

  final MedicationsSnapshot snapshot;
  final Medication medication;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = Format.today();
    final status = stockStatus(snapshot, medication, today);
    final runsOut = snapshot.runsOutOn(medication, today);
    final stock = medication.stock < 0 ? 0.0 : medication.stock;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Em casa',
            style: theme.textTheme.titleSmall?.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                Format.quantity(stock),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: status.color == AppColors.inkSoft
                      ? AppColors.ink
                      : status.color,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                medication.unit.label(stock == 0 ? 2 : stock),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            switch (status.days) {
              null => 'Fora da caixinha. Só toma quando precisa.',
              <= 0 => 'Acabou. Registre a compra quando chegar.',
              final days =>
                'Fora da caixinha. Dá para $days ${days == 1 ? 'dia' : 'dias'}, '
                    'até ${Format.relativeDay(runsOut!.subtract(const Duration(days: 1))).toLowerCase()}.',
            },
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.orange,
                  ),
                  onPressed: () => showPurchaseSheet(context, medication),
                  icon: const Icon(Icons.shopping_bag_rounded),
                  label: const Text('Comprei'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showCountSheet(context, medication),
                  icon: const Icon(Icons.inventory_2_rounded),
                  label: const Text('Contei'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Doses extends StatelessWidget {
  const _Doses({required this.medication});

  final Medication medication;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Como toma',
          trailing: TextButton(
            onPressed: () => context.go(
              '${context.personPath}/medicamentos/${medication.id}/editar',
            ),
            child: const Text('Alterar'),
          ),
        ),
        const SizedBox(height: 8),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: medication.asNeeded
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'Sem horário fixo: só quando precisa.',
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              : Column(
                  children: [
                    for (final dose in medication.doses)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            PeriodBadge(dose.period),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    dose.period.label,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Text(
                                    Format.weekdays(dose.weekdays),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              medication.unit.amount(dose.quantity),
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: AppColors.teal,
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

class _Info extends StatelessWidget {
  const _Info({required this.medication});

  final Medication medication;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final perBox = medication.perBox;
    final notes = medication.notes;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (notes != null) ...[
            Text('Observações', style: theme.textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(notes, style: theme.textTheme.bodyMedium),
          ],
          if (notes != null && perBox != null) const SizedBox(height: 12),
          if (perBox != null)
            Text(
              'Caixa com ${medication.unit.amount(perBox)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.inkSoft,
              ),
            ),
        ],
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({required this.medications});

  final List<Medication> medications;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<HistoryCubit>().state;
    final circle = CareCircle.of(context);
    final actions = state.data ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Histórico'),
        const SizedBox(height: 14),
        if (state.status == LoadStatus.loading)
          const SkeletonBox(height: 120, radius: AppRadius.card)
        else if (actions.isEmpty)
          Text(
            'Nada registrado ainda.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.inkSoft),
          )
        else
          ...historyTimeline(
            context,
            actions: actions,
            circle: circle,
            medications: medications,
          ),
      ],
    );
  }
}

class _SuspendedBanner extends StatelessWidget {
  const _SuspendedBanner({required this.medication});

  final Medication medication;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          const Icon(Icons.pause_circle_rounded, color: AppColors.inkSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Suspenso. Não entra na caixinha nem na previsão.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
          TextButton(
            onPressed: () => _setActive(context, medication, active: true),
            child: const Text('Voltar a dar'),
          ),
        ],
      ),
    );
  }
}

class _SuspendButton extends StatelessWidget {
  const _SuspendButton({required this.medication});

  final Medication medication;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: AppColors.danger),
        onPressed: () async {
          final confirmed = await confirmAction(
            context,
            title: 'Suspender ${medication.name}?',
            message:
                'Ele sai da caixinha e da previsão de compra. O histórico '
                'continua guardado e dá para voltar a dar depois.',
            confirmLabel: 'Suspender',
            destructive: true,
          );
          if (confirmed && context.mounted) {
            await _setActive(context, medication, active: false);
          }
        },
        icon: const Icon(Icons.pause_circle_rounded),
        label: const Text('Suspender medicamento'),
      ),
    );
  }
}

Future<void> _setActive(
  BuildContext context,
  Medication medication, {
  required bool active,
}) async {
  final repository = context.read<MedicationsRepository>();
  final cubit = context.read<MedicationsCubit>();
  try {
    await repository.setActive(medication.id, active: active);
    await cubit.load(quiet: true);
    if (context.mounted) {
      showMessage(
        context,
        active ? 'Medicamento de volta.' : 'Medicamento suspenso.',
      );
    }
  } on AppException catch (error) {
    if (context.mounted) showMessage(context, error.message);
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const SliverContent(
      sliver: SliverList(
        delegate: SliverChildListDelegate.fixed([
          SkeletonBox(height: 170, radius: AppRadius.card),
          SizedBox(height: 24),
          SkeletonBox(width: 140, height: 26),
          SizedBox(height: 14),
          SkeletonBox(height: 120, radius: AppRadius.card),
        ]),
      ),
    );
  }
}
