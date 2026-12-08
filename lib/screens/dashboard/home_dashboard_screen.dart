import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../services/fcm_service.dart';
import '../../services/locale_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../admin/admin_console_screen.dart';
import '../ai/ai_assistant_screen.dart';
import '../ai/ai_knowledge_screen.dart';
import '../auth/email_verification_screen.dart';
import '../availability/availability_screen.dart';
import '../blood_bank/blood_bank_dashboard_screen.dart';
import '../business/rewards_business_screen.dart';
import '../camps/camps_events_screen.dart';
import '../certificates/certificates_screen.dart';
import '../donor/digital_id_card_screen.dart';
import '../donor/donor_invitations_screen.dart';
import '../donor/gamification_leaderboard_screen.dart';
import '../hospital/hospital_dashboard_screen.dart';
import '../map/map_explorer_screen.dart';
import '../ngo/ngo_dashboard_screen.dart';
import '../notifications/notifications_screen.dart';
import '../organization/organization_dashboard_screen.dart';
import '../requests/blood_requests_screen.dart';
import '../requests/sos_request_dialog.dart';
import '../shared/shared_tools_screens.dart';
import '../transport/deliveries_screen.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FcmService>().startPolling();
    });
  }

  List<_NavTab> _tabsForRole(String role, LocaleState locale, int unread) {
    switch (role) {
      case 'ADMIN':
        return [
          const _NavTab(
            label: 'Admin',
            icon: Icons.admin_panel_settings_rounded,
            page: AdminConsoleScreen(),
          ),
          _NavTab(
            label: locale.t('requests'),
            icon: Icons.bloodtype_rounded,
            page: const BloodRequestsScreen(),
          ),
          _NavTab(
            label: locale.t('deliveries'),
            icon: Icons.local_shipping_rounded,
            page: const DeliveriesScreen(),
          ),
          _NavTab(
            label: locale.t('explore'),
            icon: Icons.explore_rounded,
            page: const MapExplorerScreen(),
          ),
          const _NavTab(
            label: 'Profile',
            icon: Icons.person_rounded,
            page: _AccountSettingsTab(),
          ),
        ];
      case 'HOSPITAL':
        return [
          const _NavTab(
            label: 'Hospital',
            icon: Icons.local_hospital_rounded,
            page: HospitalDashboardScreen(),
          ),
          _NavTab(
            label: locale.t('requests'),
            icon: Icons.bloodtype_rounded,
            page: const BloodRequestsScreen(),
          ),
          _NavTab(
            label: locale.t('availability'),
            icon: Icons.inventory_2_rounded,
            page: const AvailabilityScreen(),
          ),
          _NavTab(
            label: locale.t('ai_assistant'),
            icon: Icons.smart_toy_rounded,
            page: const AiAssistantScreen(),
          ),
          const _NavTab(
            label: 'Profile',
            icon: Icons.person_rounded,
            page: _AccountSettingsTab(),
          ),
        ];
      case 'BLOOD_BANK':
        return [
          const _NavTab(
            label: 'Blood Bank',
            icon: Icons.warehouse_rounded,
            page: BloodBankDashboardScreen(),
          ),
          _NavTab(
            label: locale.t('requests'),
            icon: Icons.bloodtype_rounded,
            page: const BloodRequestsScreen(),
          ),
          _NavTab(
            label: locale.t('deliveries'),
            icon: Icons.local_shipping_rounded,
            page: const DeliveriesScreen(),
          ),
          _NavTab(
            label: locale.t('ai_assistant'),
            icon: Icons.smart_toy_rounded,
            page: const AiAssistantScreen(),
          ),
          const _NavTab(
            label: 'Profile',
            icon: Icons.person_rounded,
            page: _AccountSettingsTab(),
          ),
        ];
      case 'NGO':
        return [
          const _NavTab(
            label: 'NGO Hub',
            icon: Icons.groups_rounded,
            page: NgoDashboardScreen(),
          ),
          _NavTab(
            label: locale.t('camps'),
            icon: Icons.campaign_rounded,
            page: const CampsEventsScreen(),
          ),
          _NavTab(
            label: locale.t('explore'),
            icon: Icons.explore_rounded,
            page: const MapExplorerScreen(),
          ),
          _NavTab(
            label: locale.t('ai_assistant'),
            icon: Icons.smart_toy_rounded,
            page: const AiAssistantScreen(),
          ),
          const _NavTab(
            label: 'Profile',
            icon: Icons.person_rounded,
            page: _AccountSettingsTab(),
          ),
        ];
      case 'ORGANIZATION':
        return [
          const _NavTab(
            label: 'Org Hub',
            icon: Icons.corporate_fare_rounded,
            page: OrganizationDashboardScreen(),
          ),
          _NavTab(
            label: locale.t('camps'),
            icon: Icons.campaign_rounded,
            page: const CampsEventsScreen(),
          ),
          _NavTab(
            label: locale.t('explore'),
            icon: Icons.explore_rounded,
            page: const MapExplorerScreen(),
          ),
          _NavTab(
            label: locale.t('ai_assistant'),
            icon: Icons.smart_toy_rounded,
            page: const AiAssistantScreen(),
          ),
          const _NavTab(
            label: 'Profile',
            icon: Icons.person_rounded,
            page: _AccountSettingsTab(),
          ),
        ];
      case 'BUSINESS':
        return [
          const _NavTab(
            label: 'Offers',
            icon: Icons.storefront_rounded,
            page: RewardsBusinessScreen(),
          ),
          _NavTab(
            label: locale.t('camps'),
            icon: Icons.campaign_rounded,
            page: const CampsEventsScreen(),
          ),
          _NavTab(
            label: locale.t('explore'),
            icon: Icons.explore_rounded,
            page: const MapExplorerScreen(),
          ),
          const _NavTab(
            label: 'Profile',
            icon: Icons.person_rounded,
            page: _AccountSettingsTab(),
          ),
        ];
      default: // CUSTOMER (Patient + Donor)
        return [
          _NavTab(
            label: locale.t('home'),
            icon: Icons.home_rounded,
            page: _CustomerHomeTab(
              onOpenExplore: () => setState(() => _tabIndex = 1),
              onOpenDonate: () => setState(() => _tabIndex = 2),
              onOpenAlerts: () => setState(() => _tabIndex = 3),
              onOpenProfile: () => setState(() => _tabIndex = 4),
            ),
          ),
          _NavTab(
            label: locale.t('explore'),
            icon: Icons.explore_rounded,
            page: const MapExplorerScreen(),
          ),
          _NavTab(
            label: locale.t('donate'),
            icon: Icons.bloodtype_rounded,
            page: const _CustomerDonateHubTab(),
          ),
          _NavTab(
            label: locale.t('alerts'),
            icon: Icons.notifications_rounded,
            badgeCount: unread,
            page: const NotificationsScreen(),
          ),
          _NavTab(
            label: locale.t('profile'),
            icon: Icons.person_rounded,
            page: const _AccountSettingsTab(),
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final locale = context.watch<LocaleState>();
    final unread = context.watch<FcmService>().unreadCount;
    final tabs = _tabsForRole(auth.role, locale, unread);
    final safeIndex = _tabIndex >= tabs.length ? 0 : _tabIndex;

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        child: KeyedSubtree(
          key: ValueKey('${auth.role}_$safeIndex'),
          child: tabs[safeIndex].page,
        ),
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: safeIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        destinations: tabs
            .map(
              (t) => NavigationDestination(
                icon: t.badgeCount > 0
                    ? Badge(
                        label: Text('${t.badgeCount}'),
                        backgroundColor: AppTheme.crimson,
                        child: Icon(t.icon),
                      )
                    : Icon(t.icon),
                label: t.label,
              ),
            )
            .toList(),
      ),
    );
  }
}

