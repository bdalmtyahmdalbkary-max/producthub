import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../providers/auth_scope.dart';
import '../services/api_exception.dart';
import '../utils/snack.dart';
import '../utils/validators.dart';
import '../widgets/primary_button.dart';
import 'reset_password_screen.dart';

/// Step 2: the user types the code Laravel emailed to them.
class VerifyCodeScreen extends StatefulWidget {
  const VerifyCodeScreen({
    super.key,
    required this.email,
    this.resendAfterSeconds = 60,
  });

  final String email;
  final int resendAfterSeconds;

  @override
  State<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends State<VerifyCodeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  bool _submitting = false;
  bool _resending = false;
  late int _secondsLeft = widget.resendAfterSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    if (_secondsLeft <= 0) return;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);

    try {
      final resetToken = await AuthScope.read(context).passwordResetService.verifyCode(
            email: widget.email,
            code: _codeController.text.trim(),
          );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResetPasswordScreen(
            email: widget.email,
            resetToken: resetToken,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(
        context,
        error.firstErrorFor('code') ?? error.message,
        isError: true,
      );
    }
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0 || _resending) return;

    setState(() => _resending = true);

    try {
      final wait = await AuthScope.read(context)
          .passwordResetService
          .requestCode(widget.email);

      if (!mounted) return;
      setState(() {
        _resending = false;
        _secondsLeft = wait;
      });
      _startCountdown();
      showAppSnackBar(context, 'A new verification code has been sent.');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _resending = false;
        _secondsLeft = error.statusCode == 429 ? 60 : 0;
      });
      if (_secondsLeft > 0) _startCountdown();
      showAppSnackBar(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                    color: theme.colorScheme.primary.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(Icons.mark_email_read_outlined,
                      size: 34, color: theme.colorScheme.primary),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Verify your code',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                  'We sent a 6-digit code to\n${widget.email}',
                  style: const TextStyle(color: Color(0xFF64748B), height: 1.55),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  autofocus: true,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 10,
                  ),
                  validator: Validators.code,
                  onChanged: (value) {
                    if (value.length == 6) _verify();
                  },
                  decoration: const InputDecoration(
                    counterText: '',
                    hintText: '000000',
                    hintStyle: TextStyle(letterSpacing: 10, color: Color(0xFFCBD5E1)),
                  ),
                ),
                const SizedBox(height: 26),
                PrimaryButton(
                  label: 'Verify',
                  isLoading: _submitting,
                  onPressed: _verify,
                  icon: Icons.verified_outlined,
                ),
                const SizedBox(height: 16),
                Center(
                  child: _resending
                      ? const Padding(
                          padding: EdgeInsets.all(8),
                          child: SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : TextButton(
                          onPressed: _secondsLeft > 0 ? null : _resend,
                          child: Text(
                            _secondsLeft > 0
                                ? 'Resend Code in ${_secondsLeft}s'
                                : 'Resend Code',
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}