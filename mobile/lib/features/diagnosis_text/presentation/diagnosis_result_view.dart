import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../data/text_diagnosis.dart';

class DiagnosisResultView extends StatelessWidget {
  const DiagnosisResultView({super.key, required this.diagnosis});

  final TextDiagnosis diagnosis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (diagnosis.status == 'emergency')
          _Banner(
            icon: Icons.warning_amber_rounded,
            title: 'Urgence possible',
            text: diagnosis.message ?? '',
            color: AppColors.urgencyHigh,
          )
        else if (diagnosis.status == 'conclusive') ...[
          Text('Pistes possibles', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final h in diagnosis.top3) _HypothesisTile(hypothesis: h),
        ] else
          _Banner(
            icon: Icons.info_outline,
            title: diagnosis.status == 'too_short'
                ? 'Description trop courte'
                : 'Résultat non concluant',
            text: diagnosis.message ?? '',
            color: AppColors.urgencyMedium,
          ),
        const SizedBox(height: 12),
        Text(
          diagnosis.disclaimer,
          style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.title,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(text),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HypothesisTile extends StatelessWidget {
  const _HypothesisTile({required this.hypothesis});

  final Hypothesis hypothesis;

  @override
  Widget build(BuildContext context) {
    final percent = (hypothesis.confidence * 100).round();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE5E7EB)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  hypothesis.labelFr,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text('$percent %'),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: hypothesis.confidence,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
        ],
      ),
    );
  }
}
