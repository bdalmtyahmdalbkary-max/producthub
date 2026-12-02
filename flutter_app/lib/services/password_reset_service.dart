import 'api_client.dart';

/// Endpoints used by the Forgot Password -> Verify Code -> Reset Password flow.
///
/// [requestCode] returns the number of seconds to wait before a resend.
class PasswordResetService {
  PasswordResetService(this._api);

  final ApiClient _api;

  Future<int> requestCode(String email) async {
    final json = await _api.post('/forgot-password', body: {'email': email});

    final retryAfter = json['retry_after'];
    if (retryAfter is num) return retryAfter.toInt();

    final resendAfter = json['resend_after_seconds'];
    if (resendAfter is num) return resendAfter.toInt();

    return 60;
  }

  /// Returns the one-time token required by [resetPassword].
  Future<String> verifyCode({
    required String email,
    required String code,
  }) async {
    final json = await _api.post('/verify-code', body: {
      'email': email,
      'code': code,
    });

    return json['reset_token'] as String;
  }

  Future<void> resetPassword({
    required String email,
    required String resetToken,
    required String password,
    required String passwordConfirmation,
  }) {
    return _api.post('/reset-password', body: {
      'email': email,
      'reset_token': resetToken,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
  }
}