import 'package:material_ui/material_ui.dart';

/// Champs et bouton communs à la connexion et à l'inscription.
class AuthForm extends StatefulWidget {
  const AuthForm({
    super.key,
    required this.buttonLabel,
    required this.loading,
    required this.onSubmit,
    this.error,
  });

  final String buttonLabel;
  final bool loading;
  final String? error;
  final void Function(String email, String password) onSubmit;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Mot de passe'),
        ),
        const SizedBox(height: 12),
        if (widget.error != null) Text(widget.error!),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: widget.loading
              ? null
              : () => widget.onSubmit(_email.text.trim(), _password.text),
          child: Text(widget.loading ? 'Patientez...' : widget.buttonLabel),
        ),
      ],
    );
  }
}
