import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/push/push_providers.dart';
import 'package:qgo/features/auth/data/auth_repository.dart';
import 'package:qgo/features/auth/data/profile_repository.dart';
import 'package:qgo/features/auth/presentation/auth_controller.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';

class _MockAuth extends Mock implements AuthRepository {}

class _MockProfiles extends Mock implements ProfileRepository {}

void main() {
  test(
    'signOut signs out even when nothing is listening to the controller',
    () async {
      final auth = _MockAuth();
      final profiles = _MockProfiles();
      when(auth.signOut).thenAnswer((_) async {});
      // A real network call: gives the unlistened controller time to dispose.
      when(() => profiles.updateFcmToken(any(), any())).thenAnswer(
        (_) => Future<void>.delayed(const Duration(milliseconds: 10)),
      );

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          profileRepositoryProvider.overrideWithValue(profiles),
          currentUserIdProvider.overrideWithValue('u1'),
          pushMessagingProvider.overrideWithValue(null),
        ],
      );
      addTearDown(container.dispose);

      // How the profile screen calls it: a read, no watch.
      await container.read(authControllerProvider.notifier).signOut();

      verify(() => profiles.updateFcmToken('u1', null)).called(1);
      verify(auth.signOut).called(1);
    },
  );
}
