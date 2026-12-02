import '../models/user.dart';
import 'api_client.dart';

/// Result of a successful authentication call.
class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final User user;
}

/// All /auth related endpoints of the Laravel API.
class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final json = await _api.post('/register', body: {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });

    return AuthResult(
      token: json['token'] as String,
      user: User.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final json = await _api.post('/login', body: {
      'email': email,
      'password': password,
    });

    return AuthResult(
      token: json['token'] as String,
      user: User.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  Future<User> me() async {
    final json = await _api.get('/user');
    return User.fromJson(json['user'] as Map<String, dynamic>);
  }

  Future<void> logout() => _api.post('/logout');
}