class _NavTab {
  final String label;
  final IconData icon;
  final int badgeCount;
  final Widget page;

  const _NavTab({
    required this.label,
    required this.icon,
    this.badgeCount = 0,
    required this.page,
  });
}

class _CustomerHomeTab extends StatefulWidget {
  final VoidCallback onOpenExplore;
  final VoidCallback onOpenDonate;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenProfile;

  const _CustomerHomeTab({
    required this.onOpenExplore,
    required this.onOpenDonate,
    required this.onOpenAlerts,
    required this.onOpenProfile,
  });

  @override
  State<_CustomerHomeTab> createState() => _CustomerHomeTabState();
}

class _CustomerHomeTabState extends State<_CustomerHomeTab> {
  List<DonationRecord> _donations = const [];
  List<BloodRequestModel> _myRequests = const [];
  List<BloodRequestModel> _nearbyRequests = const [];
  List<CampEventModel> _upcomingCamps = const [];
  List<BroadcastAlertModel> _broadcasts = const [];
  List<Map<String, dynamic>> _appointments = const [];
  List<Map<String, dynamic>> _favorites = const [];
  List<Map<String, dynamic>> _emergencyContacts = const [];
  List<DonorMatchModel> _sentInvitations = const [];
  List<Map<String, dynamic>> _hospitals = const [];

