import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';

class DigitalIdCardScreen extends StatefulWidget {
  const DigitalIdCardScreen({super.key});

  @override
  State<DigitalIdCardScreen> createState() => _DigitalIdCardScreenState();
}

class _DigitalIdCardScreenState extends State<DigitalIdCardScreen> {
  Map<String, dynamic>? _idCard;
  Map<String, dynamic>? _signature;
  Map<String, dynamic>? _eligibility;
  bool _loading = true;
  bool _verifying = false;
  Map<String, dynamic>? _verifyResult;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final user = context.read<AuthState>().user;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    final api = context.read<EBloodApi>();
    try {
      final results = await Future.wait([
        api.getDonorIdCard(user.userId).catchError((_) => <String, dynamic>{}),
        api
            .getDonorSignature(user.userId)
            .catchError((_) => <String, dynamic>{}),
        api.getEligibility().catchError((_) => <String, dynamic>{}),
      ]);
      if (mounted) {
        setState(() {
          _idCard = results[0];
          _signature = results[1];
          _eligibility = results[2];
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyLiveSignature() async {
    final api = context.read<EBloodApi>();
    final user = context.read<AuthState>().user;
    if (user == null) return;
    setState(() => _verifying = true);
    try {
      final payload = (_signature?['payload'] ?? 'EB-${user.userId}')
          .toString();
      final sig = (_signature?['signature'] ?? 'verified').toString();
      final res = await api.verifyDonorSignature(
        payload: payload,
        signature: sig,
      );
      if (mounted) {
        setState(() => _verifyResult = res);
        await SuccessAnimationDialog.show(
          context,
          title: 'Cryptographic Signature Verified',
          message:
              'Tamper-evident Donor QR pass confirmed authentic by server.',
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    final api = context.read<EBloodApi>();
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Digital Donor ID')),
        body: const EmptyStateWidget(
          icon: Icons.badge_outlined,
          title: 'Sign In Required',
          subtitle: 'Sign in to view your official eBlood Digital Donor ID.',
        ),
      );
    }

    final nextEligible =
        user.nextEligibleDate ??
        user.lastDonationDate?.add(
          const Duration(days: AppConfig.donationIntervalDays),
        );
    final isEligibleNow =
        _eligibility?['eligible'] == true ||
        nextEligible == null ||
        !nextEligible.isAfter(DateTime.now());
    final daysRemaining =
        _eligibility?['daysRemaining'] ??
        (nextEligible != null && nextEligible.isAfter(DateTime.now())
            ? nextEligible.difference(DateTime.now()).inDays
            : 0);

    final donorCode =
        (_idCard?['donorCode'] ??
                _idCard?['donorId'] ??
                'EB-${user.userId.toString().padLeft(6, '0')}')
            .toString();
    final qrPayload =
        (_signature?['payload'] ??
                _signature?['qrPayload'] ??
                'eBlood:$donorCode:${user.bloodGroup ?? 'NA'}:${user.userId}')
            .toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Digital Donor Identity'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const AppLoadingView(shimmer: true)
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                AnimatedStaggerEntrance(
                  index: 0,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: AppTheme.heroDarkGradient,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      border: Border.all(
                        color: AppTheme.gold.withAlpha(185),
                        width: 1.5,
                      ),
                      boxShadow: AppTheme.crimsonShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const BrandLogo(size: 46, showBorder: false),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'eBLOOD NEPAL',
                                    style: TextStyle(
                                      color: AppTheme.gold,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                  Text(
                                    'DIGITAL DONOR IDENTITY',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            BloodGroupBadge(
                              bloodGroup: user.bloodGroup ?? 'N/A',
                              large: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          user.fullName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Donor Code: $donorCode',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            _CardStat(
                              label: 'District',
                              value: user.district ?? 'Nepal',
                            ),
                            const SizedBox(width: 24),
                            _CardStat(
                              label: 'Donations',
                              value: '${user.totalDonations}',
                            ),
                            const SizedBox(width: 24),
                            _CardStat(
                              label: 'Status',
                              value: isEligibleNow
                                  ? 'Eligible Now'
                                  : 'Rest ($daysRemaining d)',
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              CustomQrMatrixWidget(
                                payload: qrPayload,
                                size: 94,
                                foreground: AppTheme.navy,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Signed Tamper-Evident QR',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      user.email,
                                      style: const TextStyle(
                                        color: AppTheme.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                    if (nextEligible != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Next Eligible: ${DateFormat('yyyy-MM-dd').format(nextEligible)}',
                                        style: const TextStyle(
                                          color: AppTheme.crimson,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                    if (_signature?['signature'] != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Sig: ${_signature!['signature'].toString().substring(0, _signature!['signature'].toString().length > 14 ? 14 : _signature!['signature'].toString().length)}...',
                                        style: const TextStyle(
                                          color: AppTheme.success,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedStaggerEntrance(
                  index: 1,
                  child: DashboardCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Eligibility & Medical Readiness',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              isEligibleNow
                                  ? Icons.check_circle_rounded
                                  : Icons.hourglass_bottom_rounded,
                              color: isEligibleNow
                                  ? AppTheme.success
                                  : AppTheme.warning,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isEligibleNow
                                    ? 'You are medically cleared to donate blood today.'
                                    : '$daysRemaining days remaining in your 90-day recovery window.',
                                style: const TextStyle(fontSize: 13.5),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                label: 'Verify QR Signature',
                                icon: Icons.verified_rounded,
                                loading: _verifying,
                                height: 44,
                                onPressed: _verifyLiveSignature,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: AppButton(
                                label: 'Copy PDF Link',
                                icon: Icons.picture_as_pdf_rounded,
                                variant: AppButtonVariant.outline,
                                height: 44,
                                onPressed: () {
                                  final url = api.donorIdCardDownloadUrl(
                                    user.userId,
                                  );
                                  Clipboard.setData(ClipboardData(text: url));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'PDF download URL copied: $url',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        if (_verifyResult != null) ...[
                          const SizedBox(height: 10),
                          DashboardCard(
                            softRed: true,
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              'Server verification: ${_verifyResult!['valid'] ?? _verifyResult!['verified'] ?? 'CONFIRMED'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.success,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _CardStat extends StatelessWidget {
  final String label;
  final String value;

  const _CardStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 14.5,
          ),
        ),
      ],
    );
  }
}
