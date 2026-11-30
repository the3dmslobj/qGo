// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// An order with its items and stall name, fetched once. Items never change;
/// use [liveOrderProvider] for status and timing.

@ProviderFor(order)
final orderProvider = OrderFamily._();

/// An order with its items and stall name, fetched once. Items never change;
/// use [liveOrderProvider] for status and timing.

final class OrderProvider
    extends $FunctionalProvider<AsyncValue<Order>, Order, FutureOr<Order>>
    with $FutureModifier<Order>, $FutureProvider<Order> {
  /// An order with its items and stall name, fetched once. Items never change;
  /// use [liveOrderProvider] for status and timing.
  OrderProvider._({
    required OrderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'orderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$orderHash();

  @override
  String toString() {
    return r'orderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Order> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Order> create(Ref ref) {
    final argument = this.argument as String;
    return order(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is OrderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$orderHash() => r'62b92f2123b1ef77b9e7c27e2ed2473ff00b41f0';

/// An order with its items and stall name, fetched once. Items never change;
/// use [liveOrderProvider] for status and timing.

final class OrderFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Order>, String> {
  OrderFamily._()
    : super(
        retry: null,
        name: r'orderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// An order with its items and stall name, fetched once. Items never change;
  /// use [liveOrderProvider] for status and timing.

  OrderProvider call(String orderId) =>
      OrderProvider._(argument: orderId, from: this);

  @override
  String toString() => r'orderProvider';
}

/// The order row, live. Null if it isn't visible to this user.

@ProviderFor(liveOrder)
final liveOrderProvider = LiveOrderFamily._();

/// The order row, live. Null if it isn't visible to this user.

final class LiveOrderProvider
    extends $FunctionalProvider<AsyncValue<Order?>, Order?, Stream<Order?>>
    with $FutureModifier<Order?>, $StreamProvider<Order?> {
  /// The order row, live. Null if it isn't visible to this user.
  LiveOrderProvider._({
    required LiveOrderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'liveOrderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$liveOrderHash();

  @override
  String toString() {
    return r'liveOrderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Order?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Order?> create(Ref ref) {
    final argument = this.argument as String;
    return liveOrder(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LiveOrderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$liveOrderHash() => r'3405dd819e007ab6bb5df3588f02ade4daf38b39';

/// The order row, live. Null if it isn't visible to this user.

final class LiveOrderFamily extends $Family
    with $FunctionalFamilyOverride<Stream<Order?>, String> {
  LiveOrderFamily._()
    : super(
        retry: null,
        name: r'liveOrderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The order row, live. Null if it isn't visible to this user.

  LiveOrderProvider call(String orderId) =>
      LiveOrderProvider._(argument: orderId, from: this);

  @override
  String toString() => r'liveOrderProvider';
}

/// The signed-in student's recent orders, newest first, live.

@ProviderFor(myOrders)
final myOrdersProvider = MyOrdersProvider._();

/// The signed-in student's recent orders, newest first, live.

final class MyOrdersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Order>>,
          List<Order>,
          Stream<List<Order>>
        >
    with $FutureModifier<List<Order>>, $StreamProvider<List<Order>> {
  /// The signed-in student's recent orders, newest first, live.
  MyOrdersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myOrdersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myOrdersHash();

  @$internal
  @override
  $StreamProviderElement<List<Order>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Order>> create(Ref ref) {
    return myOrders(ref);
  }
}

String _$myOrdersHash() => r'22107f04d1d60476572a54840e8c73a84e0229e0';

/// Places the cart as an order. State is the placed order, `null` before.
///
/// One request id is kept per checkout and reused on retries, so a double
/// tap or a retry after a dropped connection never creates a second order.

@ProviderFor(PlaceOrderController)
final placeOrderControllerProvider = PlaceOrderControllerProvider._();

/// Places the cart as an order. State is the placed order, `null` before.
///
/// One request id is kept per checkout and reused on retries, so a double
/// tap or a retry after a dropped connection never creates a second order.
final class PlaceOrderControllerProvider
    extends $AsyncNotifierProvider<PlaceOrderController, Order?> {
  /// Places the cart as an order. State is the placed order, `null` before.
  ///
  /// One request id is kept per checkout and reused on retries, so a double
  /// tap or a retry after a dropped connection never creates a second order.
  PlaceOrderControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'placeOrderControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$placeOrderControllerHash();

  @$internal
  @override
  PlaceOrderController create() => PlaceOrderController();
}

String _$placeOrderControllerHash() =>
    r'6d6c4d2874958d959a50fcb9883c47ac27e4c276';

/// Places the cart as an order. State is the placed order, `null` before.
///
/// One request id is kept per checkout and reused on retries, so a double
/// tap or a retry after a dropped connection never creates a second order.

abstract class _$PlaceOrderController extends $AsyncNotifier<Order?> {
  FutureOr<Order?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Order?>, Order?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Order?>, Order?>,
              AsyncValue<Order?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
