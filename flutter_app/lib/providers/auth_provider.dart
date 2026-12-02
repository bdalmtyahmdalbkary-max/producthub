import 'package:flutter/foundation.dart';

import '../models/user.dart';
import '../services/api_client.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../services/password_reset_service.dart';
import '../services/product_service.dart';
import '../services/storage_service.dart';

/// Application session state.
///
/// Holds the Sanctum token, the current user, and the onboarding flag.
/// Screens listen to this object through [AuthScope] and rebuild on change.
class AuthProvider extends ChangeNotifier {
  AuthProvider({required StorageService storage})
      : _storage = storage {
    _api = ApiClient()
      ..tokenProvider = (() => _storage.token)
      ..onUnauthorized = _handleUnauthorized;

    authService = AuthService(_api);
    productService = ProductService(_api);
    passwordResetService = PasswordResetService(_api);

    _token = _storage.token;
    _user = _storage.cachedUser;
  }

  final StorageService _storage;

  late final ApiClient _api;
  late final AuthService authService;
  late final ProductService productService;
  late final PasswordResetService passwordResetService;

  String? _token;
  User? _user;
  bool _busy = false;

  String? get token => _token;
  User? get user => _user;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
  bool get isBusy => _busy;
  bool get onboardingCompleted => _storage.onboardingCompleted;

  /// Opens the app on Home when a saved token exists.
  bool get hasSession => isAuthenticated;

  void setBusy(bool value) {
    if (_busy == value) return;
    _busy = value;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await _storage.completeOnboarding();
    notifyListeners();
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final result = await authService.register(
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );

    await _storage.saveSession(token: result.token, user: result.user);
    _token = result.token;
    _user = result.user;
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    final result = await authService.login(email: email, password: password);

    await _storage.saveSession(token: result.token, user: result.user);
    _token = result.token;
    _user = result.user;
    notifyListeners();
  }

  /// Refreshes the profile from GET /api/user (favorites counter included).
  Future<void> refreshProfile() async {
    if (!isAuthenticated) return;

    try {
      final user = await authService.me();
      _user = user;
      await _storage.saveUser(user);
      notifyListeners();
    } on ApiException {
      // Keep the cached user; a 401 already triggered _handleUnauthorized.
    }
  }

  Future<void> logout() async {
    setBusy(true);
    try {
      if (isAuthenticated) {
        await authService.logout();
      }
    } on ApiException {
      // Even if the network call fails the local session must be cleared.
    } finally {
      await _clearLocalSession();
      setBusy(false);
    }
  }

  Future<void> _clearLocalSession() async {
    await _storage.clearSession();
    _token = null;
    _user = null;
    notifyListeners();
  }

  void _handleUnauthorized() {
    if (isAuthenticated) {
      _clearLocalSession();
    }
  }
}