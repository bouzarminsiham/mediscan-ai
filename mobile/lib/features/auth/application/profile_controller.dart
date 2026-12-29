import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/token_storage.dart';
import '../data/profile_repository.dart';
import '../data/user_profile.dart';

final profileRepositoryProvider = Provider(
  (ref) => ProfileRepository(dio: ref.watch(apiDioProvider)),
);

final sessionRestoreProvider = FutureProvider.autoDispose<bool>((ref) async {
  final storage = ref.watch(tokenStorageProvider);
  final accessToken = await storage.readAccess();
  final refreshToken = await storage.readRefresh();
  if (accessToken == null && refreshToken == null) {
    return false;
  }

  try {
    await ref.watch(profileRepositoryProvider).getMe();
    return true;
  } on ProfileException {
    if (await storage.readAccess() == null &&
        await storage.readRefresh() == null) {
      return false;
    }
    rethrow;
  }
});

class ProfileController extends AutoDisposeAsyncNotifier<UserProfile> {
  @override
  Future<UserProfile> build() => ref.watch(profileRepositoryProvider).getMe();

  Future<bool> updateFullName(String? fullName) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).updateMe(fullName),
    );
    return !state.hasError;
  }
}

final profileControllerProvider =
    AsyncNotifierProvider.autoDispose<ProfileController, UserProfile>(
      ProfileController.new,
    );
