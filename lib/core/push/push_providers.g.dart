// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Firebase messaging, or null when push isn't set up. Overridden in
/// `main()` with the result of `initPush()`.

@ProviderFor(pushMessaging)
final pushMessagingProvider = PushMessagingProvider._();

/// Firebase messaging, or null when push isn't set up. Overridden in
/// `main()` with the result of `initPush()`.

final class PushMessagingProvider
    extends $FunctionalProvider<PushMessaging?, PushMessaging?, PushMessaging?>
    with $Provider<PushMessaging?> {
  /// Firebase messaging, or null when push isn't set up. Overridden in
  /// `main()` with the result of `initPush()`.
  PushMessagingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushMessagingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushMessagingHash();

  @$internal
  @override
  $ProviderElement<PushMessaging?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PushMessaging? create(Ref ref) {
    return pushMessaging(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushMessaging? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushMessaging?>(value),
    );
  }
}

String _$pushMessagingHash() => r'4dab53858c393571788905f3a5f94a81c2088980';

/// Keeps `profiles.fcm_token` in step with this device: saved after sign-in,
/// updated when Firebase rotates it, cleared on sign-out ([unregister]).
///
/// Everything here is best effort: push failing must never break sign-in.

@ProviderFor(PushSync)
final pushSyncProvider = PushSyncProvider._();

/// Keeps `profiles.fcm_token` in step with this device: saved after sign-in,
/// updated when Firebase rotates it, cleared on sign-out ([unregister]).
///
/// Everything here is best effort: push failing must never break sign-in.
final class PushSyncProvider extends $NotifierProvider<PushSync, void> {
  /// Keeps `profiles.fcm_token` in step with this device: saved after sign-in,
  /// updated when Firebase rotates it, cleared on sign-out ([unregister]).
  ///
  /// Everything here is best effort: push failing must never break sign-in.
  PushSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushSyncHash();

  @$internal
  @override
  PushSync create() => PushSync();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$pushSyncHash() => r'bd2ba5cf342f656d38b38cb10bc2130643e6c145';

/// Keeps `profiles.fcm_token` in step with this device: saved after sign-in,
/// updated when Firebase rotates it, cleared on sign-out ([unregister]).
///
/// Everything here is best effort: push failing must never break sign-in.

abstract class _$PushSync extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
