import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/api_client.dart';
import 'core/theme.dart';
import 'features/auth/presentation/login_screen.dart';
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
      home: LoginScreen(onLoggedIn: _openHome),
    );
  }
}

void _openHome(BuildContext context) => Navigator.pushAndRemoveUntil(
  context,
  MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
  (route) => false,
);
