import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';

class CertificatesScreen extends StatefulWidget {
  const CertificatesScreen({super.key});

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen> {
  List<CertificateModel> _certs = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = context.read<AuthState>().user?.userId;
    if (userId == null) {
      setState(() {
        _loading = false;
        _error = 'User session unavailable.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await context.read<EBloodApi>().getUserCertificates(userId);
      if (mounted) setState(() => _certs = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load certificates: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _copyDownloadLink(CertificateModel cert) async {
    final url =
        context.read<EBloodApi>().certificateDownloadUrl(cert.certificateId);
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF download link copied: $url')),
      );
    }
  }

  Future<void> _reissue(CertificateModel cert) async {
    try {
      await context.read<EBloodApi>().reissueCertificate(cert.certificateId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Certificate reissued.')),
        );
        _load();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthState>().role;
    final canManage =
        role == 'ADMIN' || role == 'HOSPITAL' || role == 'BLOOD_BANK';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Donation Certificates'),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const AppLoadingView(shimmer: true)
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: AppErrorBanner(message: _error!, onRetry: _load),
                )
              : _certs.isEmpty
                  ? const EmptyStateWidget(
                      icon: Icons.workspace_premium_outlined,
                      title: 'No Certificates Yet',
                      subtitle:
                          'Complete a verified blood donation to unlock your official downloadable certificate.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _certs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final cert = _certs[index];
                          return DashboardCard(
                            padding: EdgeInsets.zero,
                            borderColor: AppTheme.gold.withAlpha(130),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppTheme.navy,
                                        AppTheme.navyElevated,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(AppTheme.radiusLg),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      BloodGroupBadge(
                                          bloodGroup: cert.bloodGroup),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'CERTIFICATE OF APPRECIATION',
                                              style: TextStyle(
                                                color: AppTheme.gold,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 1.0,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              cert.donorName.isNotEmpty
                                                  ? cert.donorName
                                                  : 'Verified Donor',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      StatusBadge(
                                        status:
                                            cert.revoked ? 'REVOKED' : 'ACTIVE',
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Certificate ID: ${cert.certificateId}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.navy,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (cert.verificationCode != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          'Verification Code: ${cert.verificationCode}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppTheme.muted,
                                          ),
                                        ),
                                      ],
                                      if (cert.donationDate != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          'Donation Date: ${cert.donationDate!.split('T').first}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppTheme.muted,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 14),
                                      Row(
                                        children: [
                                          if (canManage) ...[
                                            Expanded(
                                              child: AppButton(
                                                label: 'Reissue',
                                                variant:
                                                    AppButtonVariant.outline,
                                                height: 42,
                                                onPressed: () => _reissue(cert),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                          ],
                                          Expanded(
                                            child: AppButton(
                                              label: 'Download PDF URL',
                                              icon: Icons.download_rounded,
                                              height: 42,
                                              onPressed: () =>
                                                  _copyDownloadLink(cert),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
