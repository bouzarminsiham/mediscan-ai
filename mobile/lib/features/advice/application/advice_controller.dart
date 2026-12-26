
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/advice_repository.dart';

final adviceRepositoryProvider = Provider<AdviceRepository>((ref) {
  return AdviceRepository();
});

final adviceControllerProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(adviceRepositoryProvider);
  return repository.getAdvice();
});