  bool _loadingFeed = true;
  bool _togglingAvailability = false;
  String _mode = 'DONOR'; // PATIENT | DONOR

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loadingFeed = true);
    final api = context.read<EBloodApi>();
    try {
      final results = await Future.wait([
        api.getDonations().catchError((_) => <DonationRecord>[]),
        api.getMyBloodRequests().catchError((_) => <BloodRequestModel>[]),
        api.getNearbyOpenRequests().catchError((_) => <BloodRequestModel>[]),
        api.getCamps().catchError((_) => <CampEventModel>[]),
        api.getMyBroadcasts().catchError((_) => <BroadcastAlertModel>[]),
        api.getAppointments().catchError((_) => <Map<String, dynamic>>[]),
        api.getFavorites().catchError((_) => <Map<String, dynamic>>[]),
        api.getEmergencyContacts().catchError((_) => <Map<String, dynamic>>[]),
        api.getCustomerSentInvitations().catchError((_) => <DonorMatchModel>[]),
        api.getApprovedHospitals().catchError((_) => <Map<String, dynamic>>[]),
      ]);
      if (mounted) {
        setState(() {
          _donations = results[0] as List<DonationRecord>;
          _myRequests = results[1] as List<BloodRequestModel>;
          _nearbyRequests = results[2] as List<BloodRequestModel>;
          _upcomingCamps = results[3] as List<CampEventModel>;
          _broadcasts = results[4] as List<BroadcastAlertModel>;
          _appointments = results[5] as List<Map<String, dynamic>>;
          _favorites = results[6] as List<Map<String, dynamic>>;
          _emergencyContacts = results[7] as List<Map<String, dynamic>>;
          _sentInvitations = results[8] as List<DonorMatchModel>;
          _hospitals = results[9] as List<Map<String, dynamic>>;
        });
      }
    } finally {
      if (mounted) setState(() => _loadingFeed = false);
    }
  }

  Future<void> _toggleAvailability(bool value) async {
    setState(() => _togglingAvailability = true);
    try {
      await context.read<EBloodApi>().setAvailability(value);
      if (mounted) await context.read<AuthState>().refreshProfile();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _togglingAvailability = false);
    }
  }

  Future<void> _respondBroadcast(BroadcastAlertModel b, String resp) async {
    try {
      await context.read<EBloodApi>().respondBroadcast(b.id, resp);
      if (mounted) {
        await SuccessAnimationDialog.show(
          context,
          title: resp == 'ACCEPTED'
              ? 'Emergency Alert Accepted'
              : 'Response Sent',
          message: '${b.hospitalName} has received your response.',
        );
        _loadData();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _openBookAppointmentDialog() async {
    final formKey = GlobalKey<FormState>();
    int? facilityId = _hospitals.isNotEmpty
        ? int.tryParse('${_hospitals.first['id'] ?? 1}')
        : 1;
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd')
          .format(DateTime.now().add(const Duration(days: 2))),
    );
    final slotCtrl = TextEditingController(text: '10:30 AM');
    final notesCtrl = TextEditingController();

    final booked = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Book Donation Appointment'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_hospitals.isNotEmpty)
                  DropdownButtonFormField<int>(
                    initialValue: facilityId,
                    decoration: const InputDecoration(labelText: 'Hospital'),
                    items: _hospitals
                        .map(
                          (h) => DropdownMenuItem(
                            value: int.tryParse('${h['id']}'),
                            child: Text((h['name'] ?? 'Hospital').toString()),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => facilityId = v,
                  ),
                const SizedBox(height: 10),
                AppTextField(
                  controller: dateCtrl,
                  label: 'Preferred Date (YYYY-MM-DD)',
                  validator: (v) => DateTime.tryParse((v ?? '').trim()) == null
                      ? 'Use YYYY-MM-DD'
                      : null,
                ),
                const SizedBox(height: 10),
                AppTextField(
                  controller: slotCtrl,
                  label: 'Time Slot',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                AppTextField(controller: notesCtrl, label: 'Notes (Optional)'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Book Slot'),
          ),
        ],
      ),
    );

    if (booked == true && mounted) {
      try {
        await context.read<EBloodApi>().createAppointment({
          if (facilityId != null) 'hospitalId': facilityId,
          'appointmentDate': dateCtrl.text.trim(),
          'timeSlot': slotCtrl.text.trim(),
          if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
        });
        if (mounted) {
          await SuccessAnimationDialog.show(
            context,
            title: 'Appointment Booked',
            message: 'Scheduled for ${dateCtrl.text} at ${slotCtrl.text}.',
          );
          _loadData();
        }
      } on ApiException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
      }
    }
    dateCtrl.dispose();
    slotCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _openEmergencyContactDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final relationCtrl = TextEditingController(text: 'Family');
    final phoneCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Emergency Contact'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: nameCtrl,
                label: 'Contact Name',
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              AppTextField(controller: relationCtrl, label: 'Relationship'),
              const SizedBox(height: 10),
              AppTextField(
                controller: phoneCtrl,
                label: 'Phone Number',
                keyboardType: TextInputType.phone,
                validator: (v) =>
                    (v == null || v.trim().length < 7) ? 'Valid phone' : null,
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
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Save Contact'),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      try {
        await context.read<EBloodApi>().createEmergencyContact({
          'name': nameCtrl.text.trim(),
          'relationship': relationCtrl.text.trim(),
          'phone': phoneCtrl.text.trim(),
        });
        _loadData();
      } on ApiException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
      }
    }
    nameCtrl.dispose();
    relationCtrl.dispose();
    phoneCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final fcm = context.watch<FcmService>();
    final locale = context.watch<LocaleState>();
    final user = auth.user;
    final fullName = user?.fullName.trim() ?? '';
    final firstName = fullName.isNotEmpty ? fullName.split(' ').first : 'Donor';

    final nextEligible =
        user?.nextEligibleDate ??
        user?.lastDonationDate?.add(
          const Duration(days: AppConfig.donationIntervalDays),
        );
    final eligibleNow =
        nextEligible == null || !nextEligible.isAfter(DateTime.now());
    final pendingBroadcast = _broadcasts
        .where((b) => b.myResponse == null)
        .toList();

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await auth.refreshProfile();
            await _loadData();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              // 1. Header
              Row(
                children: [
                  const BrandLogo(size: 42),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'eBlood',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          'Find Blood. Save Lives.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  DashboardCard(
                    padding: const EdgeInsets.all(10),
                    radius: 14,
                    onTap: widget.onOpenAlerts,
                    child: Badge(
                      isLabelVisible: fcm.unreadCount > 0,
                      label: Text('${fcm.unreadCount}'),
                      backgroundColor: AppTheme.crimson,
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: widget.onOpenProfile,
                    child: CircleAvatar(
                      radius: 21,
                      backgroundColor: AppTheme.crimson,
                      child: Text(
                        firstName.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Active Emergency Broadcast Banner (Standout Differentiator #3)
              if (pendingBroadcast.isNotEmpty) ...[
                AnimatedStaggerEntrance(
                  index: 0,
                  child: DashboardCard(
                    softRed: true,
                    borderColor: AppTheme.crimson,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const PulseBeacon(
                              color: AppTheme.crimson,
                              size: 10,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'URGENT EMERGENCY BROADCAST',
                                style: TextStyle(
                                  color: AppTheme.crimson,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            BloodGroupBadge(
                              bloodGroup: pendingBroadcast.first.bloodGroup,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${pendingBroadcast.first.hospitalName} urgently needs ${pendingBroadcast.first.unitsNeeded} unit(s) (${pendingBroadcast.first.component}).',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: () => _respondBroadcast(
                                pendingBroadcast.first,
                                'DECLINED',
                              ),
                              child: const Text('Decline'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: () => _respondBroadcast(
                                pendingBroadcast.first,
                                'ACCEPTED',
                              ),
                              icon: const Icon(
                                Icons.volunteer_activism_rounded,
                                size: 16,
                              ),
                              label: const Text('Respond Now'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 3. Welcome & Patient / Donor Mode Switcher
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Hello, $firstName 👋',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  StatusBadge(
                    status: (user?.availableToDonate ?? false)
                        ? 'DONOR ACTIVE'
                        : 'STANDBY',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'DONOR',
                    icon: Icon(Icons.volunteer_activism_rounded),
                    label: Text('Donor Tools'),
                  ),
                  ButtonSegment(
                    value: 'PATIENT',
                    icon: Icon(Icons.emergency_rounded),
                    label: Text('Patient Tools'),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
              const SizedBox(height: 14),

              // 4. Royal Hero Card
              AnimatedStaggerEntrance(
                index: 0,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppTheme.heroDarkGradient,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    boxShadow: AppTheme.royalShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.crimson,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PulseBeacon(color: Colors.white, size: 6),
                                SizedBox(width: 6),
                                Text(
                                  'NEPAL BLOOD NETWORK',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.favorite_rounded,
                            color: AppTheme.crimson,
                            size: 22,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _mode == 'DONOR'
                            ? 'Every drop counts.\nSave a life today.'
                            : 'Find verified blood\n& dispatch SOS fast.',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(20),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Available for emergency donor calls',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Switch.adaptive(
                              value: user?.availableToDonate ?? false,
                              activeTrackColor: AppTheme.crimson,
                              onChanged: _togglingAvailability
                                  ? null
                                  : _toggleAvailability,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 5. Blood Group & Digital ID Card
              AnimatedStaggerEntrance(
                index: 1,
                child: DashboardCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const DigitalIdCardScreen(),
                    ),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      BloodGroupBadge(
                        bloodGroup: user?.bloodGroup ?? 'N/A',
                        large: true,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              eligibleNow
                                  ? 'Eligible to Donate Now'
                                  : 'Resting Period Active',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: eligibleNow
                                    ? AppTheme.success
                                    : AppTheme.crimson,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              nextEligible != null
                                  ? 'Next eligible: ${locale.formatDateLabel(nextEligible.toIso8601String())}'
                                  : '${user?.totalDonations ?? _donations.length} total donations • ${user?.district ?? 'Nepal'}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppTheme.navySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.qr_code_2_rounded,
                          color: AppTheme.navy,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 6. Mode-specific workspace sections with smooth transition
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: _mode == 'PATIENT'
                    ? _buildPatientSection(context, locale)
                    : _buildDonorSection(context, locale),
              ),

              if (user != null && !user.isEmailVerified) ...[
                const SizedBox(height: 14),
                DashboardCard(
                  borderColor: AppTheme.warning.withAlpha(110),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.mark_email_unread_outlined,
                        color: AppTheme.warning,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Verify your email to enable full emergency alerts.',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => EmailVerificationScreen(
                              initialUserId: user.userId,
                            ),
                          ),
                        ),
                        child: const Text('Verify'),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPatientSection(BuildContext context, LocaleState locale) {
    return Column(
      key: const ValueKey('patient_mode_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'SOS Blood',
                icon: Icons.emergency_rounded,
                height: 50,
                onPressed: () async {
                  await SosRequestDialog.show(context);
                  if (mounted) _loadData();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                label: 'Network Stock',
                icon: Icons.bloodtype_rounded,
                variant: AppButtonVariant.navy,
                height: 50,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AvailabilityScreen()),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'My Blood Requests',
          actionLabel: 'Manage All',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BloodRequestsScreen()),
          ),
        ),
        const SizedBox(height: 8),
        if (_loadingFeed)
          const ShimmerLoadingList(itemCount: 2, cardHeight: 74)
        else if (_myRequests.isEmpty)
          DashboardCard(
            padding: const EdgeInsets.all(14),
            child: const Text(
              'No requests submitted yet. Tap SOS Blood to request matched units.',
              style: TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
          )
        else
          ..._myRequests
              .take(3)
              .map(
                (req) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DashboardCard(
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      children: [
                        BloodGroupBadge(bloodGroup: req.bloodGroup),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.patientName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${req.component} • ${req.unitsRequested} unit(s)',
                                style: const TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(status: req.status),
                      ],
                    ),
                  ),
                ),
              ),
        if (_sentInvitations.isNotEmpty) ...[
          const SizedBox(height: 14),
          const SectionHeader(title: 'Donor Invitation Responses'),
          const SizedBox(height: 8),
          ..._sentInvitations
              .take(3)
              .map(
                (m) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DashboardCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.person_pin_circle_rounded,
                          color: AppTheme.crimson,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${m.donorName ?? 'Matched Donor'} (${m.bloodGroup ?? '-'}) • ${m.hospital}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        StatusBadge(status: m.status),
                      ],
                    ),
                  ),
                ),
              ),
        ],
        const SizedBox(height: 14),
        SectionHeader(
          title: 'Favorite Hospitals (${_favorites.length})',
          actionLabel: 'Browse Map',
          onAction: widget.onOpenExplore,
        ),
        const SizedBox(height: 8),
        if (_favorites.isEmpty)
          DashboardCard(
            onTap: widget.onOpenExplore,
            padding: const EdgeInsets.all(14),
            child: const Text(
              'Bookmark hospitals in the Radar Map tab to receive shortage alerts.',
              style: TextStyle(color: AppTheme.muted, fontSize: 12.5),
            ),
          )
        else
          ..._favorites
              .take(3)
              .map(
                (fav) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DashboardCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.favorite_rounded,
                          color: AppTheme.crimson,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            (fav['hospitalName'] ?? fav['name'] ?? 'Hospital')
                                .toString(),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          onPressed: () async {
                            final fid = int.tryParse('${fav['id'] ?? 0}') ?? 0;
                            if (fid > 0) {
                              await context.read<EBloodApi>().removeFavorite(
                                fid,
                              );
                              _loadData();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        const SizedBox(height: 14),
        SectionHeader(
          title: 'Emergency Contacts (${_emergencyContacts.length})',
          actionLabel: 'Add Contact',
          onAction: _openEmergencyContactDialog,
        ),
        const SizedBox(height: 8),
        if (_emergencyContacts.isEmpty)
          DashboardCard(
            onTap: _openEmergencyContactDialog,
            padding: const EdgeInsets.all(14),
            child: const Text(
              'Add an emergency contact or attendant for rapid hospital coordination.',
              style: TextStyle(color: AppTheme.muted, fontSize: 12.5),
            ),
          )
        else
          ..._emergencyContacts.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.contact_phone_rounded,
                      color: AppTheme.navy,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (c['name'] ?? 'Contact').toString(),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${c['relationship'] ?? 'Family'} • ${c['phone'] ?? ''}',
                            style: const TextStyle(
                              color: AppTheme.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      onPressed: () async {
                        final cid = int.tryParse('${c['id'] ?? 0}') ?? 0;
                        if (cid > 0) {
                          await context
                              .read<EBloodApi>()
                              .deleteEmergencyContact(cid);
                          _loadData();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDonorSection(BuildContext context, LocaleState locale) {
    return Column(
      key: const ValueKey('donor_mode_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Donate Hub',
                icon: Icons.volunteer_activism_rounded,
                height: 50,
                onPressed: widget.onOpenDonate,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                label: 'Book Slot',
                icon: Icons.calendar_month_rounded,
                variant: AppButtonVariant.navy,
                height: 50,
                onPressed: _openBookAppointmentDialog,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SectionHeader(
          title: 'Donation Appointments (${_appointments.length})',
          actionLabel: 'Book New',
          onAction: _openBookAppointmentDialog,
        ),
        const SizedBox(height: 8),
        if (_appointments.isEmpty)
          DashboardCard(
            onTap: _openBookAppointmentDialog,
            padding: const EdgeInsets.all(14),
            child: const Text(
              'No appointments scheduled yet. Tap Book New to reserve a donation slot.',
              style: TextStyle(color: AppTheme.muted, fontSize: 12.5),
            ),
          )
        else
          ..._appointments
              .take(3)
              .map(
                (a) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DashboardCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.event_available_rounded,
                          color: AppTheme.crimson,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (a['hospitalName'] ??
                                        a['facilityName'] ??
                                        'Donation Center')
                                    .toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${locale.formatDateLabel((a['appointmentDate'] ?? a['date'])?.toString())} • ${a['timeSlot'] ?? ''}',
                                style: const TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          status: (a['status'] ?? 'SCHEDULED').toString(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        const SizedBox(height: 14),
        SectionHeader(
          title: 'Nearby Compatible Appeals (${_nearbyRequests.length})',
          actionLabel: 'View all',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BloodRequestsScreen()),
          ),
        ),
        const SizedBox(height: 8),
        if (_nearbyRequests.isEmpty)
          DashboardCard(
            padding: const EdgeInsets.all(14),
            child: const Text(
              'No open compatible blood appeals nearby right now.',
              style: TextStyle(color: AppTheme.muted, fontSize: 12.5),
            ),
          )
        else
          ..._nearbyRequests
              .take(3)
              .map(
                (req) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DashboardCard(
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      children: [
                        BloodGroupBadge(bloodGroup: req.bloodGroup),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.hospitalName ?? req.patientName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${req.component} • ${req.unitsRequested} unit(s) • ${req.priority}',
                                style: const TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(status: req.status),
                      ],
                    ),
                  ),
                ),
              ),
        const SizedBox(height: 14),
        SectionHeader(
          title: 'Upcoming Donation Camps (${_upcomingCamps.length})',
          actionLabel: 'All Events',
          onAction: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const CampsEventsScreen())),
        ),
        const SizedBox(height: 8),
        ..._upcomingCamps
            .take(3)
            .map(
              (camp) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DashboardCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CampsEventsScreen(),
                    ),
                  ),
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppTheme.crimsonLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.campaign_rounded,
                          color: AppTheme.crimson,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              camp.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${camp.venue ?? camp.district ?? 'Nepal'} • ${locale.formatDateLabel(camp.date)}',
                              style: const TextStyle(
                                color: AppTheme.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        status: camp.isJoined ? 'JOINED' : camp.status,
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _CustomerDonateHubTab extends StatelessWidget {
  const _CustomerDonateHubTab();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Donate & Care Hub')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DashboardCard(
            darkNavy: true,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ready to make an impact?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Check live stock shortages, RSVP to a nearby camp, or chat with eBlood AI before donating.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Blood Camps',
                        icon: Icons.campaign_rounded,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CampsEventsScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'Stock Search',
                        icon: Icons.bloodtype_rounded,
                        variant: AppButtonVariant.outline,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AvailabilityScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Donor Tools'),
          const SizedBox(height: 10),
          AnimatedStaggerEntrance(
            index: 0,
            child: _HubMenuTile(
              icon: Icons.radar_rounded,
              title: 'Nearby Donor Radar & Map',
              subtitle: 'Set your GPS pin and redirect/invite nearby donors',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MapExplorerScreen()),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedStaggerEntrance(
            index: 1,
            child: _HubMenuTile(
              icon: Icons.mark_email_read_rounded,
              title: 'Donor Invitations',
              subtitle: 'Accept incoming emergency pings or track sent invites',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const DonorInvitationsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedStaggerEntrance(
            index: 2,
            child: _HubMenuTile(
              icon: Icons.bloodtype_rounded,
              title: 'Blood Requests & SOS',
              subtitle: 'Track timelines or broadcast a 1-tap SOS alert',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BloodRequestsScreen()),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedStaggerEntrance(
            index: 3,
            child: _HubMenuTile(
              icon: Icons.badge_rounded,
              title: 'Digital Donor ID Card',
              subtitle:
                  'Show your signed QR donor pass & eligibility countdown',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DigitalIdCardScreen()),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedStaggerEntrance(
            index: 4,
            child: _HubMenuTile(
              icon: Icons.workspace_premium_rounded,
              title: 'Donation Certificates',
              subtitle: 'View verification codes & download PDF certificates',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CertificatesScreen()),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedStaggerEntrance(
            index: 5,
            child: _HubMenuTile(
              icon: Icons.emoji_events_rounded,
              title: 'Badges, Leaderboards & Rewards',
              subtitle: 'View badges, monthly donor rankings & milestone perks',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const GamificationLeaderboardScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedStaggerEntrance(
            index: 6,
            child: _HubMenuTile(
              icon: Icons.card_giftcard_rounded,
              title: 'Partner Promo Offers',
              subtitle: 'Redeem partner business vouchers & promo codes',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const RewardsBusinessScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedStaggerEntrance(
            index: 7,
            child: _HubMenuTile(
              icon: Icons.smart_toy_rounded,
              title: 'eBlood AI Assistant',
              subtitle:
                  'Ask eligibility, recovery, and compatibility questions',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AiAssistantScreen()),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedStaggerEntrance(
            index: 8,
            child: _HubMenuTile(
              icon: Icons.menu_book_rounded,
              title: 'Blood Compatibility & Knowledge',
              subtitle: 'Search knowledge articles & RBC compatibility chart',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AiKnowledgeScreen()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HubMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.crimsonLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTheme.crimson),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
        ],
      ),
    );
  }
}

class _AccountSettingsTab extends StatelessWidget {
  const _AccountSettingsTab();

  Future<void> _editProfileDialog(BuildContext context) async {
    final auth = context.read<AuthState>();
    final user = auth.user;
    if (user == null) return;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: user.fullName);
    final mobileCtrl = TextEditingController(text: user.mobile ?? '');
    final districtCtrl = TextEditingController(text: user.district ?? '');
    final addressCtrl = TextEditingController(text: user.address ?? '');
    String? photoUrl = user.photoUrl;
    String bloodGroup = AppConfig.bloodGroups.contains(user.bloodGroup)
        ? user.bloodGroup!
        : 'O+';
    String gender = ['Male', 'Female', 'Other'].contains(user.gender)
        ? user.gender!
        : 'Male';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Account Profile'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: AppTheme.crimsonLight,
                        backgroundImage:
                            photoUrl != null &&
                                photoUrl?.startsWith('data:image') == true
                            ? MemoryImage(
                                base64Decode(photoUrl!.split(',').last),
                              )
                            : null,
                        child: photoUrl == null || photoUrl!.isEmpty
                            ? Text(
                                (user.fullName.isNotEmpty
                                        ? user.fullName[0]
                                        : '?')
                                    .toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.crimson,
                                ),
                              )
                            : null,
                      ),
                      IconButton.filled(
                        tooltip: 'Choose profile picture',
                        onPressed: () async {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.image,
                            withData: true,
                          );
                          final file = result?.files.single;
                          final bytes = file?.bytes;
                          if (bytes == null || bytes.isEmpty) return;
                          if (bytes.length > 2 * 1024 * 1024) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Choose an image smaller than 2 MB.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }
                          final ext = (file?.extension ?? 'jpg').toLowerCase();
                          final mime = ext == 'png'
                              ? 'image/png'
                              : ext == 'gif'
                              ? 'image/gif'
                              : ext == 'webp'
                              ? 'image/webp'
                              : 'image/jpeg';
                          setDialogState(() {
                            photoUrl =
                                'data:$mime;base64,${base64Encode(bytes)}';
                          });
                        },
                        icon: const Icon(Icons.camera_alt_rounded, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Enter name'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: mobileCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number',
                    ),
                    validator: (v) {
                      final s = (v ?? '').trim();
                      if (s.isNotEmpty &&
                          !RegExp(r'^[0-9+\-\s]{7,15}$').hasMatch(s)) {
                        return 'Enter valid phone number';
                      }
                      return null;
                    },
                  ),
                  if (user.role == 'CUSTOMER') ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: bloodGroup,
                      decoration: const InputDecoration(
                        labelText: 'Blood Group',
                      ),
                      items: AppConfig.bloodGroups
                          .map(
                            (g) => DropdownMenuItem(value: g, child: Text(g)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => bloodGroup = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: gender,
                      decoration: const InputDecoration(labelText: 'Gender'),
                      items: const ['Male', 'Female', 'Other']
                          .map(
                            (g) => DropdownMenuItem(value: g, child: Text(g)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => gender = v);
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: districtCtrl,
                    decoration: const InputDecoration(labelText: 'District'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: 'Address'),
                  ),
                ],
              ),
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
                final api = context.read<EBloodApi>();
                try {
                  final payload = <String, dynamic>{
                    'full_name': nameCtrl.text.trim(),
                    'fullName': nameCtrl.text.trim(),
                    if (mobileCtrl.text.trim().isNotEmpty)
                      'mobile': mobileCtrl.text.trim(),
                    if (districtCtrl.text.trim().isNotEmpty)
                      'district': districtCtrl.text.trim(),
                    if (addressCtrl.text.trim().isNotEmpty)
                      'address': addressCtrl.text.trim(),
                    if (photoUrl != null && photoUrl!.isNotEmpty)
                      'photoUrl': photoUrl,
                  };
                  if (user.role == 'CUSTOMER') {
                    payload['blood_group'] = bloodGroup;
                    payload['gender'] = gender;
                    try {
                      await api.updateMyProfile(payload);
                    } catch (_) {
                      await api.updateGlobalProfile(payload);
                    }
                  } else {
                    await api.updateGlobalProfile(payload);
                  }
                  await auth.refreshProfile();
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    mobileCtrl.dispose();
    districtCtrl.dispose();
    addressCtrl.dispose();

    if (saved == true && context.mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Profile Updated',
        message: 'Your account profile details are saved.',
      );
    }
  }

  Future<void> _serverSwitcherDialog(BuildContext context) async {
    final auth = context.read<AuthState>();
    final customCtrl = TextEditingController(text: auth.currentApiBaseUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend Server Endpoint'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose Render Cloud or your local backend server on port 3001:',
              style: TextStyle(fontSize: 12.5, color: AppTheme.muted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Render Cloud'),
                  onPressed: () => customCtrl.text = AppConfig.productionApiUrl,
                ),
                ActionChip(
                  label: const Text('Localhost :3001'),
                  onPressed: () =>
                      customCtrl.text = AppConfig.defaultLocalApiUrl,
                ),
                ActionChip(
                  label: const Text('Android Emu :3001'),
                  onPressed: () => customCtrl.text = 'http://10.0.2.2:3001/api',
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: customCtrl,
              decoration: const InputDecoration(labelText: 'API Base URL'),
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
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    customCtrl.dispose();
  }

  Future<void> _unsubscribeEmail(BuildContext context, String email) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Opt Out of Non-Essential Emails?'),
        content: Text(
          'You will still receive essential security & donation reports at $email, but camp promos will pause.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Subscribed'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Unsubscribe'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await context.read<EBloodApi>().unsubscribeEmail(email);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Email preferences updated.')),
        );
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _deactivateAccountDialog(BuildContext context) async {
    final passCtrl = TextEditingController();
    final fcm = context.read<FcmService>();
    final auth = context.read<AuthState>();
    final deactivated = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Deactivate Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your password to confirm account deactivation. This signs you out from all devices.',
              style: TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () async {
              if (passCtrl.text.isEmpty) return;
              try {
                await context.read<EBloodApi>().deactivateAccount(
                  passCtrl.text,
                );
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    passCtrl.dispose();
    if (deactivated == true && context.mounted) {
      fcm.clear();
      await auth.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final locale = context.watch<LocaleState>();
    final fcm = context.watch<FcmService>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.crimson,
        foregroundColor: Colors.white,
        title: const Text(
          'Profile & Global Tools',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Edit Profile',
            onPressed: () => _editProfileDialog(context),
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AnimatedStaggerEntrance(
            index: 0,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppTheme.crimsonDeep,
                    AppTheme.crimson,
                    AppTheme.navy,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                boxShadow: AppTheme.royalShadow,
              ),
              child: Row(
                children: [
                  const BrandLogo(size: 54, showBorder: false),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.organizationName ?? user?.fullName ?? 'Account',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          user?.email ?? '',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                        if (user?.district != null || user?.bloodGroup != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              [
                                if (user?.bloodGroup != null)
                                  'Group ${user!.bloodGroup}',
                                if (user?.district != null) user!.district!,
                              ].join(' • '),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            StatusBadge(status: auth.role),
                            if (user?.verificationStatus != null)
                              StatusBadge(status: user!.verificationStatus!),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          AnimatedStaggerEntrance(
            index: 1,
            child: DashboardCard(
              padding: EdgeInsets.zero,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.edit_note_rounded,
                        color: AppTheme.crimson,
                      ),
                      title: const Text('Edit Account Profile'),
                      subtitle: Text(
                        '${user?.fullName ?? ''} • ${user?.district ?? 'Set District'}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _editProfileDialog(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.tune_rounded,
                        color: AppTheme.crimson,
                      ),
                      title: Text(locale.t('settings')),
                      subtitle: const Text(
                        'Dark/Light Theme, High Contrast, EN/NE, AD/BS, Privacy, Activity & QR Verify',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const AccessibilityThemePrivacyScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.support_agent_rounded,
                        color: AppTheme.navy,
                      ),
                      title: Text(locale.t('support')),
                      subtitle: const Text(
                        'Complaints, Support Tickets & Star-Rating Feedback',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SupportFeedbackScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.badge_outlined,
                        color: AppTheme.navy,
                      ),
                      title: const Text('Digital Donor ID'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const DigitalIdCardScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.mark_email_read_outlined,
                        color: AppTheme.crimson,
                      ),
                      title: const Text('Donor Invitations'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const DonorInvitationsScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.notifications_outlined,
                        color: AppTheme.navy,
                      ),
                      title: Text(locale.t('notifications')),
                      trailing: fcm.unreadCount > 0
                          ? StatusBadge(status: '${fcm.unreadCount} UNREAD')
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.translate_rounded,
                        color: AppTheme.navy,
                      ),
                      title: const Text('Language'),
                      subtitle: Text(
                        '${locale.isNepali ? 'नेपाली' : 'English'} • ${locale.dateFormatMode} Dates',
                      ),
                      trailing: TextButton(
                        onPressed: () =>
                            locale.toggle(api: context.read<EBloodApi>()),
                        child: Text(locale.isNepali ? 'Switch EN' : 'नेपाली'),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.dns_rounded,
                        color: AppTheme.crimson,
                      ),
                      title: const Text('Backend Server'),
                      subtitle: Text(
                        auth.isProductionServer
                            ? 'Render Cloud (backend-9x7p.onrender.com)'
                            : auth.currentApiBaseUrl,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.swap_horiz_rounded),
                      onTap: () => _serverSwitcherDialog(context),
                    ),
                    if (user != null && user.email.isNotEmpty) ...[
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.unsubscribe_outlined,
                          color: AppTheme.muted,
                        ),
                        title: const Text('Email Digest Preferences'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _unsubscribeEmail(context, user.email),
                      ),
                    ],
                    if (user != null && !user.isEmailVerified) ...[
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.mark_email_unread_outlined,
                          color: AppTheme.warning,
                        ),
                        title: const Text('Verify Email'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => EmailVerificationScreen(
                              initialUserId: user.userId,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          AppButton(
            label: locale.t('logout'),
            icon: Icons.logout_rounded,
            onPressed: () async {
              fcm.clear();
              await auth.logout();
            },
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Sign Out From All Devices',
            icon: Icons.phonelink_erase_rounded,
            variant: AppButtonVariant.outline,
            onPressed: () async {
              fcm.clear();
              await auth.logout(allDevices: true);
            },
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: () => _deactivateAccountDialog(context),
              icon: const Icon(
                Icons.no_accounts_outlined,
                color: AppTheme.danger,
                size: 18,
              ),
              label: const Text(
                'Deactivate Account',
                style: TextStyle(color: AppTheme.danger),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
