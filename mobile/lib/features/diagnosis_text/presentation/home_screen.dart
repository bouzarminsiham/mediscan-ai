import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../notifications/presentation/notification_center_screen.dart';
import 'symptom_input_screen.dart';

class _RecentResult {
  const _RecentResult(this.title, this.confidence, this.color);
  final String title;
  final int confidence;
  final Color color;
}

// Fausses données, à remplacer par l'historique de M4.
const _recent = [
  _RecentResult('Nævus mélanocytaire', 87, AppColors.urgencyLow),
  _RecentResult('Texte - maux de gorge', 72, AppColors.urgencyMedium),
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openSymptoms(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SymptomInputScreen()));
  }

  void _openPhoto(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("L'analyse photo est développée par M2.")),
    );
  }

  void _openNotifications(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const NotificationCenterScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Bonjour', style: theme.textTheme.titleLarge),
                ),
                IconButton(
                  tooltip: 'Notifications',
                  onPressed: () => _openNotifications(context),
                  icon: const Icon(Icons.notifications_outlined),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Que souhaitez-vous faire ?',
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 20),
            _ActionCard(
              title: 'Analyser une photo',
              subtitle: 'Lésion cutanée',
              icon: Icons.photo_camera_outlined,
              filled: true,
              onTap: () => _openPhoto(context),
            ),
            const SizedBox(height: 12),
            _ActionCard(
              title: 'Décrire mes symptômes',
              subtitle: 'Texte libre',
              icon: Icons.edit_note,
              filled: false,
              onTap: () => _openSymptoms(context),
            ),
            const SizedBox(height: 28),
            Text('Derniers résultats', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final r in _recent) _ResultTile(result: r),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : AppColors.primary;
    return Material(
      color: filled ? AppColors.primary : AppColors.surfaceTint,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: fg, width: 2),
                ),
                child: Icon(icon, color: fg),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: fg,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(subtitle, style: TextStyle(color: fg, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.result});

  final _RecentResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE5E7EB)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: result.color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.title,
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  'Confiance ${result.confidence} %',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
