import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class RewardsBusinessScreen extends StatefulWidget {
  const RewardsBusinessScreen({super.key});

  @override
  State<RewardsBusinessScreen> createState() => _RewardsBusinessScreenState();
}

class _RewardsBusinessScreenState extends State<RewardsBusinessScreen> {
  List<RewardModel> _rewards = const [];
  List<PromoCodeModel> _promoCodes = const [];
  List<Map<String, dynamic>> _myOffers = const [];
  final Map<int, Map<String, dynamic>> _offerStats = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final role = context.read<AuthState>().role;
    final api = context.read<EBloodApi>();

    try {
      if (role == 'BUSINESS') {
        _myOffers = await api.getMyOffers();
        for (final offer in _myOffers) {
          final id = int.tryParse('${offer['id'] ?? ''}');
          if (id != null) {
            try {
              final statsRes = await api.getOfferRedemptions(id);
              final stats = statsRes['data'];
              if (stats is Map<String, dynamic>) {
                _offerStats[id] = stats;
              }
            } catch (_) {}
          }
        }
      } else {
        final results = await Future.wait([
          api.getRewards().catchError((_) => <RewardModel>[]),
          api.getMyPromoCodes().catchError((_) => <PromoCodeModel>[]),
        ]);
        _rewards = results[0] as List<RewardModel>;
        _promoCodes = results[1] as List<PromoCodeModel>;
      }
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createOfferDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final discountCtrl = TextEditingController();
    final termsCtrl = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Submit Partner Offer'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Offer Title'),
                validator: (v) =>
                    (v == null || v.trim().length < 3) ? 'Enter offer title' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: discountCtrl,
                decoration: const InputDecoration(
                  labelText: 'Discount (e.g. 20% OFF)',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter discount detail'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: termsCtrl,
                maxLines: 2,
                decoration:
                    const InputDecoration(labelText: 'Terms & Conditions'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              try {
                await context.read<EBloodApi>().createOffer({
                  'title': titleCtrl.text.trim(),
                  'discount': discountCtrl.text.trim(),
                  'terms': termsCtrl.text.trim(),
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Submit for Approval'),
          ),
        ],
      ),
    );
    titleCtrl.dispose();
    discountCtrl.dispose();
    termsCtrl.dispose();
    if (created == true && mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Offer Submitted',
        message: 'Your partner perk is awaiting Admin verification.',
      );
      if (mounted) _load();
    }
  }

  Future<void> _redeemCodeDialog() async {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Redeem Donor Promo Code'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: codeCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Promo Code (e.g. EB-1234ABCD)',
            ),
            validator: (v) => (v == null || v.trim().length < 4)
                ? 'Enter a valid promo code'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              Navigator.of(ctx).pop(codeCtrl.text.trim().toUpperCase());
            },
            child: const Text('Redeem'),
          ),
        ],
      ),
    );
    codeCtrl.dispose();
    if (code == null || code.isEmpty || !mounted) return;
    try {
      final res = await context.read<EBloodApi>().redeemPromoCode(code);
      if (mounted) {
        final info = res['data'] as Map<String, dynamic>? ?? {};
        await SuccessAnimationDialog.show(
          context,
          title: 'Promo Code Redeemed',
          message:
              'Verified code $code (${info['offer'] ?? 'Partner Discount'} • ${info['discount'] ?? ''}).',
        );
        if (mounted) _load();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _claimReward(RewardModel r) async {
    try {
      await context.read<EBloodApi>().claimReward(r.rewardId);
      if (mounted) {
        await SuccessAnimationDialog.show(
          context,
          title: 'Reward Claimed',
          message: '${r.name} has been added to your donor perks.',
        );
        if (mounted) _load();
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
    final isBusiness = context.watch<AuthState>().role == 'BUSINESS';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.crimson,
        foregroundColor: Colors.white,
        title: Text(
          isBusiness ? 'Partner Offers & Redemptions' : 'Rewards & Promo Codes',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        actions: [
          if (isBusiness)
            IconButton(
              tooltip: 'Redeem Promo Code',
              onPressed: _redeemCodeDialog,
              icon: const Icon(Icons.qr_code_scanner_rounded),
            ),
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: isBusiness
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.crimson,
              foregroundColor: Colors.white,
              onPressed: _createOfferDialog,
              icon: const Icon(Icons.local_offer_rounded),
              label: const Text('New Offer'),
            )
          : null,
      body: _loading
          ? const AppLoadingView(message: 'Loading rewards...')
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: AppErrorBanner(message: _error!, onRetry: _load),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: isBusiness
                      ? (_myOffers.isEmpty
                          ? AppEmptyView(
                              icon: Icons.storefront_outlined,
                              title: 'No Offers Yet',
                              subtitle:
                                  'Create partner discounts for verified e-Blood donors.',
                              actionLabel: 'Create Offer',
                              onAction: _createOfferDialog,
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                  16, 16, 16, 88),
                              itemCount: _myOffers.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final offer = _myOffers[index];
                                final id = int.tryParse('${offer['id'] ?? ''}');
                                final stats = id != null ? _offerStats[id] : null;
                                return AnimatedStaggerEntrance(
                                  index: index,
                                  child: DashboardCard(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: AppTheme.crimsonLight,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: const Icon(
                                                Icons.local_offer_rounded,
                                                color: AppTheme.crimson,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    (offer['title'] ?? 'Offer')
                                                        .toString(),
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontSize: 15,
                                                      color: AppTheme.navy,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${offer['discount'] ?? ''}'
                                                    '${(offer['terms'] ?? '').toString().isNotEmpty ? ' • ${offer['terms']}' : ''}',
                                                    style: const TextStyle(
                                                      color: AppTheme.muted,
                                                      fontSize: 12.5,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            StatusBadge(
                                              status:
                                                  (offer['status'] ?? 'PENDING')
                                                      .toString(),
                                            ),
                                          ],
                                        ),
                                        if (stats != null) ...[
                                          const Divider(height: 20),
                                          Row(
                                            children: [
                                              _MiniStatChip(
                                                label: 'Issued Codes',
                                                value: '${stats['issued'] ?? 0}',
                                                color: AppTheme.info,
                                              ),
                                              const SizedBox(width: 10),
                                              _MiniStatChip(
                                                label: 'Redeemed',
                                                value:
                                                    '${stats['redeemed'] ?? 0}',
                                                color: AppTheme.success,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ))
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            const SectionHeader(title: 'My Partner Promo Codes'),
                            const SizedBox(height: 8),
                            if (_promoCodes.isEmpty)
                              const DashboardCard(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'Complete verified donations to receive partner discount codes.',
                                  style: TextStyle(color: AppTheme.muted),
                                ),
                              )
                            else
                              ..._promoCodes.asMap().entries.map(
                                (entry) {
                                  final i = entry.key;
                                  final p = entry.value;
                                  return AnimatedStaggerEntrance(
                                    index: i,
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: DashboardCard(
                                        padding: const EdgeInsets.all(14),
                                        onTap: () {
                                          Clipboard.setData(
                                              ClipboardData(text: p.code));
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'Copied code ${p.code}'),
                                            ),
                                          );
                                        },
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 42,
                                              height: 42,
                                              decoration: BoxDecoration(
                                                color: AppTheme.crimsonLight,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: const Icon(
                                                Icons
                                                    .confirmation_number_rounded,
                                                color: AppTheme.crimson,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '${p.code} (${p.discount ?? 'Perk'})',
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: AppTheme.navy,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${p.business ?? 'Partner'} • ${p.title ?? ''}',
                                                    style: const TextStyle(
                                                      color: AppTheme.muted,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            StatusBadge(status: p.status),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            const SizedBox(height: 18),
                            const SectionHeader(title: 'Donor Rewards'),
                            const SizedBox(height: 8),
                            if (_rewards.isEmpty)
                              const DashboardCard(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'No rewards available yet.',
                                  style: TextStyle(color: AppTheme.muted),
                                ),
                              )
                            else
                              ..._rewards.asMap().entries.map(
                                (entry) {
                                  final i = entry.key;
                                  final r = entry.value;
                                  return AnimatedStaggerEntrance(
                                    index: i,
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: DashboardCard(
                                        padding: const EdgeInsets.all(14),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 42,
                                              height: 42,
                                              decoration: BoxDecoration(
                                                color: AppTheme.navySoft,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: const Icon(
                                                Icons.emoji_events_rounded,
                                                color: AppTheme.gold,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    r.name,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: AppTheme.navy,
                                                    ),
                                                  ),
                                                  Text(
                                                    r.description ??
                                                        'Requires ${r.donationsRequired} donation(s)',
                                                    style: const TextStyle(
                                                      color: AppTheme.muted,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            r.claimed
                                                ? const StatusBadge(
                                                    status: 'CLAIMED')
                                                : r.earned
                                                    ? ElevatedButton(
                                                        onPressed: () =>
                                                            _claimReward(r),
                                                        child:
                                                            const Text('Claim'),
                                                      )
                                                    : const StatusBadge(
                                                        status: 'LOCKED'),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                ),
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
