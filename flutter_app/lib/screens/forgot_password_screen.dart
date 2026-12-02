import 'package:flutter/material.dart';

import '../providers/auth_scope.dart';
import '../services/api_exception.dart';
import '../utils/snack.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_header.dart';
import '../widgets/primary_button.dart';
import 'verify_code_screen.dart';

/// Step 1 of the password reset flow: ask Laravel to email an OTP.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _submitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);

    try {
      final resendAfter = await AuthScope.read(context)
          .passwordResetService
          .requestCode(_emailController.text.trim());

      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => VerifyCodeScreen(
            email: _emailController.text.trim(),
            resendAfterSeconds: resendAfter,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(
        context,
        error.firstErrorFor('email') ?? error.message,
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    Icons.lock_reset_rounded,
                    size: 34,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 24),
                const AuthHeader(
                  title: 'Forgot your password?',
                  subtitle:
                      'Enter the email linked to your account. We will send a 6-digit verification code to reset your password.',
                ),
                const SizedBox(height: 28),
                AppTextField(
                  controller: _emailController,
                  label: 'Email',
                  hint: 'you@example.com',
                  icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  validator: Validators.email,
                  onSubmitted: _submitting ? null : _submit,
                ),
                const SizedBox(height: 26),
                PrimaryButton(
                  label: 'Send Verification Code',
                  isLoading: _submitting,
                  onPressed: _submit,
                  icon: Icons.send_outlined,
                ),
                const SizedBox(height: 18),
                const Text(
                  'The code expires after 15 minutes. If you do not see the email, check your spam folder.',
                  style: TextStyle(color: Color(0xFF64748B), height: 1.5, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}