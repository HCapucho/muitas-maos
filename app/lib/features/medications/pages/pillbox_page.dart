import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/format/format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/skeleton.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../cubit/medications_cubit.dart';
import '../data/medication.dart';
import '../data/pillbox.dart';
import '../widgets/medication_visuals.dart';
import '../widgets/stock_sheets.dart';

/// Guide to fill the weekly pillbox, and the "Enchi a caixinha" action.
class PillboxPage extends StatefulWidget {
  const PillboxPage({super.key});

  @override
  State<PillboxPage> createState() => _PillboxPageState();
}

class _PillboxPageState extends State<PillboxPage> {
  /// Days from today (0 = today).
  int _day = 0;

  @override
  Widget build(BuildContext context) {
    final circle = CareCircle.of(context);
    final state = context.watch<MedicationsCubit>().state;
    final snapshot = state.data;
    final hasDoses =
        snapshot != null && snapshot.active.any((m) => !m.asNeeded);

    return HeaderPage(
      leading: HeaderBackButton(
        onPressed: () => context.go(context.personPath),
      ),
      title: 'Caixinha da semana',
      heroHeight: 84,
      hero: SectionHero(
        title: 'Caixinha da semana',
        context: circle.personName,
      ),
      onRefresh: () => context.read<MedicationsCubit>().load(quiet: true),
      slivers: switch (state.status) {
        LoadStatus.loading => const [_Loading()],
        LoadStatus.failure => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Não foi possível carregar',
              message: state.errorMessage ?? 'Verifique sua conexão.',
              action: 'Tentar de novo',
              onAction: () => context.read<MedicationsCubit>().load(),
            ),
          ),
        ],
        LoadStatus.success when !hasDoses => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              title: 'Nada para pôr na caixinha',
              message:
                  'Cadastre os medicamentos com os horários. A caixinha se '
                  'monta sozinha a partir deles.',
              action: 'Cadastrar medicamento',
              onAction: () =>
                  context.go('${context.personPath}/medicamentos/novo'),
            ),
          ),
        ],
        LoadStatus.success => [
          SliverContent(
            sliver: SliverList.list(
              children: [
                PillboxStatusCard(snapshot: snapshot!, showButton: true),
                const SizedBox(height: 28),
                const SectionTitle('O que vai em cada dia'),
                const SizedBox(height: 14),
                _DayPicker(
                  selected: _day,
                  onSelected: (day) => setState(() => _day = day),
                ),
                const SizedBox(height: 18),
                _DaySlots(
                  key: ValueKey(_day),
                  medications: snapshot.medications,
                  day: Format.today().add(Duration(days: _day)),
                ),
              ],
            ),
          ),
        ],
      },
    );
  }
}

/// Until when the pillbox is full, who filled it, and the fill button.
class PillboxStatusCard extends StatelessWidget {
  const PillboxStatusCard({
    super.key,
    required this.snapshot,
    this.showButton = false,
    this.onTap,
  });

  final MedicationsSnapshot snapshot;
  final bool showButton;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final circle = CareCircle.of(context);
    final today = Format.today();
    final fill = snapshot.lastFill;
    final left = fill?.daysLeft(today) ?? 0;

    final (title, color) = switch (fill) {
      null => ('Ainda sem registro', AppColors.inkSoft),
      _ when left <= 0 => ('Precisa encher', AppColors.danger),
      _ when left == 1 => ('Acaba hoje', AppColors.orange),
      _ when left == 2 => ('Acaba amanhã', AppColors.orange),
      _ => (
        'Cheia até ${Format.relativeDay(fill.fullUntil).toLowerCase()}',
        AppColors.teal,
      ),
    };
    final detail = fill == null
        ? 'Quando encher, registre aqui: o estoque de casa se atualiza.'
        : '${circle.nameOf(fill.filledBy)} encheu '
              '${Format.relativeDay(fill.filledAt).toLowerCase()}, '
              'para ${fill.days} ${fill.days == 1 ? 'dia' : 'dias'}.';

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    color.withValues(alpha: 0.14),
                    AppColors.white,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.calendar_view_week_rounded, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Caixinha',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.inkSoft,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(Icons.chevron_right_rounded, color: AppColors.line),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            detail,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          if (fill != null && left > 0) ...[
            const SizedBox(height: 14),
            _DaysBar(fill: fill, today: today),
          ],
          if (showButton) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
              onPressed: () => showFillSheet(context),
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text('Enchi a caixinha'),
            ),
          ],
        ],
      ),
    );
  }
}

/// One segment per day filled; the past ones fade.
class _DaysBar extends StatelessWidget {
  const _DaysBar({required this.fill, required this.today});

  final PillboxFill fill;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final start = fill.fullUntil.subtract(Duration(days: fill.days - 1));
    return Row(
      children: [
        for (var i = 0; i < fill.days; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: start.add(Duration(days: i)).isBefore(today)
                    ? AppColors.sand
                    : AppColors.teal,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DayPicker extends StatelessWidget {
  const _DayPicker({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final today = Format.today();
    return Row(
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _DayChip(
              date: today.add(Duration(days: i)),
              isToday: i == 0,
              selected: selected == i,
              onTap: () => onSelected(i),
            ),
          ),
        ],
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.date,
    required this.isToday,
    required this.selected,
    required this.onTap,
  });

  final DateTime date;
  final bool isToday;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = selected ? AppColors.white : AppColors.ink;
    return Semantics(
      selected: selected,
      button: true,
      label: isToday ? 'Hoje' : Format.relativeDay(date),
      child: Material(
        color: selected ? AppColors.teal : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? AppColors.teal : AppColors.line,
              ),
            ),
            child: Column(
              children: [
                Text(
                  isToday
                      ? 'Hoje'
                      : Format.weekdaysShort[Format.weekdayIndex(date)],
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selected
                        ? AppColors.white.withValues(alpha: 0.85)
                        : AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${date.day}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DaySlots extends StatelessWidget {
  const _DaySlots({super.key, required this.medications, required this.day});

  final List<Medication> medications;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slots = pillboxFor(medications, day);
    final animate = !reduceMotion(context);

    if (slots.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Nada na caixinha neste dia.',
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
        ),
      );
    }

    var index = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: period, value: items) in slots.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: () {
              final card = AppCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        PeriodBadge(period, size: 34),
                        const SizedBox(width: 10),
                        Text(period.label, style: theme.textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final item in items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            const SizedBox(width: 44),
                            Expanded(
                              child: Text(
                                item.medication.fullName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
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
              );
              if (!animate) return card;
              return card
                  .animate(delay: (50 * index++).ms)
                  .fadeIn(duration: 240.ms)
                  .slideX(begin: 0.03, curve: Curves.easeOutCubic);
            }(),
          ),
      ],
    );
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
          SizedBox(height: 28),
          SkeletonBox(height: 60, radius: AppRadius.control),
          SizedBox(height: 18),
          SkeletonBox(height: 120, radius: AppRadius.card),
        ]),
      ),
    );
  }
}
