import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../services/locale_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';
import 'sos_request_dialog.dart';

class BloodRequestsScreen extends StatefulWidget {
  const BloodRequestsScreen({super.key});

  @override
  State<BloodRequestsScreen> createState() => _BloodRequestsScreenState();
}

class _BloodRequestsScreenState extends State<BloodRequestsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<BloodRequestModel> _requests = const [];
  List<BloodRequestModel> _nearbySos = const [];
  List<BroadcastAlertModel> _broadcasts = const [];
  bool _loading = true;
  bool _triggeringSos = false;
  String? _error;
  String _statusFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthState>();
    final api = context.read<EBloodApi>();
    try {
      final results = await Future.wait([
        (auth.role == 'CUSTOMER'
                ? api.getMyBloodRequests()
                : api.getBloodRequests(
                    status: _statusFilter == 'ALL' ? null : _statusFilter,
                  ))
            .catchError((_) => <BloodRequestModel>[]),
        api.getActiveSosRequests().catchError((_) => <BloodRequestModel>[]),
        api.getNearbyOpenRequests().catchError((_) => <BloodRequestModel>[]),
        api.getMyBroadcasts().catchError((_) => <BroadcastAlertModel>[]),
      ]);
      final sosList = results[1] as List<BloodRequestModel>;
      final nearbyList = results[2] as List<BloodRequestModel>;
      final mergedIds = <int>{};
      final combinedNearby = <BloodRequestModel>[];
      for (final r in [...sosList, ...nearbyList]) {
        if (mergedIds.add(r.id)) combinedNearby.add(r);
      }

      if (mounted) {
        setState(() {
          _requests = results[0] as List<BloodRequestModel>;
          _nearbySos = combinedNearby;
          _broadcasts = results[3] as List<BroadcastAlertModel>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to load requests: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createNew() async {
    final created = await SosRequestDialog.show(context, priority: 'NORMAL');
    if (created != null && mounted) _load();
  }

  Future<void> _triggerOneTapSos() async {
    final user = context.read<AuthState>().user;
    final api = context.read<EBloodApi>();
    setState(() => _triggeringSos = true);
    try {
      final created = await api.triggerOneTapSos({
        'patient_name': user?.fullName ?? 'Emergency Patient',
        'blood_group': user?.bloodGroup ?? 'O+',
        'component': 'Whole Blood',
        'units_requested': 1,
        'priority': 'EMERGENCY',
        'contact': user?.mobile ?? '9800000000',
        if (user?.gpsLat != null) 'latitude': user!.gpsLat,
        if (user?.gpsLng != null) 'longitude': user!.gpsLng,
        'notes': '1-Tap Emergency SOS Alert',
      });
      if (mounted) {
        await SuccessAnimationDialog.show(
          context,
          title: '1-Tap SOS Activated',
          message:
              'Emergency request #${created.id} (${created.bloodGroup}) sent to nearby facilities & donors.',
        );
        _load();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _triggeringSos = false);
    }
  }

  Future<void> _openTimelineSheet(BloodRequestModel req) async {
    final api = context.read<EBloodApi>();
    final locale = context.read<LocaleState>();
    List<Map<String, dynamic>> steps = const [];
    try {
      steps = await api.getRequestTimeline(req.id);
    } catch (_) {}

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.56,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  BloodGroupBadge(bloodGroup: req.bloodGroup),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Request #${req.id} Timeline',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${req.patientName} • ${req.unitsRequested} unit(s)',
                          style: const TextStyle(
                              fontSize: 12.5, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(status: req.status),
                ],
              ),
              const Divider(height: 22),
              Expanded(
                child: steps.isEmpty
                    ? ListView(
                        children: [
                          _TimelineStepTile(
                            title: 'Request Created (${req.priority})',
                            subtitle: locale.formatDateLabel(req.createdAt),
                            done: true,
                          ),
                          _TimelineStepTile(
                            title: 'Hospital / Bank Review',
                            subtitle: req.status == 'PENDING'
                                ? 'Awaiting approval'
                                : 'Reviewed (${req.status})',
                            done: req.status != 'PENDING',
                          ),
                          _TimelineStepTile(
                            title: 'Donor Matching & Broadcast',
                            subtitle:
                                'Status: ${req.status == 'COMPLETED' ? 'Fulfilled' : 'Active'}',
                            done: req.status == 'COMPLETED',
                          ),
                        ],
                      )
                    : ListView.builder(
                        itemCount: steps.length,
                        itemBuilder: (_, idx) {
                          final s = steps[idx];
                          return _TimelineStepTile(
                            title: (s['title'] ??
                                    s['event'] ??
                                    s['status'] ??
                                    'Update')
                                .toString(),
                            subtitle:
                                '${s['description'] ?? s['notes'] ?? ''} • ${locale.formatDateLabel((s['timestamp'] ?? s['createdAt'] ?? s['created_at'])?.toString())}',
                            done: true,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _respondBroadcast(BroadcastAlertModel alert, String resp) async {
    try {
      await context.read<EBloodApi>().respondBroadcast(alert.id, resp);
      if (mounted) {
        await SuccessAnimationDialog.show(
          context,
          title: resp == 'ACCEPTED' ? 'Broadcast Accepted' : 'Response Saved',
          message: 'Hospital notified of your $resp response.',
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

  Future<void> _accept(int id) async {
    try {
      await context.read<EBloodApi>().acceptBloodRequest(id);
      if (mounted) {
        await SuccessAnimationDialog.show(
          context,
          title: 'Request Accepted',
          message: 'You have accepted blood request #$id.',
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

  Future<void> _reject(int id) async {
    final reasonCtrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Request'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'Rejection Reason'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(reasonCtrl.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    reasonCtrl.dispose();
    if (reason == null || reason.isEmpty || !mounted) return;
    try {
      await context.read<EBloodApi>().rejectBloodRequest(id, reason);
      if (mounted) _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _cancel(int id) async {
    try {
      await context.read<EBloodApi>().cancelBloodRequest(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request cancelled.')),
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
        role == 'BLOOD_BANK' || role == 'HOSPITAL' || role == 'ADMIN';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filtered = _statusFilter == 'ALL'
        ? _requests
        : _requests.where((r) => r.status == _statusFilter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Blood Requests & SOS'),
        actions: [
          IconButton(
            tooltip: '1-Tap Emergency SOS',
            onPressed: _triggeringSos ? null : _triggerOneTapSos,
            icon: const Icon(Icons.sos_rounded, color: AppTheme.crimson),
          ),
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: AppTheme.crimson,
          indicatorColor: AppTheme.crimson,
          tabs: [
            Tab(text: 'Requests (${filtered.length})'),
            Tab(text: 'Live SOS & Broadcasts (${_nearbySos.length + _broadcasts.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.crimson,
        foregroundColor: Colors.white,
        onPressed: _createNew,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Request Blood'),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          Column(
            children: [
              Container(
                color: isDark ? AppTheme.darkSurface : Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      'ALL',
                      'PENDING',
                      'APPROVED',
                      'COMPLETED',
                      'CANCELLED'
                    ].map((s) {
                      final selected = _statusFilter == s;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            s,
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : (isDark ? Colors.white : AppTheme.navy),
                            ),
                          ),
                          selected: selected,
                          onSelected: (_) => setState(() => _statusFilter = s),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _loading
                    ? const AppLoadingView(shimmer: true)
                    : _error != null
                        ? Padding(
                            padding: const EdgeInsets.all(16),
                            child: AppErrorBanner(
                                message: _error!, onRetry: _load),
                          )
                        : filtered.isEmpty
                            ? AppEmptyView(
                                icon: Icons.bloodtype_outlined,
                                title: 'No Blood Requests Found',
                                subtitle:
                                    'Submit a blood request or adjust your status filter.',
                                actionLabel: 'New Request',
                                onAction: _createNew,
                              )
                            : RefreshIndicator(
                                onRefresh: _load,
                                child: ListView.separated(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 14, 16, 92),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) {
                                    final req = filtered[index];
                                    final isSos = req.priority == 'EMERGENCY';
                                    return AnimatedStaggerEntrance(
                                      index: index,
                                      child: DashboardCard(
                                        onTap: () => _openTimelineSheet(req),
                                        borderColor: isSos
                                            ? AppTheme.crimson.withAlpha(110)
                                            : null,
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                BloodGroupBadge(
                                                    bloodGroup: req.bloodGroup),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        req.patientName,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontSize: 15.5,
                                                        ),
                                                      ),
                                                      Text(
                                                        '${req.component} • ${req.unitsRequested} unit(s)',
                                                        style: const TextStyle(
                                                          color: AppTheme.muted,
                                                          fontSize: 12.5,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                StatusBadge(status: req.status),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 9,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: isSos
                                                        ? AppTheme.crimsonLight
                                                        : AppTheme.navySoft,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: Text(
                                                    req.priority,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: isSos
                                                          ? AppTheme.crimson
                                                          : AppTheme.navy,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                if (req.requiredDate != null)
                                                  Text(
                                                    'Needed ${req.requiredDate!.split('T').first}',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppTheme.muted,
                                                    ),
                                                  ),
                                                const Spacer(),
                                                const Text(
                                                  'Timeline >',
                                                  style: TextStyle(
                                                    color: AppTheme.crimson,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (req.notes != null &&
                                                req.notes!.isNotEmpty) ...[
                                              const SizedBox(height: 8),
                                              Text(
                                                req.notes!,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color: AppTheme.muted,
                                                ),
                                              ),
                                            ],
                                            if (req.status == 'PENDING') ...[
                                              const Divider(height: 22),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.end,
                                                children: [
                                                  if (canManage) ...[
                                                    TextButton(
                                                      onPressed: () =>
                                                          _reject(req.id),
                                                      child:
                                                          const Text('Reject'),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    ElevatedButton(
                                                      onPressed: () =>
                                                          _accept(req.id),
                                                      child:
                                                          const Text('Accept'),
                                                    ),
                                                  ] else
                                                    OutlinedButton(
                                                      onPressed: () =>
                                                          _cancel(req.id),
                                                      child: const Text(
                                                          'Cancel Request'),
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
                              ),
              ),
            ],
          ),

          // Live SOS & Broadcasts Tab
          RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
              children: [
                DashboardCard(
                  softRed: true,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const PulseBeacon(color: AppTheme.crimson, size: 12),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Need Blood Immediately?',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            Text(
                              'Trigger a 1-tap emergency SOS alert using your profile blood group.',
                              style: TextStyle(
                                  fontSize: 12, color: AppTheme.muted),
                            ),
                          ],
                        ),
                      ),
                      AppButton(
                        label: '1-Tap SOS',
                        fullWidth: false,
                        height: 40,
                        loading: _triggeringSos,
                        onPressed: _triggerOneTapSos,
                      ),
                    ],
                  ),
                ),
                if (_broadcasts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const SectionHeader(title: 'Urgent Emergency Broadcasts'),
                  const SizedBox(height: 8),
                  ..._broadcasts.map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: DashboardCard(
                        borderColor: AppTheme.crimson.withAlpha(110),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                BloodGroupBadge(bloodGroup: b.bloodGroup),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        b.hospitalName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800),
                                      ),
                                      Text(
                                        '${b.component} • ${b.unitsNeeded} unit(s) • ${b.radiusKm} km radius',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.muted),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge(status: b.myResponse ?? b.status),
                              ],
                            ),
                            if (b.myResponse == null) ...[
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton(
                                    onPressed: () =>
                                        _respondBroadcast(b, 'DECLINED'),
                                    child: const Text('Decline'),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    onPressed: () =>
                                        _respondBroadcast(b, 'ACCEPTED'),
                                    child: const Text('Accept & Help'),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const SectionHeader(title: 'Active SOS & Nearby Requests'),
                const SizedBox(height: 8),
                if (_nearbySos.isEmpty)
                  const EmptyStateWidget(
                    icon: Icons.emergency_outlined,
                    title: 'No Nearby SOS Alerts',
                    subtitle:
                        'Active compatible blood appeals near your location appear here.',
                  )
                else
                  ..._nearbySos.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: DashboardCard(
                        onTap: () => _openTimelineSheet(r),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            BloodGroupBadge(bloodGroup: r.bloodGroup),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.hospitalName ?? r.patientName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    '${r.component} • ${r.unitsRequested} unit(s) • ${r.priority}',
                                    style: const TextStyle(
                                        fontSize: 12, color: AppTheme.muted),
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge(status: r.status),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStepTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool done;

  const _TimelineStepTile({
    required this.title,
    required this.subtitle,
    required this.done,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Icon(
        done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
        color: done ? AppTheme.success : AppTheme.muted,
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    );
  }
}
