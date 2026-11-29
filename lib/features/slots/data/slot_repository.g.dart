// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'slot_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(slotRepository)
final slotRepositoryProvider = SlotRepositoryProvider._();

final class SlotRepositoryProvider
    extends $FunctionalProvider<SlotRepository, SlotRepository, SlotRepository>
    with $Provider<SlotRepository> {
  SlotRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'slotRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$slotRepositoryHash();

  @$internal
  @override
  $ProviderElement<SlotRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SlotRepository create(Ref ref) {
    return slotRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SlotRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SlotRepository>(value),
    );
  }
}

String _$slotRepositoryHash() => r'3556b017411bdceab68687637a9a95b60b4adaa7';
