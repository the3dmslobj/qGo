// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The student's cart. Kept in memory for the session and cleared when a
/// different user signs in, so carts never leak between accounts.

@ProviderFor(CartController)
final cartControllerProvider = CartControllerProvider._();

/// The student's cart. Kept in memory for the session and cleared when a
/// different user signs in, so carts never leak between accounts.
final class CartControllerProvider
    extends $NotifierProvider<CartController, Cart> {
  /// The student's cart. Kept in memory for the session and cleared when a
  /// different user signs in, so carts never leak between accounts.
  CartControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cartControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cartControllerHash();

  @$internal
  @override
  CartController create() => CartController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Cart value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Cart>(value),
    );
  }
}

String _$cartControllerHash() => r'5b469c3f39860f5144441b7dc69653af234c8a46';

/// The student's cart. Kept in memory for the session and cleared when a
/// different user signs in, so carts never leak between accounts.

abstract class _$CartController extends $Notifier<Cart> {
  Cart build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Cart, Cart>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Cart, Cart>,
              Cart,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The cart with every line refreshed from its stall's live menu, so an item
/// that sells out while it's in the cart is flagged straight away.

@ProviderFor(liveCart)
final liveCartProvider = LiveCartProvider._();

/// The cart with every line refreshed from its stall's live menu, so an item
/// that sells out while it's in the cart is flagged straight away.

final class LiveCartProvider extends $FunctionalProvider<Cart, Cart, Cart>
    with $Provider<Cart> {
  /// The cart with every line refreshed from its stall's live menu, so an item
  /// that sells out while it's in the cart is flagged straight away.
  LiveCartProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'liveCartProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$liveCartHash();

  @$internal
  @override
  $ProviderElement<Cart> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Cart create(Ref ref) {
    return liveCart(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Cart value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Cart>(value),
    );
  }
}

String _$liveCartHash() => r'787725f5e508125b491e9cdbdcea1bd18af3da01';
