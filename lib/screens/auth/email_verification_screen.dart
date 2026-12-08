import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';

class EmailVerificationScreen extends StatefulWidget {
  final int? initialUserId;

  const EmailVerificationScreen({super.key, this.initialUserId});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  late final TextEditingController _userIdCtrl;
  final _tokenCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final uid = widget.initialUserId ?? context.read<AuthState>().user?.userId;
    _userIdCtrl = TextEditingController(text: uid != null ? '$uid' : '');
  }

  @override
  void dispose() {
    _userIdCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final userId = int.tryParse(_userIdCtrl.text.trim());
    final token = _tokenCtrl.text.trim();
    if (userId == null || token.isEmpty) {
      setState(() => _error = 'Enter both your numeric User ID and verification token.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<EBloodApi>().verifyEmail(userId: userId, token: token);
      if (mounted) {
        await context.read<AuthState>().refreshProfile();
        if (!mounted) return;
        await SuccessAnimationDialog.show(
          context,
          title: 'Email Verified',
          message: 'Your email address has been verified successfully.',
        );
        if (mounted) Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<EBloodApi>().resendVerification();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Verification email sent to your inbox.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = context.watch<AuthState>().isAuthenticated;
    return Scaffold(
      appBar: AppBar(title: const Text('Email Verification')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: DashboardCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.navySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.mark_email_read_outlined, color: AppTheme.navy),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Enter the User ID and verification token from your confirmation email.',
                        style: TextStyle(fontSize: 12.5, color: AppTheme.navy),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                AppErrorBanner(message: _error!),
                const SizedBox(height: 12),
              ],
              AppTextField(
                controller: _userIdCtrl,
                label: 'User ID',
                prefixIcon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _tokenCtrl,
                label: 'Verification Token',
                prefixIcon: Icons.verified_user_outlined,
              ),
              const SizedBox(height: 18),
              AppButton(
                label: 'Verify Email',
                loading: _loading,
                onPressed: _verify,
              ),
              if (isAuthenticated) ...[
                const SizedBox(height: 10),
                AppButton(
                  label: 'Resend Verification Link',
                  variant: AppButtonVariant.outline,
                  onPressed: _loading ? null : _resend,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
