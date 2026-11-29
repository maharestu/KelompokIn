import 'user_model.dart';

/// Payload response login/register khas Laravel Sanctum:
/// `{ "token": "...", "token_type": "Bearer", "user": { ... } }`
class AuthResponseModel {
  final String token;
  final String tokenType;
  final UserModel user;

  const AuthResponseModel({
    required this.token,
    this.tokenType = 'Bearer',
    required this.user,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    return AuthResponseModel(
      token: (json['token'] as String?) ?? '',
      tokenType: (json['token_type'] as String?) ?? 'Bearer',
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'token_type': tokenType,
      'user': user.toJson(),
    };
  }
}

