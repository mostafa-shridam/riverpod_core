// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../register_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Registration form state. Success signs the new user in.

@ProviderFor(RegisterController)
final registerControllerProvider = RegisterControllerProvider._();

/// Registration form state. Success signs the new user in.
final class RegisterControllerProvider
    extends $AsyncNotifierProvider<RegisterController, void> {
  /// Registration form state. Success signs the new user in.
  RegisterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'registerControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$registerControllerHash();

  @$internal
  @override
  RegisterController create() => RegisterController();
}

String _$registerControllerHash() =>
    r'211c99e16e0edc943cfafa223ad0c068fc493ef1';

/// Registration form state. Success signs the new user in.

abstract class _$RegisterController extends $AsyncNotifier<void> {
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
