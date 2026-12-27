import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final reminders = [
    ('Contrôle hebdomadaire', true),
    ('Suivi après une analyse', false),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rappels')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Rappels programmés',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          for (var index = 0; index < reminders.length; index++)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: SwitchListTile(
                title: Text(reminders[index].$1),
                subtitle: Text(reminders[index].$2 ? 'Activé' : 'Désactivé'),
                value: reminders[index].$2,
                activeThumbColor: AppColors.primary,
                onChanged: (enabled) {
                  setState(() {
                    reminders[index] = (reminders[index].$1, enabled);
                  });
                },
              ),
            ),
        ],
      ),
    );
  }
}
