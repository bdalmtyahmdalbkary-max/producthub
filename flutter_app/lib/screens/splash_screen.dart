import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../providers/auth_provider.dart';
import '../providers/auth_scope.dart';
import '../widgets/app_logo.dart';
import 'onboarding_screen.dart';

/// Shown first on every launch. Waits for the minimum splash duration,
/// then routes based on the SharedPreferences flags.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final auth = AuthScope.read(context);

    // Keep the branding visible for a moment, never longer than necessary.
    await Future<void>.delayed(AppConfig.splashMinimumDuration);

    if (!mounted) return;

    _route(auth);
  }

  void _route(AuthProvider auth) {
    final navigator = Navigator.of(context);

    if (!auth.onboardingCompleted) {
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
      return;
    }

    // A stored Sanctum token means the user is still logged in.
    navigator.pushReplacementNamed(auth.hasSession ? '/main' : '/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFF6366F1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              const AppLogo(size: 104),
              const SizedBox(height: 26),
              const Text(
                'ProductHub',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Discover products you will love',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 15),
              ),
              const Spacer(),
              const SizedBox(
                height: 26,
                width: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 42),
            ],
          ),
        ),
      ),
    );
  }
}