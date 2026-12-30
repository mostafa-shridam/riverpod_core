// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../auth_remote_source.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The source the app uses. The mock only in [Flavor.dev] while
/// [authUseMockSource] is on; staging and prod always call the real
/// endpoints (D-046).

@ProviderFor(authRemoteSource)
final authRemoteSourceProvider = AuthRemoteSourceProvider._();

/// The source the app uses. The mock only in [Flavor.dev] while
/// [authUseMockSource] is on; staging and prod always call the real
/// endpoints (D-046).

final class AuthRemoteSourceProvider
    extends
        $FunctionalProvider<
          AuthRemoteSource,
          AuthRemoteSource,
          AuthRemoteSource
        >
    with $Provider<AuthRemoteSource> {
  /// The source the app uses. The mock only in [Flavor.dev] while
  /// [authUseMockSource] is on; staging and prod always call the real
  /// endpoints (D-046).
  AuthRemoteSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authRemoteSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authRemoteSourceHash();

  @$internal
  @override
  $ProviderElement<AuthRemoteSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthRemoteSource create(Ref ref) {
    return authRemoteSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRemoteSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRemoteSource>(value),
    );
  }
}

String _$authRemoteSourceHash() => r'209d1359fa2df7cd752c4dcd476035f5c8f0b9e8';
