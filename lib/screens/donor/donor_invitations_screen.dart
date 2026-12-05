import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';
import '../../widgets/app_widgets.dart';

class DonorInvitationsScreen extends StatefulWidget {
  const DonorInvitationsScreen({super.key});

  @override
  State<DonorInvitationsScreen> createState() => _DonorInvitationsScreenState();
}

class _DonorInvitationsScreenState extends State<DonorInvitationsScreen> {
  List<DonorMatchModel> _received = const [];
  List<DonorMatchModel> _sent = const [];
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
    try {
      final res = await context.read<EBloodApi>().getDonorInvitations();
      if (mounted) {
        setState(() {
          _received = res['received'] ?? const [];
          _sent = res['sent'] ?? const [];
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _respond(DonorMatchModel item, bool accept) async {
    try {
      final api = context.read<EBloodApi>();
      if (accept) {
        await api.acceptDonorInvitation(item.matchId);
        if (mounted) {
          await SuccessAnimationDialog.show(
            context,
            title: 'Invitation Accepted!',
            subtitle:
                'Thank you! ${item.hospital} and the requester have been notified.',
          );
        }
      } else {
        await api.declineDonorInvitation(item.matchId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invitation declined.')),
          );
        }
      }
      _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.crimson,
          foregroundColor: Colors.white,
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text(
            'Donor Invitations',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          actions: [
            IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            ),
          ],
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Received (${_received.length})'),
              Tab(text: 'Sent (${_sent.length})'),
            ],
          ),
        ),
        body: _loading
            ? const AppLoadingView(shimmer: true)
            : _error != null
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: ApiErrorCard(
                      title: 'Could Not Load Invitations',
                      message: _error!,
                      onRetry: _load,
                    ),
                  )
                : TabBarView(
                    children: [
                      _buildReceivedTab(),
                      _buildSentTab(),
                    ],
                  ),
      ),
    );
  }

  Widget _buildReceivedTab() {
    if (_received.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.mark_email_read_outlined,
        title: 'No Incoming Invitations',
        subtitle:
            'Keep your donor availability ON and map pin updated so patients & hospitals nearby can reach you.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _received.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final inv = _received[index];
          final pending = !inv.responded && !inv.declined;
          final isEmergency = inv.urgency.toUpperCase() == 'EMERGENCY';
          return AnimatedStaggerEntrance(
            index: index,
            child: DashboardCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      BloodGroupBadge(bloodGroup: inv.bloodGroup ?? 'O+'),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (isEmergency) ...[
                                  const PulseBeacon(
                                      color: AppTheme.crimson, size: 8),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  child: Text(
                                    inv.hospital,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: AppTheme.navy,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '${inv.component} • ${inv.units} unit(s) • ${inv.urgency}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        status: inv.declined
                            ? 'DECLINED'
                            : (inv.responded ? 'ACCEPTED' : 'PENDING'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (inv.patientName != null && inv.patientName!.isNotEmpty)
                    Text(
                      'Patient: ${inv.patientName}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.navy,
                      ),
                    ),
                  if (inv.location.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 14, color: AppTheme.muted),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              inv.location,
                              style: const TextStyle(
                                  fontSize: 12.5, color: AppTheme.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (inv.requesterContact != null &&
                      inv.requesterContact!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        children: [
                          const Icon(Icons.call_outlined,
                              size: 14, color: AppTheme.muted),
                          const SizedBox(width: 4),
                          Text(
                            'Contact: ${inv.requesterContact}',
                            style: const TextStyle(
                                fontSize: 12.5, color: AppTheme.muted),
                          ),
                        ],
                      ),
                    ),
                  if (pending) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _respond(inv, false),
                            child: const Text('Decline'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _respond(inv, true),
                            icon: const Icon(Icons.favorite_rounded, size: 16),
                            label: const Text('Accept & Help'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSentTab() {
    if (_sent.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.send_outlined,
        title: 'No Sent Invitations',
        subtitle:
            'Open the Map & Donor Radar to find and invite nearby compatible donors.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _sent.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final inv = _sent[index];
          return AnimatedStaggerEntrance(
            index: index,
            child: DashboardCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  BloodGroupBadge(
                    bloodGroup: inv.donorBloodGroup ?? inv.bloodGroup ?? 'O+',
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          inv.donorName ?? 'Invited Donor',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                          ),
                        ),
                        Text(
                          [
                            inv.hospital,
                            if (inv.donorDistrict != null) inv.donorDistrict!,
                            if (inv.donorMobile != null && inv.responded)
                              'Tel: ${inv.donorMobile}',
                          ].join(' • '),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(
                    status: inv.declined
                        ? 'DECLINED'
                        : (inv.responded ? 'ACCEPTED' : 'SENT'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
