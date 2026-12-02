import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';

/// Wraps SharedPreferences so the rest of the app never touches raw keys.
///
/// Stored values:
///  - onboarding_completed : bool
///  - auth_token           : String (Sanctum Bearer token)
///  - auth_user            : String (JSON encoded user)
class StorageService {
  StorageService._(this._prefs);

  static const String _kOnboarding = 'onboarding_completed';
  static const String _kToken = 'auth_token';
  static const String _kUser = 'auth_user';

  final SharedPreferences _prefs;

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService._(prefs);
  }

  bool get onboardingCompleted => _prefs.getBool(_kOnboarding) ?? false;

  Future<void> completeOnboarding() => _prefs.setBool(_kOnboarding, true);

  Future<void> resetOnboarding() => _prefs.remove(_kOnboarding);

  String? get token {
    final value = _prefs.getString(_kToken);
    if (value == null || value.isEmpty) return null;
    return value;
  }

  User? get cachedUser {
    final raw = _prefs.getString(_kUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      return User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return null;
    }
  }

  Future<void> saveSession({required String token, required User user}) async {
    await _prefs.setString(_kToken, token);
    await _prefs.setString(_kUser, user.encoded);
  }

  Future<void> saveUser(User user) => _prefs.setString(_kUser, user.encoded);

  /// Called on logout and when the API answers 401.
  Future<void> clearSession() async {
    await _prefs.remove(_kToken);
    await _prefs.remove(_kUser);
  }
}