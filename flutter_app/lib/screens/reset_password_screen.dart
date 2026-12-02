import 'package:flutter/material.dart';

import '../providers/auth_scope.dart';
import '../services/api_exception.dart';
import '../utils/snack.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';

/// Step 3: set the new password using the one-time token from verify-code.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.email,
    required this.resetToken,
  });

  final String email;
  final String resetToken;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _submitting = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);

    try {
      await AuthScope.read(context).passwordResetService.resetPassword(
            email: widget.email,
            resetToken: widget.resetToken,
            password: _passwordController.text,
            passwordConfirmation: _confirmController.text,
          );

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.check_circle_outline, size: 40, color: Color(0xFF16A34A)),
          title: const Text('Password updated'),
          content: const Text(
            'Your password has been changed. You can now log in with your new password.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Go to Login'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(
        context,
        error.firstErrorFor('password') ?? error.firstErrorFor('reset_token') ?? error.message,
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Reset password'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose a new password',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                  'Setting a new password for ${widget.email}. You will be logged out everywhere else.',
                  style: const TextStyle(color: Color(0xFF64748B), height: 1.55),
                ),
                const SizedBox(height: 28),
                AppTextField(
                  controller: _passwordController,
                  label: 'New Password',
                  hint: 'At least 8 characters',
                  icon: Icons.lock_outline,
                  obscure: true,
                  textInputAction: TextInputAction.next,
                  validator: Validators.password,
                ),
                const SizedBox(height: 18),
                AppTextField(
                  controller: _confirmController,
                  label: 'Confirm Password',
                  hint: 'Repeat the new password',
                  icon: Icons.lock_reset_outlined,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  validator: (value) =>
                      Validators.confirmPassword(value, _passwordController.text),
                  onSubmitted: _submitting ? null : _submit,
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  label: 'Reset Password',
                  isLoading: _submitting,
                  onPressed: _submit,
                  icon: Icons.password_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}