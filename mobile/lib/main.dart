import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/api_client.dart';
import 'core/theme.dart';
import 'features/auth/application/auth_controller.dart';
import 'features/auth/application/profile_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/profile_screen.dart';
import 'features/diagnosis_text/presentation/home_screen.dart';

void main() {
  runApp(const ProviderScope(child: MediApp()));
}

final _navigatorKey = GlobalKey<NavigatorState>();

class MediApp extends ConsumerWidget {
  const MediApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<bool>(sessionExpiredProvider, (previous, expired) {
      if (!expired) {
        return;
      }
      ref.read(sessionExpiredProvider.notifier).state = false;
      _navigatorKey.currentState?.pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(
          builder: (_) => LoginScreen(onLoggedIn: _openHome),
        ),
        (route) => false,
      );
    });

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'MediScan AI',
      theme: buildAppTheme(),
      home: SessionGate(onLoggedIn: _openHome),
    );
  }
}

class SessionGate extends ConsumerWidget {
  const SessionGate({super.key, required this.onLoggedIn});

  final void Function(BuildContext context) onLoggedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionRestoreProvider);
    return session.when(
      data: (isAuthenticated) => isAuthenticated
          ? const AuthenticatedHome()
          : LoginScreen(onLoggedIn: onLoggedIn),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(title: const Text('Vérification de la session')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Impossible de vérifier votre session. '
                  'Vérifiez votre connexion.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(sessionRestoreProvider),
                  child: const Text('Réessayer'),
                ),
                TextButton(
                  onPressed: () => onLoggedIn(context),
                  child: const Text('Se connecter'),
                ),
              ],
            ),
          ),
        ),
      ),
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}

class AuthenticatedHome extends ConsumerWidget {
  const AuthenticatedHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('MediScan AI'),
        actions: [
          IconButton(
            tooltip: 'Mon profil',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
            ),
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Déconnexion',
            onPressed: authState.isLoading ? null : () => _logout(context, ref),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: const HomeScreen(),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final success = await ref.read(authControllerProvider.notifier).logout();
    if (!context.mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final error = success
        ? null
        : ref.read(authControllerProvider).error?.toString();
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(
        builder: (_) => LoginScreen(onLoggedIn: _openHome),
      ),
      (route) => false,
    );
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }
}

void _openHome(BuildContext context) => Navigator.pushAndRemoveUntil<void>(
  context,
  MaterialPageRoute<void>(builder: (_) => const AuthenticatedHome()),
  (route) => false,
);
