import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../services/firebase_auth_service.dart';
import '../../services/locale_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../ai/ai_assistant_screen.dart';
import '../availability/availability_screen.dart';
import '../shared/shared_tools_screens.dart';
import 'email_verification_screen.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    setState(() {
      _error = null;
      _submitting = true;
    });

    final api = context.read<EBloodApi>();
    final auth = context.read<AuthState>();

    try {
      final res = await api.login(email: email, password: password);
      final raw = res['data'];
      final data = raw is Map<String, dynamic>
          ? raw
          : (raw is Map ? Map<String, dynamic>.from(raw) : res);

      // Admin accounts: the backend has already emailed a 6-digit OTP and
      // returns a short-lived verification token instead of a session token.
      if (data['requiresOtp'] == true || data['otpRequired'] == true) {
        final verificationToken =
            (data['verificationToken'] ?? data['tempToken'])?.toString();
        final expiresIn = int.tryParse('${data['expiresIn'] ?? 300}') ?? 300;
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => Admin2FaVerificationScreen(
              email: email,
              verificationToken: verificationToken,
              expiresIn: expiresIn,
            ),
          ),
        );
        return;
      }

      // Non-admin (and any account that receives tokens directly).
      await auth.applyRawAuthData(data);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Unable to sign in: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _openGoogleSignInDialog() async {
    final tokenCtrl = TextEditingController();
    final fb = context.read<FirebaseAuthService>();
    final authState = context.read<AuthState>();

    final idToken = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Continue with Google'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Provide a Firebase ID token from your Google Sign-In flow to authenticate with /api/auth/google-login.',
              style: TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: tokenCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Firebase ID Token',
                hintText: 'eyJhbGciOiJSUzI1NiIs...',
              ),
            ),
            if (fb.isDesktopBridgeAvailable) ...[
              const SizedBox(height: 10),
              AppButton(
                label: 'Listen on Localhost Callback',
                icon: Icons.desktop_windows_rounded,
                variant: AppButtonVariant.outline,
                height: 44,
                onPressed: () async {
                  final captured = await fb.listenForDesktopLoopbackToken();
                  if (captured != null && captured.isNotEmpty && ctx.mounted) {
                    Navigator.of(ctx).pop(captured);
                  }
                },
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(tokenCtrl.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    tokenCtrl.dispose();

    if (idToken == null || idToken.isEmpty) return;

    setState(() {
      _error = null;
      _submitting = true;
    });
    try {
      await authState.loginWithGoogleToken(idToken: idToken);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Google sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _openServerSwitcher() async {
    final auth = context.read<AuthState>();
    final customCtrl = TextEditingController(text: auth.currentApiBaseUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend Server'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Choose whether to connect to your Render cloud backend or local Node server on port 3001.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.muted),
            ),
            const SizedBox(height: 12),
            ListTile(
              dense: true,
              leading: const Icon(
                Icons.cloud_done_rounded,
                color: AppTheme.crimson,
              ),
              title: const Text(
                'Render Production',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                AppConfig.productionApiUrl,
                style: const TextStyle(fontSize: 11),
              ),
              trailing: auth.isProductionServer
                  ? const Icon(Icons.check_circle, color: AppTheme.success)
                  : null,
              onTap: () async {
                await auth.setBackendUrl(AppConfig.productionApiUrl);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.computer_rounded, color: AppTheme.navy),
              title: const Text(
                'Localhost (Port 3001)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                AppConfig.localApiUrl,
                style: const TextStyle(fontSize: 11),
              ),
              trailing:
                  !auth.isProductionServer &&
                      auth.currentApiBaseUrl == AppConfig.localApiUrl
                  ? const Icon(Icons.check_circle, color: AppTheme.success)
                  : null,
              onTap: () async {
                await auth.setBackendUrl(AppConfig.localApiUrl);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: customCtrl,
              decoration: const InputDecoration(
                labelText: 'Custom API URL',
                hintText: 'https://.../api',
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final url = customCtrl.text.trim();
              if (url.isNotEmpty) {
                await auth.setBackendUrl(url);
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Use URL'),
          ),
        ],
      ),
    );
    customCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleState>();
    final auth = context.watch<AuthState>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: _openServerSwitcher,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.navySoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const PulseBeacon(
                                color: AppTheme.success,
                                size: 7,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                auth.isProductionServer
                                    ? 'Render Cloud'
                                    : 'Local :3001',
                                style: const TextStyle(
                                  color: AppTheme.navy,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.swap_horiz_rounded,
                                size: 14,
                                color: AppTheme.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () =>
                                locale.toggle(api: context.read<EBloodApi>()),
                            icon: const Icon(Icons.translate_rounded, size: 17),
                            label: Text(locale.isNepali ? 'English' : 'नेपाली'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Center(child: AnimatedLogo(size: 72)),
                  const SizedBox(height: 10),
                  AnimatedStaggerEntrance(
                    index: 0,
                    child: Column(
                      children: [
                        Text(
                          'Welcome to eBlood',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? Colors.white
                                : AppTheme.navy,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          locale.t('tagline'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppTheme.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  AnimatedStaggerEntrance(
                    index: 1,
                    child: DashboardCard(
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: _formKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_error != null) ...[
                              ApiErrorCard(
                                title: 'Sign In Failed',
                                message: _error!,
                              ),
                              const SizedBox(height: 14),
                            ],
                            AppTextField(
                              controller: _emailCtrl,
                              label: 'Email Address',
                              hint: 'you@example.com',
                              prefixIcon: Icons.mail_outline_rounded,
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) {
                                final value = (v ?? '').trim();
                                if (value.isEmpty) {
                                  return 'Email address is required';
                                }
                                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                    .hasMatch(value)) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              controller: _passwordCtrl,
                              label: 'Password',
                              prefixIcon: Icons.lock_outline_rounded,
                              isPassword: true,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _submit(),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Password is required';
                                }
                                if (v.length < 6) {
                                  return 'Enter at least 6 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const EmailVerificationScreen(),
                                    ),
                                  ),
                                  child: const Text('Verify Email'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ForgotPasswordScreen(),
                                    ),
                                  ),
                                  child: const Text('Forgot Password?'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            AppButton(
                              label: locale.t('login'),
                              icon: Icons.login_rounded,
                              loading: _submitting,
                              onPressed: _submit,
                            ),
                            const SizedBox(height: 12),
                            AppButton(
                              label: 'Continue with Google',
                              icon: Icons.g_mobiledata_rounded,
                              variant: AppButtonVariant.outline,
                              onPressed: _submitting
                                  ? null
                                  : _openGoogleSignInDialog,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AnimatedStaggerEntrance(
                    index: 2,
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'New to eBlood?',
                              style: TextStyle(color: AppTheme.muted),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const RegisterScreen(),
                                ),
                              ),
                              child: const Text('Register now'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                label: 'Blood Stock',
                                icon: Icons.bloodtype_outlined,
                                variant: AppButtonVariant.softRed,
                                height: 44,
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const AvailabilityScreen(),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: AppButton(
                                label: 'AI Assistant',
                                icon: Icons.smart_toy_outlined,
                                variant: AppButtonVariant.navy,
                                height: 44,
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const AiAssistantScreen(
                                      guestMode: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const AccessibilityThemePrivacyScreen(),
                            ),
                          ),
                          icon: const Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 18,
                          ),
                          label: const Text(
                            'Verify Donor QR / Certificate & Accessibility',
                          ),
                        ),
                      ],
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

class Admin2FaVerificationScreen extends StatefulWidget {
  final String email;
  final String? verificationToken;
  final int expiresIn;

  const Admin2FaVerificationScreen({
    super.key,
    required this.email,
    this.verificationToken,
    this.expiresIn = 300,
  });

  @override
  State<Admin2FaVerificationScreen> createState() =>
      _Admin2FaVerificationScreenState();
}

class _Admin2FaVerificationScreenState
    extends State<Admin2FaVerificationScreen> {
  static const int _otpLength = 6;
  static const int _resendCooldownSeconds = 60;
  static const int _maxAttempts = 5;

  final _otpCtrl = TextEditingController();
  final _focusNode = FocusNode();

  int _attemptsRemaining = _maxAttempts;
  int _cooldownSeconds = _resendCooldownSeconds;
  int _expirySeconds = 300;
  Timer? _ticker;

  bool _verifying = false;
  bool _resending = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _expirySeconds = widget.expiresIn > 0 ? widget.expiresIn : 300;
    _info = 'A 6-digit security code was sent to ${_maskEmail(widget.email)}';
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_cooldownSeconds > 0) _cooldownSeconds--;
        if (_expirySeconds > 0) _expirySeconds--;
      });
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _otpCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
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

  Future<void> _verifyCode() async {
    final code = _otpCtrl.text.trim();
    final locale = context.read<LocaleState>();
    if (code.length != _otpLength) {
      setState(() => _error = locale.t('admin_otp_incomplete'));
      return;
    }
    if (_expirySeconds <= 0) {
      setState(() => _error = locale.t('admin_otp_expired'));
      return;
    }
    if (_attemptsRemaining <= 0) {
      setState(() => _error = locale.t('admin_otp_too_many'));
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    final api = context.read<EBloodApi>();
    final auth = context.read<AuthState>();

    try {
      final res = await api.verifyAdminOtp(
        email: widget.email,
        otp: code,
        verificationToken: widget.verificationToken,
      );
      final raw = res['data'];
      final data = raw is Map<String, dynamic>
          ? raw
          : (raw is Map ? Map<String, dynamic>.from(raw) : res);
      await auth.applyRawAuthData(data);
      if (!mounted) return;
      // Clear the navigation stack so Back cannot return to the OTP screen.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _attemptsRemaining--;
          _error = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _attemptsRemaining--;
          _error = 'Verification failed: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resendCode() async {
    if (_cooldownSeconds > 0 || _resending) return;
    setState(() {
      _resending = true;
      _error = null;
    });
    final api = context.read<EBloodApi>();
    try {
      await api.resendAdminOtp(
        email: widget.email,
        verificationToken: widget.verificationToken,
      );
      if (mounted) {
        setState(() {
          _attemptsRemaining = _maxAttempts;
          _cooldownSeconds = _resendCooldownSeconds;
          _expirySeconds = 300;
          _info = 'A new 6-digit code was sent to ${_maskEmail(widget.email)}';
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Resend failed: $e');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  void _backToLogin() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleState>();
    final canVerify = _attemptsRemaining > 0 && _expirySeconds > 0;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Admin Two-Step Verification'),
        backgroundColor: AppTheme.crimson,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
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
                    const Icon(
                      Icons.admin_panel_settings_rounded,
                      size: 52,
                      color: AppTheme.crimson,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      locale.t('admin_verify_title'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${locale.t('admin_otp_sent')}\n${_maskEmail(widget.email)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.muted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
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
                      focusNode: _focusNode,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(_otpLength),
                      ],
                      maxLength: _otpLength,
                      style: const TextStyle(
                        fontSize: 22,
                        letterSpacing: 8,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: '000000',
                        labelText: locale.t('admin_otp_label'),
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${locale.t('admin_expires')}: ${_formatTimer(_expirySeconds)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _expirySeconds <= 60
                                ? AppTheme.danger
                                : AppTheme.muted,
                          ),
                        ),
                        Text(
                          '${locale.t('admin_attempts_left')}: $_attemptsRemaining',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _attemptsRemaining <= 2
                                ? AppTheme.danger
                                : AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    AppButton(
                      label: _verifying
                          ? 'Verifying...'
                          : locale.t('admin_verify_btn'),
                      icon: Icons.lock_open_rounded,
                      loading: _verifying,
                      onPressed: canVerify ? _verifyCode : null,
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: (_cooldownSeconds == 0 && !_resending)
                          ? _resendCode
                          : null,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(
                        _resending
                            ? 'Sending Code...'
                            : (_cooldownSeconds > 0
                                  ? '${locale.t('admin_resend_wait')} ${_cooldownSeconds}s'
                                  : locale.t('admin_resend')),
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: _backToLogin,
                      child: Text(locale.t('admin_back_login')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
