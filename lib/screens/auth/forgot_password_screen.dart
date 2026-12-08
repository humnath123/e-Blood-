import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';
import '../../widgets/app_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();

  int _step = 0;
  String? _resetToken;
  String? _error;
  String? _info;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter a valid email address');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      await context.read<EBloodApi>().forgotPassword(email);
      if (mounted) {
        setState(() {
          _step = 1;
          _info = 'If this email exists, a 6-digit reset code was sent.';
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyCode() async {
    final code = _codeCtrl.text.trim();
    if (code.length < 4) {
      setState(() => _error = 'Enter the verification code sent to your email');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      final token = await context.read<EBloodApi>().verifyResetCode(
        email: _emailCtrl.text.trim(),
        code: code,
      );
      if (mounted) {
        setState(() {
          _resetToken = token;
          _step = 2;
          _info = 'Code verified. Choose a new strong password.';
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final pass = _newPassCtrl.text;
    if (pass.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<EBloodApi>().resetPassword(
        resetToken: _resetToken ?? '',
        newPassword: pass,
      );
      if (!mounted) return;
      await SuccessAnimationDialog.show(
        context,
        title: 'Password Updated',
        message: 'Your password has been reset. You can now sign in.',
        buttonLabel: 'Back to Login',
      );
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: DashboardCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: List.generate(
                  3,
                  (i) => Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                      height: 5,
                      decoration: BoxDecoration(
                        color: i <= _step ? AppTheme.crimson : AppTheme.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Step ${_step + 1} of 3',
                style: const TextStyle(
                  color: AppTheme.crimson,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 12),
              if (_error != null) ...[
                ApiErrorCard(message: _error!),
                const SizedBox(height: 12),
              ],
              if (_info != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _info!,
                    style: const TextStyle(color: AppTheme.ink, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _step == 0
                    ? Column(
                        key: const ValueKey('step0'),
                        children: [
                          AppTextField(
                            controller: _emailCtrl,
                            label: 'Registered Email',
                            prefixIcon: Icons.mail_outline_rounded,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 18),
                          AppButton(
                            label: 'Send Reset Code',
                            loading: _loading,
                            onPressed: _sendCode,
                          ),
                        ],
                      )
                    : _step == 1
                    ? Column(
                        key: const ValueKey('step1'),
                        children: [
                          AppTextField(
                            controller: _codeCtrl,
                            label: '6-Digit Reset Code',
                            prefixIcon: Icons.pin_outlined,
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 18),
                          AppButton(
                            label: 'Verify Code',
                            loading: _loading,
                            onPressed: _verifyCode,
                          ),
                        ],
                      )
                    : Column(
                        key: const ValueKey('step2'),
                        children: [
                          AppTextField(
                            controller: _newPassCtrl,
                            label: 'New Password (8+ characters)',
                            prefixIcon: Icons.lock_reset_rounded,
                            isPassword: true,
                          ),
                          const SizedBox(height: 18),
                          AppButton(
                            label: 'Update Password',
                            loading: _loading,
                            onPressed: _resetPassword,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
