// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Holds the in-flight state of auth actions (loading / error) for the UI.
/// Navigation is never done here: the router reacts to the session itself.

@ProviderFor(AuthController)
final authControllerProvider = AuthControllerProvider._();

/// Holds the in-flight state of auth actions (loading / error) for the UI.
/// Navigation is never done here: the router reacts to the session itself.
final class AuthControllerProvider
    extends $AsyncNotifierProvider<AuthController, void> {
  /// Holds the in-flight state of auth actions (loading / error) for the UI.
  /// Navigation is never done here: the router reacts to the session itself.
  AuthControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authControllerHash();

  @$internal
  @override
  AuthController create() => AuthController();
}

String _$authControllerHash() => r'bd8a3df3262001a3673f123f1cd815abbca62def';

/// Holds the in-flight state of auth actions (loading / error) for the UI.
/// Navigation is never done here: the router reacts to the session itself.

abstract class _$AuthController extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
