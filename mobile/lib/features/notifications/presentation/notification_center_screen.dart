import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import 'reminders_screen.dart';

class NotificationCenterScreen extends StatelessWidget {
  const NotificationCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final notifications = [
      (
        'Nouveau conseil disponible',
        'Consultez les recommandations pour prendre soin de votre peau.',
        true,
      ),
      (
        'Rappel de suivi',
        'N’oubliez pas de mettre à jour votre analyse.',
        false,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Gérer les rappels',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RemindersScreen()),
              );
            },
            icon: const Icon(Icons.schedule_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Votre activité',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          for (final item in notifications)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: item.$3
                      ? AppColors.surfaceTint
                      : AppColors.grey,
                  child: Icon(
                    item.$3
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_outlined,
                    color: AppColors.primary,
                  ),
                ),
                title: Text(item.$1),
                subtitle: Text(item.$2),
                trailing: item.$3
                    ? const Text(
                        'Non lu',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                        ),
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}
