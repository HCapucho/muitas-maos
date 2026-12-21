import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/format/format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/tag.dart';
import '../../care_recipients/pages/care_recipient_scope.dart';
import '../../medications/data/medication.dart';
import '../data/prescription.dart';

/// Validity of a prescription as text and color.
({String label, Color color}) validityOf(Prescription prescription) {
  final days = prescription.daysLeft(Format.today());
  final until = prescription.validUntil;
  if (days == null || until == null) {
    return (label: 'Sem validade informada', color: AppColors.inkSoft);
  }
  if (days < 0) return (label: 'Vencida', color: AppColors.danger);
  if (days == 0) return (label: 'Vence hoje', color: AppColors.danger);
  if (days <= 15) {
    return (
      label: days == 1 ? 'Vence amanhã' : 'Vence em $days dias',
      color: AppColors.orange,
    );
  }
  return (label: 'Vale até ${Format.dayMonth(until)}', color: AppColors.teal);
}

class PrescriptionCard extends StatelessWidget {
  const PrescriptionCard({
    super.key,
    required this.prescription,
    required this.medications,
  });

  final Prescription prescription;
  final List<Medication> medications;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final validity = validityOf(prescription);
    final names = [
      for (final medication in medications)
        if (prescription.medicationIds.contains(medication.id))
          medication.fullName,
    ];
    final issued = prescription.issuedOn;

    return AppCard(
      onTap: () =>
          context.go('${context.personPath}/receitas/${prescription.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    validity.color.withValues(alpha: 0.13),
                    AppColors.white,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.description_rounded, color: validity.color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prescription.doctor ?? 'Receita',
                      style: theme.textTheme.titleMedium,
                    ),
                    if (issued != null)
                      Text(
                        'Emitida em ${Format.fullDate(issued)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.inkSoft,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Tag(validity.label, color: validity.color),
                        if (prescription.photoPath != null) ...[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.photo_camera_rounded,
                            size: 16,
                            color: AppColors.inkSoft,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Com foto',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.line),
            ],
          ),
          if (names.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final name in names)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: const ShapeDecoration(
                      color: AppColors.sand,
                      shape: StadiumBorder(),
                    ),
                    child: Text(name, style: theme.textTheme.labelSmall),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
