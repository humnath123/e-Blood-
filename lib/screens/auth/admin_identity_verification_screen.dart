import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../services/locale_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class AdminIdentityVerificationScreen extends StatefulWidget {
  final String currentEmail;
  final String currentPassword;
  final String changeType; // 'EMAIL' or 'PASSWORD'
  final String? newEmail;
  final String? newPassword;
  final String? credentialToken;

  const AdminIdentityVerificationScreen({
    super.key,
    required this.currentEmail,
    required this.currentPassword,
    required this.changeType,
    this.newEmail,
    this.newPassword,
    this.credentialToken,
  });

  @override
  State<AdminIdentityVerificationScreen> createState() =>
      _AdminIdentityVerificationScreenState();
}

class _AdminIdentityVerificationScreenState
    extends State<AdminIdentityVerificationScreen> {
  final _otpCtrl = TextEditingController();

  late String? _credentialToken;

  int _expirySeconds = 300; // 5 minutes expiry
  int _cooldownSeconds = 60; // 60s resend cooldown
  Timer? _expiryTimer;
  Timer? _cooldownTimer;

  bool _verifying = false;
  bool _resending = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _credentialToken = widget.credentialToken;
    _startTimers();
  }

  @override
  void dispose() {
    _otpCtrl.dispose();
    _expiryTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startTimers() {
    _expirySeconds = 300;
    _cooldownSeconds = 60;

    _expiryTimer?.cancel();
    _expiryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_expirySeconds > 0) {
        setState(() => _expirySeconds--);
      } else {
        timer.cancel();
      }
    });

    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_cooldownSeconds > 0) {
        setState(() => _cooldownSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  String _maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2) return email;
    final name = parts[0];
    final domain = parts[1];
    if (name.length <= 2) return '${name[0]}*@$domain';
    final maskedName =
        '${name[0]}${'*' * (name.length - 2)}${name[name.length - 1]}';
    return '$maskedName@$domain';
  }

  String _formatTimer(int totalSecs) {
    final m = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final s = (totalSecs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrl.text.trim();
    if (code.length != 6) {
      setState(
        () => _error = 'Please enter the full 6-digit verification code.',
      );
      return;
    }

    if (_expirySeconds <= 0) {
      setState(
        () => _error = 'Verification code has expired. Request a new OTP.',
      );
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    final api = context.read<EBloodApi>();
    final auth = context.read<AuthState>();

    try {
      final res = await api.confirmAdminCredentialChange(
        currentEmail: widget.currentEmail,
        otp: code,
        changeType: widget.changeType,
        newEmail: widget.newEmail,
        newPassword: widget.newPassword,
        credentialToken: _credentialToken,
      );

      if (!mounted) return;

      // Clear existing session requiring fresh login using updated credentials
      await auth.logout();

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppTheme.success,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(context.read<LocaleState>().t('cred_updated')),
              ),
            ],
          ),
          content: Text(
            res['message']?.toString() ??
                'Your admin ${widget.changeType.toLowerCase()} was successfully updated. Please sign in with your new credentials.',
            style: const TextStyle(fontSize: 14),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.crimson,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: Text(context.read<LocaleState>().t('cred_proceed_login')),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Verification failed: $e');
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_cooldownSeconds > 0) return;

    setState(() {
      _resending = true;
      _error = null;
    });

    final api = context.read<EBloodApi>();
    try {
      final res = await api.requestAdminCredentialChangeOtp(
        currentEmail: widget.currentEmail,
        currentPassword: widget.currentPassword,
        changeType: widget.changeType,
        newEmail: widget.newEmail,
      );
      final raw = res['data'];
      final data = raw is Map<String, dynamic>
          ? raw
          : (raw is Map ? Map<String, dynamic>.from(raw) : res);
      final newToken = data['credentialToken']?.toString();
      if (newToken != null && newToken.isNotEmpty) {
        _credentialToken = newToken;
      }
      _startTimers();
      if (mounted) {
        setState(() {
          _info =
              'New 6-digit OTP code sent to ${_maskEmail(widget.currentEmail)}';
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to resend OTP: $e');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleState>();
    final maskedEmail = _maskEmail(widget.currentEmail);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(locale.t('cred_verify_title')),
        backgroundColor: AppTheme.crimson,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.crimsonLight,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.crimson.withAlpha(50),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.verified_user_rounded,
                      size: 32,
                      color: AppTheme.crimson,
                    ),
                  ),
                  Text(
                    locale.t('cred_verify_title'),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'A 6-digit verification code was sent to the trusted admin email:\n$maskedEmail',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.muted,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  if (_info != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.success.withAlpha(20),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.success.withAlpha(80),
                        ),
                      ),
                      child: Text(
                        _info!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.success,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_error != null) ...[
                    ApiErrorCard(message: _error!),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: _otpCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    maxLength: 6,
                    style: const TextStyle(
                      fontSize: 24,
                      letterSpacing: 10,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.navy,
                    ),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: '000000',
                      labelText: locale.t('cred_otp_label'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${locale.t('cred_code_expiry')}: ${_formatTimer(_expirySeconds)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _expirySeconds <= 60
                              ? AppTheme.danger
                              : AppTheme.muted,
                        ),
                      ),
                      Text(
                        _cooldownSeconds > 0
                            ? 'Resend in ${_cooldownSeconds}s'
                            : 'Ready to Resend',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _cooldownSeconds == 0
                              ? AppTheme.success
                              : AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  AppButton(
                    label: _verifying
                        ? 'Verifying Code...'
                        : locale.t('cred_verify_btn'),
                    icon: Icons.check_circle_outline_rounded,
                    loading: _verifying,
                    onPressed: _expirySeconds > 0 ? _verifyOtp : null,
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: (_cooldownSeconds == 0 && !_resending)
                        ? _resendOtp
                        : null,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      _resending
                          ? 'Sending Code...'
                          : (_cooldownSeconds > 0
                                ? '${locale.t('cred_resend')} (${_cooldownSeconds}s)'
                                : locale.t('cred_resend')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
