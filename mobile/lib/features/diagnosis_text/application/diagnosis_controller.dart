import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/text_diagnosis.dart';
import '../data/text_diagnosis_repository.dart';

final textDiagnosisRepositoryProvider = Provider(
  (ref) => TextDiagnosisRepository(),
);

/// Garde l'état de l'analyse : rien / chargement / résultat / erreur.
class DiagnosisController extends AsyncNotifier<TextDiagnosis?> {
  @override
  Future<TextDiagnosis?> build() async => null; // au départ : rien

  Future<void> analyze(String symptoms) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(textDiagnosisRepositoryProvider).analyze(symptoms),
    );
  }
}

final diagnosisControllerProvider =
    AsyncNotifierProvider<DiagnosisController, TextDiagnosis?>(
      DiagnosisController.new,
    );
