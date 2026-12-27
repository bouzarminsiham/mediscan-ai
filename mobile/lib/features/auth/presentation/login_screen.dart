import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/auth_controller.dart';
import 'auth_form.dart';
import 'register_screen.dart';

/// Écran 1.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key, required this.onLoggedIn});

  final void Function(BuildContext context) onLoggedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Connexion')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          AuthForm(
            buttonLabel: 'Se connecter',
            loading: state.isLoading,
            error: state.hasError ? '${state.error}' : null,
            onSubmit: (email, password) async {
              final ok = await ref
                  .read(authControllerProvider.notifier)
                  .login(email, password);
              if (ok && context.mounted) onLoggedIn(context);
            },
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => RegisterScreen(onLoggedIn: onLoggedIn),
              ),
            ),
            child: const Text('Créer un compte'),
          ),
        ],
      ),
    );
  }
}
