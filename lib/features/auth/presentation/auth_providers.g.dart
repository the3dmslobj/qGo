// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(authSession)
final authSessionProvider = AuthSessionProvider._();

final class AuthSessionProvider
    extends
        $FunctionalProvider<AsyncValue<Session?>, Session?, Stream<Session?>>
    with $FutureModifier<Session?>, $StreamProvider<Session?> {
  AuthSessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authSessionHash();

  @$internal
  @override
  $StreamProviderElement<Session?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Session?> create(Ref ref) {
    return authSession(ref);
  }
}

String _$authSessionHash() => r'1bb9ca80e621ef0a4823d44cc55d0f0ab61294d8';

/// The signed-in user's id, or null. Changes only on sign-in / sign-out, so
/// watchers don't rebuild on every token refresh.

@ProviderFor(currentUserId)
final currentUserIdProvider = CurrentUserIdProvider._();

/// The signed-in user's id, or null. Changes only on sign-in / sign-out, so
/// watchers don't rebuild on every token refresh.

final class CurrentUserIdProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// The signed-in user's id, or null. Changes only on sign-in / sign-out, so
  /// watchers don't rebuild on every token refresh.
  CurrentUserIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentUserIdProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentUserIdHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return currentUserId(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$currentUserIdHash() => r'a48bbbf4ed7001ad711dbede752bb7a65495d75c';

@ProviderFor(currentProfile)
final currentProfileProvider = CurrentProfileProvider._();

final class CurrentProfileProvider
    extends
        $FunctionalProvider<AsyncValue<Profile?>, Profile?, Stream<Profile?>>
    with $FutureModifier<Profile?>, $StreamProvider<Profile?> {
  CurrentProfileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentProfileProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentProfileHash();

  @$internal
  @override
  $StreamProviderElement<Profile?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Profile?> create(Ref ref) {
    return currentProfile(ref);
  }
}

String _$currentProfileHash() => r'72c1c2503e8c5032b4b21b576c200f75498ee15d';

/// Combines session + profile into one routing decision.

@ProviderFor(authGate)
final authGateProvider = AuthGateProvider._();

/// Combines session + profile into one routing decision.

final class AuthGateProvider
    extends $FunctionalProvider<AuthGate, AuthGate, AuthGate>
    with $Provider<AuthGate> {
  /// Combines session + profile into one routing decision.
  AuthGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authGateHash();

  @$internal
  @override
  $ProviderElement<AuthGate> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthGate create(Ref ref) {
    return authGate(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthGate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthGate>(value),
    );
  }
}

String _$authGateHash() => r'812535d9d79c9271acf2f5b52c011540a96cd770';

@ProviderFor(stallName)
final stallNameProvider = StallNameFamily._();

final class StallNameProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  StallNameProvider._({
    required StallNameFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'stallNameProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$stallNameHash();

  @override
  String toString() {
    return r'stallNameProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    final argument = this.argument as String;
    return stallName(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is StallNameProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$stallNameHash() => r'a09cefff3b30c289372e65e4248ce91d07bea1b6';

final class StallNameFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<String?>, String> {
  StallNameFamily._()
    : super(
        retry: null,
        name: r'stallNameProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  StallNameProvider call(String stallId) =>
      StallNameProvider._(argument: stallId, from: this);

  @override
  String toString() => r'stallNameProvider';
}
