import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/auth_controller.dart';
import 'auth_form.dart';

/// Écran 2.
class RegisterScreen extends ConsumerWidget {
  const RegisterScreen({super.key, required this.onLoggedIn});

  final void Function(BuildContext context) onLoggedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Inscription')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          AuthForm(
            buttonLabel: "S'inscrire",
            loading: state.isLoading,
            error: state.hasError ? '${state.error}' : null,
            onSubmit: (email, password) async {
              final ok = await ref
                  .read(authControllerProvider.notifier)
                  .register(email, password);
              if (ok && context.mounted) onLoggedIn(context);
            },
          ),
        ],
      ),
    );
  }
}
