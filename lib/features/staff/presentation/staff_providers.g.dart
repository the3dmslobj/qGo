// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'staff_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The signed-in staff member's stall id, or null for students.

@ProviderFor(staffStallId)
final staffStallIdProvider = StaffStallIdProvider._();

/// The signed-in staff member's stall id, or null for students.

final class StaffStallIdProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// The signed-in staff member's stall id, or null for students.
  StaffStallIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'staffStallIdProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$staffStallIdHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return staffStallId(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$staffStallIdHash() => r'6ff134579911c35c407367fb2172d9cf5cb333e7';

/// The staff member's own stall, live (paused, prep time, capacity).
/// Rebuilds whenever the stalls stream emits.

@ProviderFor(myStall)
final myStallProvider = MyStallProvider._();

/// The staff member's own stall, live (paused, prep time, capacity).
/// Rebuilds whenever the stalls stream emits.

final class MyStallProvider
    extends $FunctionalProvider<AsyncValue<Stall?>, Stall?, FutureOr<Stall?>>
    with $FutureModifier<Stall?>, $FutureProvider<Stall?> {
  /// The staff member's own stall, live (paused, prep time, capacity).
  /// Rebuilds whenever the stalls stream emits.
  MyStallProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myStallProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myStallHash();

  @$internal
  @override
  $FutureProviderElement<Stall?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Stall?> create(Ref ref) {
    return myStall(ref);
  }
}

String _$myStallHash() => r'0b35fa0b9acf9d38729f0233a78581a1b2a6b807';

/// The stall's orders placed today, live. Staff only.

@ProviderFor(stallOrders)
final stallOrdersProvider = StallOrdersProvider._();

/// The stall's orders placed today, live. Staff only.

final class StallOrdersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Order>>,
          List<Order>,
          Stream<List<Order>>
        >
    with $FutureModifier<List<Order>>, $StreamProvider<List<Order>> {
  /// The stall's orders placed today, live. Staff only.
  StallOrdersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stallOrdersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stallOrdersHash();

  @$internal
  @override
  $StreamProviderElement<List<Order>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Order>> create(Ref ref) {
    return stallOrders(ref);
  }
}

String _$stallOrdersHash() => r'73d78c1f413ab4e4e727136b0516a83fe6ea25d0';

/// One order from the live board, or null if it's gone.

@ProviderFor(stallOrder)
final stallOrderProvider = StallOrderFamily._();

/// One order from the live board, or null if it's gone.

final class StallOrderProvider
    extends $FunctionalProvider<Order?, Order?, Order?>
    with $Provider<Order?> {
  /// One order from the live board, or null if it's gone.
  StallOrderProvider._({
    required StallOrderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'stallOrderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$stallOrderHash();

  @override
  String toString() {
    return r'stallOrderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<Order?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Order? create(Ref ref) {
    final argument = this.argument as String;
    return stallOrder(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Order? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Order?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is StallOrderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$stallOrderHash() => r'7dde7ccdddda5ea7895f24199efe8c2087f72830';

/// One order from the live board, or null if it's gone.

final class StallOrderFamily extends $Family
    with $FunctionalFamilyOverride<Order?, String> {
  StallOrderFamily._()
    : super(
        retry: null,
        name: r'stallOrderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One order from the live board, or null if it's gone.

  StallOrderProvider call(String orderId) =>
      StallOrderProvider._(argument: orderId, from: this);

  @override
  String toString() => r'stallOrderProvider';
}

/// An order's items, fetched once and kept: they never change.

@ProviderFor(orderItems)
final orderItemsProvider = OrderItemsFamily._();

/// An order's items, fetched once and kept: they never change.

final class OrderItemsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<OrderItem>>,
          List<OrderItem>,
          FutureOr<List<OrderItem>>
        >
    with $FutureModifier<List<OrderItem>>, $FutureProvider<List<OrderItem>> {
  /// An order's items, fetched once and kept: they never change.
  OrderItemsProvider._({
    required OrderItemsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'orderItemsProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$orderItemsHash();

  @override
  String toString() {
    return r'orderItemsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<OrderItem>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<OrderItem>> create(Ref ref) {
    final argument = this.argument as String;
    return orderItems(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is OrderItemsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$orderItemsHash() => r'ee1e68506112c93e0783a28d5e07d3f1117ec54f';

/// An order's items, fetched once and kept: they never change.

final class OrderItemsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<OrderItem>>, String> {
  OrderItemsFamily._()
    : super(
        retry: null,
        name: r'orderItemsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// An order's items, fetched once and kept: they never change.

  OrderItemsProvider call(String orderId) =>
      OrderItemsProvider._(argument: orderId, from: this);

  @override
  String toString() => r'orderItemsProvider';
}

/// The stall's active invite codes. Refreshed by invalidating it after a
/// code is added or turned off.

@ProviderFor(stallInvites)
final stallInvitesProvider = StallInvitesProvider._();

/// The stall's active invite codes. Refreshed by invalidating it after a
/// code is added or turned off.

final class StallInvitesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<StaffInvite>>,
          List<StaffInvite>,
          FutureOr<List<StaffInvite>>
        >
    with
        $FutureModifier<List<StaffInvite>>,
        $FutureProvider<List<StaffInvite>> {
  /// The stall's active invite codes. Refreshed by invalidating it after a
  /// code is added or turned off.
  StallInvitesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stallInvitesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stallInvitesHash();

  @$internal
  @override
  $FutureProviderElement<List<StaffInvite>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<StaffInvite>> create(Ref ref) {
    return stallInvites(ref);
  }
}

String _$stallInvitesHash() => r'c914a174fed87f3e4c676a070d272c50db18033b';
