// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clock.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The current time, re-emitted every 30 seconds so "Earliest pickup" and
/// open/closed states stay fresh while a screen is open.
///
/// Override in tests with a fixed `Stream.value(...)`.

@ProviderFor(clock)
final clockProvider = ClockProvider._();

/// The current time, re-emitted every 30 seconds so "Earliest pickup" and
/// open/closed states stay fresh while a screen is open.
///
/// Override in tests with a fixed `Stream.value(...)`.

final class ClockProvider
    extends
        $FunctionalProvider<AsyncValue<DateTime>, DateTime, Stream<DateTime>>
    with $FutureModifier<DateTime>, $StreamProvider<DateTime> {
  /// The current time, re-emitted every 30 seconds so "Earliest pickup" and
  /// open/closed states stay fresh while a screen is open.
  ///
  /// Override in tests with a fixed `Stream.value(...)`.
  ClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clockProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clockHash();

  @$internal
  @override
  $StreamProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<DateTime> create(Ref ref) {
    return clock(ref);
  }
}

String _$clockHash() => r'4adb4c9e05c57e2c2249f43407aa3223854a8594';
