import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/diagnosis_text/presentation/home_screen.dart';

void main() {
  runApp(const ProviderScope(child: MediApp()));
}

class MediApp extends StatelessWidget {
  const MediApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediScan AI',
      theme: buildAppTheme(),
      home: LoginScreen(
        onLoggedIn: (context) => Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
          (route) => false,
        ),
      ),
    );
  }
}
