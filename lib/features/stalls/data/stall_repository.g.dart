// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stall_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(stallRepository)
final stallRepositoryProvider = StallRepositoryProvider._();

final class StallRepositoryProvider
    extends
        $FunctionalProvider<StallRepository, StallRepository, StallRepository>
    with $Provider<StallRepository> {
  StallRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stallRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stallRepositoryHash();

  @$internal
  @override
  $ProviderElement<StallRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StallRepository create(Ref ref) {
    return stallRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StallRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StallRepository>(value),
    );
  }
}

String _$stallRepositoryHash() => r'486a6a4ff5e4b03096496f423ae68a6459981696';
