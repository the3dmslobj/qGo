// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'slot_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Today's slots for every stall, live.

@ProviderFor(todaySlots)
final todaySlotsProvider = TodaySlotsProvider._();

/// Today's slots for every stall, live.

final class TodaySlotsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Slot>>,
          List<Slot>,
          Stream<List<Slot>>
        >
    with $FutureModifier<List<Slot>>, $StreamProvider<List<Slot>> {
  /// Today's slots for every stall, live.
  TodaySlotsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todaySlotsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todaySlotsHash();

  @$internal
  @override
  $StreamProviderElement<List<Slot>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<Slot>> create(Ref ref) {
    return todaySlots(ref);
  }
}

String _$todaySlotsHash() => r'a25dfd0e9633788a38047e02c2dcdd747bedb8ad';
