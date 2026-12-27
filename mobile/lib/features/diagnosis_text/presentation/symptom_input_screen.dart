import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/diagnosis_controller.dart';
import 'diagnosis_result_view.dart';

// Doit rester égal à MIN_WORDS dans backend/.../text_rules.py
const kMinWords = 8;

const _suggestions = ['fièvre', 'toux', 'fatigue', 'maux de tête', 'nausée'];

class SymptomInputScreen extends ConsumerStatefulWidget {
  const SymptomInputScreen({super.key});

  @override
  ConsumerState<SymptomInputScreen> createState() => _SymptomInputScreenState();
}

class _SymptomInputScreenState extends ConsumerState<SymptomInputScreen> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _wordCount {
    final t = _controller.text.trim();
    return t.isEmpty ? 0 : t.split(RegExp(r'\s+')).length;
  }

  void _addSuggestion(String s) {
    final t = _controller.text.trim();
    final text = t.isEmpty ? s : '$t, $s';
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    ref
        .read(diagnosisControllerProvider.notifier)
        .analyze(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(diagnosisControllerProvider);
    final canSubmit = _wordCount >= kMinWords && !state.isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Décrire mes symptômes')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _controller,
                        minLines: 5,
                        maxLines: 8,
                        maxLength: 2000,
                        decoration: const InputDecoration(
                          hintText:
                              'Décrivez ce que vous ressentez, depuis quand...',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_wordCount / $kMinWords mots minimum',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final s in _suggestions)
                            ActionChip(
                              label: Text(s),
                              onPressed: () => _addSuggestion(s),
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      state.when(
                        data: (d) => d == null
                            ? const SizedBox.shrink()
                            : DiagnosisResultView(diagnosis: d),
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (e, _) => Text(
                          e.toString(),
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: canSubmit ? _submit : null,
                  child: const Text('Analyser'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
