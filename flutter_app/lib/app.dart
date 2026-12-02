import 'package:flutter/material.dart';

import 'providers/auth_provider.dart';
import 'providers/auth_scope.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';
import 'screens/sign_up_screen.dart';
import 'screens/splash_screen.dart';
import 'config/app_theme.dart';
import 'services/storage_service.dart';

/// Root widget: installs the theme, the session provider and the routes.
class ProductHubApp extends StatefulWidget {
  const ProductHubApp({super.key, required this.storage});

  final StorageService storage;

  @override
  State<ProductHubApp> createState() => _ProductHubAppState();
}

class _ProductHubAppState extends State<ProductHubApp> {
  late final AuthProvider _auth = AuthProvider(storage: widget.storage);

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      provider: _auth,
      child: MaterialApp(
        title: 'ProductHub',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: '/',
        routes: {
          '/': (_) => const SplashScreen(),
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const SignUpScreen(),
          '/forgot': (_) => const ForgotPasswordScreen(),
          '/main': (_) => const MainScreen(),
        },
      ),
    );
  }
}