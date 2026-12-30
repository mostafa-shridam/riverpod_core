import 'package:freezed_annotation/freezed_annotation.dart';

part 'generated/auth_tokens.freezed.dart';
part 'generated/auth_tokens.g.dart';

/// Access and refresh tokens. Stored only in `SecureStorage`.
@freezed
abstract class AuthTokens with _$AuthTokens {
  const factory AuthTokens({
    required String accessToken,
    required String refreshToken,
  }) = _AuthTokens;

  factory AuthTokens.fromJson(Map<String, dynamic> json) =>
      _$AuthTokensFromJson(json);
}
