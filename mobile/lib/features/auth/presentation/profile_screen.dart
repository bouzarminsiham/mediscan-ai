import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/profile_controller.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _fullNameController = TextEditingController();
  bool _nameInitialized = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileControllerProvider);
    final profile = profileState.valueOrNull;
    if (profile != null && !_nameInitialized) {
      _fullNameController.text = profile.fullName ?? '';
      _nameInitialized = true;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: profileState.isLoading && profile == null
            ? const Center(child: CircularProgressIndicator())
            : profileState.hasError && profile == null
            ? _loadError(context, profileState.error)
            : _profileForm(
                context,
                profile?.email ?? '',
                profileState.isLoading,
              ),
      ),
    );
  }

  Widget _loadError(BuildContext context, Object? error) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(error?.toString() ?? 'Impossible de charger votre profil.'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => ref.invalidate(profileControllerProvider),
          child: const Text('Réessayer'),
        ),
      ],
    ),
  );

  Widget _profileForm(BuildContext context, String email, bool isLoading) =>
      ListView(
        children: [
          TextFormField(
            initialValue: email,
            readOnly: true,
            decoration: const InputDecoration(labelText: 'Adresse e-mail'),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('profile-full-name'),
            controller: _fullNameController,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Nom complet (facultatif)',
            ),
          ),
          if (ref.read(profileControllerProvider).error case final error?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '$error',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton(
            onPressed: isLoading ? null : () => _save(context),
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Enregistrer'),
          ),
        ],
      );

  Future<void> _save(BuildContext context) async {
    final value = _fullNameController.text.trim();
    final success = await ref
        .read(profileControllerProvider.notifier)
        .updateFullName(value.isEmpty ? null : value);
    if (success && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profil mis à jour.')));
    }
  }
}
