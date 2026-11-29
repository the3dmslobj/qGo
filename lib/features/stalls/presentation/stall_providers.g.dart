// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stall_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(stalls)
final stallsProvider = StallsProvider._();

final class StallsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Stall>>,
          List<Stall>,
          Stream<List<Stall>>
        >
    with $FutureModifier<List<Stall>>, $StreamProvider<List<Stall>> {
  StallsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stallsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stallsHash();

  @$internal
  @override
  $StreamProviderElement<List<Stall>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Stall>> create(Ref ref) {
    return stalls(ref);
  }
}

String _$stallsHash() => r'39ec3bdd0c3526eb387f369d1615a573f5326efd';

@ProviderFor(stallMenu)
final stallMenuProvider = StallMenuFamily._();

final class StallMenuProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MenuItem>>,
          List<MenuItem>,
          Stream<List<MenuItem>>
        >
    with $FutureModifier<List<MenuItem>>, $StreamProvider<List<MenuItem>> {
  StallMenuProvider._({
    required StallMenuFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'stallMenuProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$stallMenuHash();

  @override
  String toString() {
    return r'stallMenuProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<MenuItem>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<MenuItem>> create(Ref ref) {
    final argument = this.argument as String;
    return stallMenu(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is StallMenuProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$stallMenuHash() => r'4cff4101d13a771111ab7554a97d962e7ee77ed4';

final class StallMenuFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<MenuItem>>, String> {
  StallMenuFamily._()
    : super(
        retry: null,
        name: r'stallMenuProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  StallMenuProvider call(String stallId) =>
      StallMenuProvider._(argument: stallId, from: this);

  @override
  String toString() => r'stallMenuProvider';
}
