import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../auth/admin_identity_verification_screen.dart';

class AdminConsoleScreen extends StatefulWidget {
  const AdminConsoleScreen({super.key});

  @override
  State<AdminConsoleScreen> createState() => _AdminConsoleScreenState();
}

class _AdminConsoleScreenState extends State<AdminConsoleScreen>
    with SingleTickerProviderStateMixin {
  static const List<_ApprovalCategory> _categories = [
    _ApprovalCategory('hospitals', 'Hospitals', Icons.local_hospital_rounded),
    _ApprovalCategory('blood-banks', 'Blood Banks', Icons.bloodtype_rounded),
    _ApprovalCategory('ngos', 'NGOs', Icons.volunteer_activism_rounded),
    _ApprovalCategory(
      'organizations',
      'Organizations',
      Icons.apartment_rounded,
    ),
    _ApprovalCategory('businesses', 'Businesses', Icons.storefront_rounded),
    _ApprovalCategory('offers', 'Partner Offers', Icons.local_offer_rounded),
  ];

  static const List<String> _roleFilters = [
    'ALL',
    'CUSTOMER',
    'HOSPITAL',
    'BLOOD_BANK',
    'NGO',
    'ORGANIZATION',
    'BUSINESS',
    'ADMIN',
  ];

  String _selectedType = 'hospitals';
  String _selectedRoleFilter = 'ALL';
  int _forecastDays = 7;
  final _userSearchCtrl = TextEditingController();

  Map<String, dynamic> _stats = const {};
  Map<String, dynamic> _overview = const {};
  Map<String, dynamic> _retention = const {};
  Map<String, dynamic> _fulfillment = const {};
  Map<String, dynamic> _health = const {};
  Map<String, dynamic> _emergencies = const {};
  Map<String, dynamic> _feedbackSummary = const {};
  Map<String, dynamic> _platformSettings = const {};
  Map<String, dynamic> _emailStatus = const {};

  List<DemandForecastModel> _forecasts = const [];
  List<Map<String, dynamic>> _pending = const [];
  List<Map<String, dynamic>> _campaigns = const [];
  List<Map<String, dynamic>> _users = const [];
  List<BloodRequestModel> _requests = const [];
  List<Map<String, dynamic>> _complaints = const [];
  List<Map<String, dynamic>> _escalations = const [];
  List<Map<String, dynamic>> _templates = const [];
  List<Map<String, dynamic>> _articles = const [];
  List<Map<String, dynamic>> _emailLogs = const [];
  List<Map<String, dynamic>> _auditLogs = const [];
  List<Map<String, dynamic>> _inventoryFacilities = const [];

  bool _loading = true;
  bool _runningForecast = false;
  String? _error;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    // Route protection: the console requires a verified admin session. If the
    // token is missing or the role is not ADMIN, drop back to Login.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthState>();
      if (!auth.isAuthenticated || auth.role != 'ADMIN') {
        auth.logout();
      }
    });
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _userSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = context.read<EBloodApi>();
    try {
      final results = await Future.wait([
        api.getAdminStats().catchError((_) => <String, dynamic>{}),
        api.getAdminOverviewAnalytics().catchError((_) => <String, dynamic>{}),
        api.getAdminDonorRetention().catchError((_) => <String, dynamic>{}),
        api.getAdminRequestFulfillment().catchError((_) => <String, dynamic>{}),
        api.getAdminPlatformHealth().catchError((_) => <String, dynamic>{}),
        api
            .getForecasts(horizonDays: _forecastDays)
            .catchError((_) => <DemandForecastModel>[]),
        api
            .getPendingApprovals(_selectedType)
            .catchError((_) => <Map<String, dynamic>>[]),
        api.getAdminCampaigns().catchError((_) => <Map<String, dynamic>>[]),
        api
            .getPlatformUsers(
              role: _selectedRoleFilter == 'ALL' ? null : _selectedRoleFilter,
              search: _userSearchCtrl.text.trim(),
            )
            .catchError((_) => <Map<String, dynamic>>[]),
        api
            .getAdminUsers(
              role: _selectedRoleFilter == 'ALL' ? null : _selectedRoleFilter,
              search: _userSearchCtrl.text.trim(),
            )
            .catchError((_) => <Map<String, dynamic>>[]),
        api.getAdminEmergencies().catchError((_) => <String, dynamic>{}),
        api.getBloodRequests().catchError((_) => <BloodRequestModel>[]),
        api.getAdminComplaints().catchError((_) => <Map<String, dynamic>>[]),
        api.getAdminEscalations().catchError((_) => <Map<String, dynamic>>[]),
        api.getAdminFeedbackSummary().catchError((_) => <String, dynamic>{}),
        api.getAdminTemplates().catchError((_) => <Map<String, dynamic>>[]),
        api.getAdminPlatformSettings().catchError((_) => <String, dynamic>{}),
        api.getAdminKnowledgeArticles().catchError(
          (_) => <Map<String, dynamic>>[],
        ),
        api.getEmailStatus().catchError((_) => <String, dynamic>{}),
        api.getEmailLogs().catchError((_) => <Map<String, dynamic>>[]),
        api.getAuditLogs().catchError((_) => <Map<String, dynamic>>[]),
        api.getInventoryBatches().catchError((_) => <Map<String, dynamic>>[]),
        api.getInventoryFacilities().catchError(
          (_) => <Map<String, dynamic>>[],
        ),
      ]);

      final pUsers = results[8] as List<Map<String, dynamic>>;
      final lUsers = results[9] as List<Map<String, dynamic>>;

      if (mounted) {
        setState(() {
          _stats = results[0] as Map<String, dynamic>;
          _overview = results[1] as Map<String, dynamic>;
          _retention = results[2] as Map<String, dynamic>;
          _fulfillment = results[3] as Map<String, dynamic>;
          _health = results[4] as Map<String, dynamic>;
          _forecasts = results[5] as List<DemandForecastModel>;
          _pending = results[6] as List<Map<String, dynamic>>;
          _campaigns = results[7] as List<Map<String, dynamic>>;
          _users = pUsers.isNotEmpty ? pUsers : lUsers;
          _emergencies = results[10] as Map<String, dynamic>;
          _requests = results[11] as List<BloodRequestModel>;
          _complaints = results[12] as List<Map<String, dynamic>>;
          _escalations = results[13] as List<Map<String, dynamic>>;
          _feedbackSummary = results[14] as Map<String, dynamic>;
          _templates = results[15] as List<Map<String, dynamic>>;
          _platformSettings = results[16] as Map<String, dynamic>;
          _articles = results[17] as List<Map<String, dynamic>>;
          _emailStatus = results[18] as Map<String, dynamic>;
          _emailLogs = results[19] as List<Map<String, dynamic>>;
          _auditLogs = results[20] as List<Map<String, dynamic>>;
          _networkStock = results.length > 21
              ? (results[21] as List<Map<String, dynamic>>)
                    .map(
                      (e) => {
                        'hospital_name':
                            e['facility_name'] ??
                            e['hospital_name'] ??
                            e['name'] ??
                            'Network Facility',
                        'blood_group':
                            e['group_name'] ?? e['blood_group'] ?? 'O+',
                        'units':
                            e['available_quantity'] ??
                            e['units'] ??
                            e['quantity'] ??
                            0,
                        'inventory_id': e['inventory_id'] ?? e['id'] ?? 0,
                      },
                    )
                    .toList()
              : <Map<String, dynamic>>[];
          _inventoryFacilities = results.length > 22
              ? (results[22] as List<Map<String, dynamic>>)
              : <Map<String, dynamic>>[];
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _loadCategory(String type) async {
    setState(() => _selectedType = type);
    try {
      final list = await context.read<EBloodApi>().getPendingApprovals(type);
      if (mounted) setState(() => _pending = list);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _loadUsers() async {
    final api = context.read<EBloodApi>();
    final role = _selectedRoleFilter == 'ALL' ? null : _selectedRoleFilter;
    final q = _userSearchCtrl.text.trim();
    try {
      var list = await api
          .getPlatformUsers(role: role, search: q)
          .catchError((_) => <Map<String, dynamic>>[]);
      if (list.isEmpty) {
        list = await api.getAdminUsers(role: role, search: q);
      }
      if (mounted) setState(() => _users = list);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _runAiForecast() async {
    setState(() => _runningForecast = true);
    try {
      final res = await context.read<EBloodApi>().runAdminForecast(
        horizonDays: _forecastDays,
      );
      if (mounted) {
        setState(() => _forecasts = res);
        await SuccessAnimationDialog.show(
          context,
          title: 'Forecast Model Updated',
          message:
              'AI demand predictions refreshed for $_forecastDays-day window.',
        );
      }
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _runningForecast = false);
    }
  }

  Future<void> _approve(int id) async {
    try {
      await context.read<EBloodApi>().approveEntity(_selectedType, id);
      if (!mounted) return;
      await SuccessAnimationDialog.show(
        context,
        title: 'Approved',
        subtitle: 'Submission verified and activated.',
      );
      _loadCategory(_selectedType);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _suspendBank(int id) async {
    try {
      await context.read<EBloodApi>().suspendBloodBank(id);
      _snack('Blood bank suspended.');
      _loadCategory(_selectedType);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _reject(int id) async {
    final reasonCtrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rejection Reason'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason for rejection',
            hintText: 'Missing registration certificate or invalid PAN...',
          ),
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
      await context.read<EBloodApi>().rejectEntity(_selectedType, id, reason);
      _snack('Submission rejected.');
      _loadCategory(_selectedType);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _inspectEntity(int id) async {
    if (_selectedType == 'businesses' || _selectedType == 'offers') return;
    final api = context.read<EBloodApi>();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final detail = await api.getAdminEntityDetail(_selectedType, id);
      if (!mounted) return;
      Navigator.of(context).pop();
      final org = (detail['org'] ?? detail['hospital'] ?? detail) as Map;
      final docs = (detail['documents'] as List?) ?? const [];

      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.92,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      (org['name'] ?? 'Organization Details').toString(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  StatusBadge(status: (org['status'] ?? 'PENDING').toString()),
                ],
              ),
              const SizedBox(height: 12),
              ...org.entries
                  .where(
                    (e) =>
                        e.value != null &&
                        e.key != 'password_hash' &&
                        e.value.toString().length < 240,
                  )
                  .map(
                    (e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 140,
                            child: Text(
                              e.key.replaceAll('_', ' ').toUpperCase(),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.muted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              e.value.toString(),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'Submitted Documents'),
              const SizedBox(height: 8),
              if (docs.isEmpty)
                const Text(
                  'No documents attached.',
                  style: TextStyle(color: AppTheme.muted),
                )
              else
                ...docs.map((raw) {
                  final d = Map<String, dynamic>.from(raw as Map);
                  final docId = int.tryParse('${d['id']}') ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DashboardCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.description_rounded,
                            color: AppTheme.crimson,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (d['doc_type'] ?? 'Document').toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${d['file_name'] ?? ''} • ${d['mime'] ?? ''}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => _previewDocument(id, docId),
                            child: const Text('Inspect'),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        _snack(e.message);
      }
    }
  }

  Future<void> _previewDocument(int orgId, int docId) async {
    final api = context.read<EBloodApi>();
    try {
      final doc = await api.getAdminEntityDocument(_selectedType, orgId, docId);
      if (!mounted) return;
      final mime = (doc['mime'] ?? '').toString();
      final base64Str = (doc['contentBase64'] ?? '').toString();
      final bytes = base64Str.isNotEmpty ? base64Decode(base64Str) : null;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            (doc['fileName'] ?? doc['docType'] ?? 'Document').toString(),
          ),
          content: SingleChildScrollView(
            child: bytes != null && mime.startsWith('image/')
                ? Image.memory(bytes, fit: BoxFit.contain)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Type: ${doc['docType']}'),
                      Text('MIME: $mime'),
                      Text('Size: ${doc['size']} bytes'),
                      const SizedBox(height: 8),
                      const Text(
                        'Verified binary document uploaded and stored securely in database.',
                        style: TextStyle(color: AppTheme.muted, fontSize: 12),
                      ),
                    ],
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _changeUserRole(Map<String, dynamic> user) async {
    final userId = int.tryParse('${user['user_id'] ?? user['id'] ?? 0}') ?? 0;
    String selectedRole = (user['role'] ?? 'CUSTOMER').toString().toUpperCase();
    const roleOptions = [
      'CUSTOMER',
      'HOSPITAL',
      'NGO',
      'BLOOD_BANK',
      'ORGANIZATION',
      'BUSINESS',
      'ADMIN',
    ];
    if (!roleOptions.contains(selectedRole)) selectedRole = 'CUSTOMER';

    final confirmed = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(
            'Update Role: ${user['full_name'] ?? user['fullName'] ?? ''}',
          ),
          content: DropdownButtonFormField<String>(
            initialValue: selectedRole,
            decoration: const InputDecoration(labelText: 'Assign Role'),
            items: roleOptions
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) {
              if (v != null) setModalState(() => selectedRole = v);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(selectedRole),
              child: const Text('Save Role'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == null || !mounted) return;
    try {
      await context.read<EBloodApi>().updateUserRole(userId, confirmed);
      _snack('Updated role to $confirmed');
      _loadUsers();
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _toggleSuspension(Map<String, dynamic> user) async {
    final userId = int.tryParse('${user['user_id'] ?? user['id'] ?? 0}') ?? 0;
    final userName = (user['full_name'] ?? user['fullName'] ?? 'User')
        .toString();
    final userEmail = (user['email'] ?? '').toString();
    final suspended =
        user['suspended'] == true ||
        user['status']?.toString().toUpperCase() == 'SUSPENDED';
    final reasonCtrl = TextEditingController();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(suspended ? 'Reactivate Account' : 'Suspend Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              suspended
                  ? 'Are you sure you want to reactivate access for $userName ($userEmail)?'
                  : 'Are you sure you want to suspend $userName ($userEmail)? The user will be blocked from logging in.',
              style: const TextStyle(fontSize: 13, color: AppTheme.navy),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: InputDecoration(
                labelText: suspended
                    ? 'Reactivation Note (Optional)'
                    : 'Suspension Reason (Required)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: suspended ? AppTheme.success : AppTheme.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (!suspended && reasonCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop(true);
            },
            child: Text(
              suspended ? 'Confirm Reactivation' : 'Confirm Suspension',
            ),
          ),
        ],
      ),
    );

    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (confirm != true || !mounted) return;

    try {
      await context.read<EBloodApi>().setUserSuspension(
        userId,
        suspend: !suspended,
        reason: reason,
      );
      setState(() {
        user['suspended'] = !suspended;
        user['status'] = !suspended ? 'SUSPENDED' : 'ACTIVE';
        user['is_active'] = !suspended ? 0 : 1;
      });
      _snack(
        suspended
            ? 'Account for $userName successfully reactivated.'
            : 'Account for $userName successfully suspended.',
      );
      _loadUsers();
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Failed to update suspension status: $e');
    }
  }

  Future<void> _editUserProfileDialog(Map<String, dynamic> user) async {
    final userId = int.tryParse('${user['user_id'] ?? user['id'] ?? 0}') ?? 0;
    final nameCtrl = TextEditingController(
      text: (user['full_name'] ?? user['fullName'] ?? '').toString(),
    );
    final emailCtrl = TextEditingController(
      text: (user['email'] ?? '').toString(),
    );
    final phoneCtrl = TextEditingController(
      text: (user['mobile'] ?? user['phone'] ?? '').toString(),
    );
    final districtCtrl = TextEditingController(
      text: (user['district'] ?? '').toString(),
    );
    final addressCtrl = TextEditingController(
      text: (user['address'] ?? user['street'] ?? '').toString(),
    );
    String bloodGroup =
        AppConfig.bloodGroups.contains(
          user['blood_group'] ?? user['bloodGroup'],
        )
        ? (user['blood_group'] ?? user['bloodGroup']).toString()
        : 'O+';
    final formKey = GlobalKey<FormState>();

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Edit Profile: ${nameCtrl.text}'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Enter valid name'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                    ),
                    validator: (v) {
                      final s = (v ?? '').trim();
                      if (s.isEmpty || !s.contains('@')) {
                        return 'Enter valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone / Mobile',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: bloodGroup,
                    decoration: const InputDecoration(labelText: 'Blood Group'),
                    items: AppConfig.bloodGroups
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => bloodGroup = v);
                    },
                  ),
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
                try {
                  final body = <String, dynamic>{
                    'full_name': nameCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                    if (phoneCtrl.text.trim().isNotEmpty)
                      'mobile': phoneCtrl.text.trim(),
                    'blood_group': bloodGroup,
                    if (districtCtrl.text.trim().isNotEmpty)
                      'district': districtCtrl.text.trim(),
                    if (addressCtrl.text.trim().isNotEmpty)
                      'address': addressCtrl.text.trim(),
                  };
                  await context.read<EBloodApi>().updateAdminUserProfile(
                    userId,
                    body,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } on ApiException catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text(e.message)));
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Save Profile Changes'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    districtCtrl.dispose();
    addressCtrl.dispose();

    if (updated == true && mounted) {
      _snack('User profile updated successfully.');
      _loadUsers();
    }
  }

  Future<void> _overrideRequestDialog(BloodRequestModel req) async {
    String status = 'FULFILLED';
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Admin Override: Request #${req.id}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Target Status'),
                items:
                    const [
                          'PENDING',
                          'UNDER_REVIEW',
                          'APPROVED',
                          'SEARCHING_INVENTORY',
                          'SEARCHING_DONORS',
                          'DONOR_FOUND',
                          'DONATION_SCHEDULED',
                          'DONATION_COMPLETED',
                          'BLOOD_RESERVED',
                          'IN_TRANSIT',
                          'DELIVERED',
                          'COMPLETED',
                          'CANCELLED',
                          'REJECTED',
                          'EXPIRED',
                        ]
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => status = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'Override Reason'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Apply Override'),
            ),
          ],
        ),
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (ok != true || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm status override'),
        content: Text(
          'Change request #${req.id} to $status.'
          '${reason.isEmpty ? '' : '\nReason: $reason'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<EBloodApi>().overrideBloodRequestStatus(
        req.id,
        status,
        reason,
      );
      _snack('Request #${req.id} overridden to $status.');
      _load();
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _createTemplateDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final subjectCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String channel = 'PUSH';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Create Notification Template'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Template Key'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: channel,
                  decoration: const InputDecoration(labelText: 'Channel'),
                  items: const ['PUSH', 'EMAIL', 'SMS']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => channel = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: subjectCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Title / Subject',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: bodyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Body'),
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
                  await context.read<EBloodApi>().createAdminTemplate({
                    'name': nameCtrl.text.trim(),
                    'channel': channel,
                    'subject': subjectCtrl.text.trim(),
                    'body': bodyCtrl.text.trim(),
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    subjectCtrl.dispose();
    bodyCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _createArticleDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'eligibility');
    final contentCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add AI Knowledge Article'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Article Title'),
                validator: (v) =>
                    (v == null || v.trim().length < 3) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: catCtrl,
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: contentCtrl,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Content'),
                validator: (v) =>
                    (v == null || v.trim().length < 5) ? 'Required' : null,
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
                await context.read<EBloodApi>().createAdminKnowledgeArticle({
                  'title': titleCtrl.text.trim(),
                  'category': catCtrl.text.trim(),
                  'content': contentCtrl.text.trim(),
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Publish Article'),
          ),
        ],
      ),
    );
    titleCtrl.dispose();
    catCtrl.dispose();
    contentCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  void _openAdminChangePasswordModal() {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Admin Password'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Enter current password and new password. You will receive a 2FA OTP code to confirm.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.muted),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: currentPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                  ),
                  validator: (v) => (v == null || v.isEmpty)
                      ? 'Enter current password'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: newPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New Password (8+ chars)',
                  ),
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Must be at least 8 characters'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: confirmPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm New Password',
                  ),
                  validator: (v) =>
                      (v != newPassCtrl.text) ? 'Passwords do not match' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final userEmail =
                  context.read<AuthState>().user?.email ??
                  'pokhrelsujal854@gmail.com';
              final api = context.read<EBloodApi>();
              try {
                final sendRes = await api.requestAdminCredentialChangeOtp(
                  currentEmail: userEmail,
                  currentPassword: currentPassCtrl.text,
                  changeType: 'PASSWORD',
                );
                final sendRaw = sendRes['data'];
                final sendData = sendRaw is Map<String, dynamic>
                    ? sendRaw
                    : (sendRaw is Map
                          ? Map<String, dynamic>.from(sendRaw)
                          : sendRes);
                final credentialToken = sendData['credentialToken']?.toString();
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (mounted) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AdminIdentityVerificationScreen(
                        currentEmail: userEmail,
                        currentPassword: currentPassCtrl.text,
                        changeType: 'PASSWORD',
                        newPassword: newPassCtrl.text,
                        credentialToken: credentialToken,
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Request OTP'),
          ),
        ],
      ),
    );
  }

  void _openAdminChangeGmailModal() {
    final currentPassCtrl = TextEditingController();
    final newEmailCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Admin Gmail / Email'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Enter current password and new admin Gmail. You will receive an OTP code to confirm.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.muted),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: currentPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Admin Password',
                  ),
                  validator: (v) => (v == null || v.isEmpty)
                      ? 'Enter current password'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: newEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'New Admin Gmail Address',
                  ),
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isEmpty || !s.contains('@'))
                      return 'Enter a valid email';
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final userEmail =
                  context.read<AuthState>().user?.email ??
                  'pokhrelsujal854@gmail.com';
              final api = context.read<EBloodApi>();
              try {
                final sendRes = await api.requestAdminCredentialChangeOtp(
                  currentEmail: userEmail,
                  currentPassword: currentPassCtrl.text,
                  changeType: 'EMAIL',
                  newEmail: newEmailCtrl.text.trim(),
                );
                final sendRaw = sendRes['data'];
                final sendData = sendRaw is Map<String, dynamic>
                    ? sendRaw
                    : (sendRaw is Map
                          ? Map<String, dynamic>.from(sendRaw)
                          : sendRes);
                final credentialToken = sendData['credentialToken']?.toString();
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (mounted) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AdminIdentityVerificationScreen(
                        currentEmail: userEmail,
                        currentPassword: currentPassCtrl.text,
                        changeType: 'EMAIL',
                        newEmail: newEmailCtrl.text.trim(),
                        credentialToken: credentialToken,
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Request OTP'),
          ),
        ],
      ),
    );
  }

  Future<void> _editPlatformSettingsDialog() async {
    final cooldownCtrl = TextEditingController(
      text: '${_platformSettings['donationCooldownDays'] ?? 90}',
    );
    final sosRadiusCtrl = TextEditingController(
      text: '${_platformSettings['defaultSosRadiusKm'] ?? 25}',
    );
    bool maintenance = _platformSettings['maintenanceMode'] == true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Global Platform & Security Settings'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: cooldownCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Donation Cooldown Interval (Days)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: sosRadiusCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Default SOS Broadcast Radius (km)',
                  ),
                ),
                SwitchListTile.adaptive(
                  value: maintenance,
                  title: const Text('Maintenance Banner Mode'),
                  onChanged: (v) => setModalState(() => maintenance = v),
                ),
                const Divider(height: 24),
                const Text(
                  'Admin Security & Credentials',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.lock_reset_rounded, size: 16),
                        label: const Text(
                          'Change Password',
                          style: TextStyle(fontSize: 11),
                        ),
                        onPressed: () {
                          Navigator.of(ctx).pop(false);
                          _openAdminChangePasswordModal();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(
                          Icons.mark_email_read_rounded,
                          size: 16,
                        ),
                        label: const Text(
                          'Change Gmail',
                          style: TextStyle(fontSize: 11),
                        ),
                        onPressed: () {
                          Navigator.of(ctx).pop(false);
                          _openAdminChangeGmailModal();
                        },
                      ),
                    ),
                  ],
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
                try {
                  await context.read<EBloodApi>().updateAdminPlatformSettings({
                    'donationCooldownDays':
                        int.tryParse(cooldownCtrl.text.trim()) ?? 90,
                    'defaultSosRadiusKm':
                        int.tryParse(sosRadiusCtrl.text.trim()) ?? 25,
                    'maintenanceMode': maintenance,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Save Settings'),
            ),
          ],
        ),
      ),
    );
    cooldownCtrl.dispose();
    sosRadiusCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.crimson,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Admin Governance Console',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _editPlatformSettingsDialog,
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            tooltip: 'Platform Settings',
          ),
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Refresh Data',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          isScrollable: true,
          labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: [
            Tab(text: 'Overview & AI'),
            Tab(text: 'Approvals'),
            Tab(text: 'Users'),
            Tab(text: 'Emergencies'),
            Tab(text: 'Blood Stock'),
            Tab(text: 'Ops & AI Admin'),
          ],
        ),
      ),
      body: _loading
          ? const AppLoadingView(shimmer: true)
          : _error != null
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: ApiErrorCard(
                title: 'Console Load Failed',
                message: _error!,
                onRetry: _load,
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                KeyedSubtree(
                  key: const ValueKey('admin-overview'),
                  child: _buildOverviewAiTab(),
                ),
                KeyedSubtree(
                  key: const ValueKey('admin-approvals'),
                  child: _buildApprovalsTab(),
                ),
                KeyedSubtree(
                  key: const ValueKey('admin-users'),
                  child: _buildUsersTab(),
                ),
                KeyedSubtree(
                  key: const ValueKey('admin-emergencies'),
                  child: _buildEmergenciesTab(),
                ),
                KeyedSubtree(
                  key: const ValueKey('admin-stock'),
                  child: _buildBloodStockTab(),
                ),
                KeyedSubtree(
                  key: const ValueKey('admin-ops'),
                  child: _buildOpsAdminTab(),
                ),
              ],
            ),
    );
  }

  String? _stockBloodGroupFilter;
  List<Map<String, dynamic>> _networkStock = const [];

  Widget _buildBloodStockTab() {
    final api = context.read<EBloodApi>();

    final Map<String, int> groupUnits = {
      'A+': 0,
      'A-': 0,
      'B+': 0,
      'B-': 0,
      'AB+': 0,
      'AB-': 0,
      'O+': 0,
      'O-': 0,
    };
    int totalUnits = 0;
    int lowStockCount = 0;

    for (final item in _networkStock) {
      final bg = (item['blood_group'] ?? item['bloodGroup'] ?? 'O+').toString();
      final units =
          int.tryParse('${item['units'] ?? item['available_units'] ?? 0}') ?? 0;
      groupUnits[bg] = (groupUnits[bg] ?? 0) + units;
      totalUnits += units;
      if (units < 5) lowStockCount++;
    }

    final filteredStock = _stockBloodGroupFilter == null
        ? _networkStock
        : _networkStock
              .where(
                (e) =>
                    (e['blood_group'] ?? e['bloodGroup'] ?? '') ==
                    _stockBloodGroupFilter,
              )
              .toList();

    return RefreshIndicator(
      onRefresh: () async {
        final stock = await api.getInventoryBatches();
        if (mounted) {
          setState(() {
            _networkStock = stock
                .map(
                  (e) => {
                    'hospital_name':
                        e['facility_name'] ??
                        e['hospital_name'] ??
                        e['name'] ??
                        'Network Facility',
                    'blood_group': e['group_name'] ?? e['blood_group'] ?? 'O+',
                    'units':
                        e['available_quantity'] ??
                        e['units'] ??
                        e['quantity'] ??
                        0,
                    'inventory_id': e['inventory_id'] ?? e['id'] ?? 0,
                  },
                )
                .toList();
          });
        }
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: 'Total Blood Units',
                  value: '$totalUnits Units',
                  icon: Icons.water_drop_rounded,
                  accentColor: AppTheme.crimson,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MetricTile(
                  label: 'Low Stock Alerts',
                  value: '$lowStockCount Items',
                  icon: Icons.warning_rounded,
                  accentColor: AppTheme.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final button = ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.crimson,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Blood Stock'),
                onPressed: _openAddBloodStockDialog,
              );
              final title = const Expanded(
                child: Text(
                  'Stock by Blood Group',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
              );
              if (constraints.maxWidth < 430) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Stock by Blood Group',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(alignment: Alignment.centerLeft, child: button),
                  ],
                );
              }
              return Row(children: [title, const SizedBox(width: 8), button]);
            },
          ),
          const SizedBox(height: 12),
          AppBloodGroupStockTiles(groupUnits: groupUnits),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final dropdown = DropdownButtonHideUnderline(
                child: DropdownButton<String?>(
                  isExpanded: true,
                  value: _stockBloodGroupFilter,
                  hint: const Text(
                    'All Blood Groups',
                    overflow: TextOverflow.ellipsis,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('All Blood Groups'),
                    ),
                    ...AppConfig.bloodGroups.map(
                      (g) => DropdownMenuItem(value: g, child: Text(g)),
                    ),
                  ],
                  onChanged: (v) => setState(() => _stockBloodGroupFilter = v),
                ),
              );
              if (constraints.maxWidth < 430) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Facility Inventory Batches',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(width: double.infinity, child: dropdown),
                  ],
                );
              }
              return Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Facility Inventory Batches',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(width: 180, child: dropdown),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          if (filteredStock.isEmpty)
            const EmptyStateWidget(
              icon: Icons.inventory_2_rounded,
              title: 'No Blood Stock Batches Found',
              subtitle: 'Add new blood stock batches or refresh network data.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredStock.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = filteredStock[index];
                final facility =
                    (item['hospital_name'] ??
                            item['name'] ??
                            item['facility'] ??
                            'Network Facility')
                        .toString();
                final bg = (item['blood_group'] ?? item['bloodGroup'] ?? 'O+')
                    .toString();
                final units =
                    int.tryParse(
                      '${item['units'] ?? item['available_units'] ?? 0}',
                    ) ??
                    0;
                final id =
                    int.tryParse(
                      '${item['id'] ?? item['inventory_id'] ?? index}',
                    ) ??
                    index;

                return DashboardCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      BloodGroupBadge(bloodGroup: bg),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              facility,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: AppTheme.navy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Available: $units units • Updated: ${DateTime.now().toString().split(' ').first}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.danger,
                        ),
                        icon: const Icon(
                          Icons.remove_circle_outline_rounded,
                          size: 18,
                        ),
                        label: const Text('Discard / Remove'),
                        onPressed: () =>
                            _discardStockBatchDialog(id, facility, bg),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Future<void> _openAddBloodStockDialog() async {
    if (_inventoryFacilities.isEmpty) {
      try {
        final facilities = await context
            .read<EBloodApi>()
            .getInventoryFacilities();
        if (!mounted) return;
        setState(() => _inventoryFacilities = facilities);
      } on ApiException catch (e) {
        _snack(e.message);
      }
    }
    final formKey = GlobalKey<FormState>();
    final unitsCtrl = TextEditingController(text: '5');
    final notesCtrl = TextEditingController();
    String bloodGroup = 'O+';
    Map<String, dynamic>? selectedFacility;
    DateTime collectionDate = DateTime.now();
    DateTime expiryDate = DateTime.now().add(const Duration(days: 35));

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Blood Stock Batch'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<Map<String, dynamic>>(
                    isExpanded: true,
                    initialValue: selectedFacility,
                    decoration: const InputDecoration(
                      labelText: 'Available Hospital / Blood Bank / NGO',
                    ),
                    hint: Text(
                      _inventoryFacilities.isEmpty
                          ? 'Loading available facilities...'
                          : 'Select facility',
                    ),
                    items: _inventoryFacilities
                        .map(
                          (facility) => DropdownMenuItem(
                            value: facility,
                            child: Text(
                              '${facility['name'] ?? 'Facility'} '
                              '(${(facility['type'] ?? '').toString().replaceAll('_', ' ')})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    validator: (v) =>
                        v == null ? 'Select an available facility' : null,
                    onChanged: (v) {
                      setDialogState(() => selectedFacility = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: bloodGroup,
                    decoration: const InputDecoration(labelText: 'Blood Group'),
                    items: AppConfig.bloodGroups
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => bloodGroup = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: unitsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Number of Available Units',
                    ),
                    validator: (v) {
                      final val = int.tryParse(v ?? '');
                      if (val == null || val <= 0)
                        return 'Enter valid units count (> 0)';
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: collectionDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null)
                              setDialogState(() => collectionDate = picked);
                          },
                          child: Text(
                            'Coll: ${collectionDate.toString().split(' ').first}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: expiryDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 120),
                              ),
                            );
                            if (picked != null)
                              setDialogState(() => expiryDate = picked);
                          },
                          child: Text(
                            'Exp: ${expiryDate.toString().split(' ').first}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Optional Notes',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final api = context.read<EBloodApi>();
                try {
                  await api.addInventoryBatch({
                    'facility_id':
                        int.tryParse(
                          '${selectedFacility?['facility_id'] ?? selectedFacility?['id'] ?? 0}',
                        ) ??
                        0,
                    'facility_type': '${selectedFacility?['type'] ?? ''}',
                    if (selectedFacility?['type'] == 'BLOOD_BANK')
                      'blood_bank_id':
                          int.tryParse('${selectedFacility?['id'] ?? 0}') ?? 0,
                    'blood_group': bloodGroup,
                    'units': int.tryParse(unitsCtrl.text.trim()) ?? 1,
                    'collection_date': collectionDate.toIso8601String(),
                    'expiry_date': expiryDate.toIso8601String(),
                    'status': 'AVAILABLE',
                    'notes': notesCtrl.text.trim(),
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (!mounted) return;
                  await _load();
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Save Stock Batch'),
            ),
          ],
        ),
      ),
    );
  }

  void _discardStockBatchDialog(int id, String facility, String bg) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove / Discard $bg Stock Batch'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Facility: $facility\nEnter mandatory reason for removing/discarding this batch:',
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason for Discard',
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
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final r = reasonCtrl.text.trim();
              if (r.isEmpty) return;
              try {
                await context.read<EBloodApi>().discardInventory(id, r);
                if (ctx.mounted) Navigator.of(ctx).pop();
                _load();
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Confirm Discard'),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewAiTab() {
    final usersStat = _stats['users'] as Map? ?? const {};
    final orgsStat = _stats['organizations'] as Map? ?? const {};
    final reqStat = _stats['requests'] as Map? ?? const {};
    final donStat = _stats['donations'] as Map? ?? const {};
    final byRole = usersStat['by_role'] as Map? ?? const {};
    final verif = orgsStat['verification_breakdown'] as Map? ?? const {};
    final api = context.read<EBloodApi>();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AnimatedStaggerEntrance(
            index: 0,
            child: GridView.count(
              crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.5,
              children: [
                MetricTile(
                  label: 'Total Users',
                  value:
                      '${usersStat['total'] ?? _overview['totalUsers'] ?? 0}',
                  icon: Icons.groups_rounded,
                  accentColor: AppTheme.crimson,
                  subtitle: '${byRole['CUSTOMER'] ?? 0} Donors',
                ),
                MetricTile(
                  label: 'Organizations',
                  value: '${orgsStat['total'] ?? 0}',
                  icon: Icons.local_hospital_rounded,
                  accentColor: AppTheme.info,
                  subtitle: '${verif['PENDING'] ?? 0} Pending',
                ),
                MetricTile(
                  label: 'Blood Requests',
                  value: '${reqStat['total'] ?? _requests.length}',
                  icon: Icons.bloodtype_rounded,
                  accentColor: AppTheme.warning,
                  subtitle:
                      'Fulfillment ${_fulfillment['rate'] ?? _fulfillment['fulfillmentRate'] ?? '-'}',
                ),
                MetricTile(
                  label: 'Donations',
                  value: '${donStat['completed'] ?? 0}',
                  icon: Icons.favorite_rounded,
                  accentColor: AppTheme.success,
                  subtitle:
                      'Retention ${_retention['retentionRate'] ?? _retention['rate'] ?? '-'}',
                ),
              ],
            ),
          ),
          if (byRole.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: byRole.entries
                  .where((e) => e.key.toString() != 'null')
                  .map(
                    (e) => Chip(
                      label: Text(
                        '${e.key}: ${e.value}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: SectionHeader(title: 'AI Demand Forecast Runner'),
              ),
              ElevatedButton.icon(
                onPressed: _runningForecast ? null : _runAiForecast,
                icon: _runningForecast
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_graph_rounded, size: 16),
                label: const Text('Run Model'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DashboardCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 7, label: Text('7 Days')),
                    ButtonSegment(value: 14, label: Text('14 Days')),
                    ButtonSegment(value: 30, label: Text('30 Days')),
                  ],
                  selected: {_forecastDays},
                  onSelectionChanged: (s) {
                    setState(() => _forecastDays = s.first);
                    _load();
                  },
                ),
                const SizedBox(height: 12),
                if (_forecasts.isEmpty)
                  const Text(
                    'Click "Run Model" to generate national demand vs shelf supply forecasts.',
                    style: TextStyle(color: AppTheme.muted, fontSize: 13),
                  )
                else
                  ForecastComparisonChart(forecasts: _forecasts),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Platform Health & Exports'),
          const SizedBox(height: 8),
          DashboardCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_health.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _health.entries
                        .where((e) => e.value is! Map && e.value is! List)
                        .map((e) => Chip(label: Text('${e.key}: ${e.value}')))
                        .toList(),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: api.adminExportCsvUrl()),
                          );
                          _snack('Admin CSV export link copied.');
                        },
                        icon: const Icon(Icons.table_view_rounded, size: 16),
                        label: const Text('Copy CSV Link'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: api.adminExportPdfUrl()),
                          );
                          _snack('Admin PDF report link copied.');
                        },
                        icon: const Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 16,
                        ),
                        label: const Text('Copy PDF Link'),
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
  }

  Widget _buildApprovalsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionHeader(title: 'Entity Verification Queue'),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _categories.map((cat) {
              final selected = cat.key == _selectedType;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  avatar: Icon(
                    cat.icon,
                    size: 16,
                    color: selected ? Colors.white : AppTheme.crimson,
                  ),
                  selectedColor: AppTheme.crimson,
                  label: Text(
                    cat.label,
                    style: TextStyle(
                      color: selected ? Colors.white : AppTheme.crimson,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  selected: selected,
                  onSelected: (_) => _loadCategory(cat.key),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        if (_pending.isEmpty)
          const EmptyStateWidget(
            icon: Icons.verified_outlined,
            title: 'Queue Clear',
            subtitle: 'No pending submissions in this category.',
          )
        else
          ...List.generate(_pending.length, (index) {
            final item = _pending[index];
            final id =
                int.tryParse('${item['id'] ?? item['offer_id'] ?? 0}') ?? 0;
            final name =
                (item['name'] ??
                        item['title'] ??
                        item['business_name'] ??
                        'Submission #$id')
                    .toString();
            final email =
                (item['official_email'] ?? item['business_name'] ?? '')
                    .toString();
            final canInspect =
                _selectedType != 'businesses' && _selectedType != 'offers';
            return AnimatedStaggerEntrance(
              index: index,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DashboardCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          StatusBadge(
                            status: (item['status'] ?? 'PENDING').toString(),
                          ),
                        ],
                      ),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          email,
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          if (canInspect)
                            OutlinedButton.icon(
                              onPressed: () => _inspectEntity(id),
                              icon: const Icon(
                                Icons.folder_open_rounded,
                                size: 16,
                              ),
                              label: const Text('Docs'),
                            ),
                          if (_selectedType == 'blood-banks')
                            TextButton(
                              onPressed: () => _suspendBank(id),
                              child: const Text(
                                'Suspend',
                                style: TextStyle(color: AppTheme.warning),
                              ),
                            ),
                          TextButton(
                            onPressed: () => _reject(id),
                            child: const Text(
                              'Reject',
                              style: TextStyle(color: AppTheme.danger),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _approve(id),
                            icon: const Icon(Icons.check_rounded, size: 16),
                            label: const Text('Approve'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        if (_campaigns.isNotEmpty) ...[
          const SizedBox(height: 16),
          SectionHeader(title: 'Campaigns Oversight (${_campaigns.length})'),
          const SizedBox(height: 8),
          ..._campaigns.map((c) {
            final cid = int.tryParse('${c['id'] ?? c['camp_id'] ?? 0}') ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (c['title'] ?? 'Camp #$cid').toString(),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${c['venue'] ?? ''} • ${c['status'] ?? 'PENDING'}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        await context.read<EBloodApi>().approveCamp(cid);
                        _load();
                      },
                      child: const Text('Approve'),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildUsersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _userSearchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Search users by name or email...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    isDense: true,
                    suffixIcon: _userSearchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _userSearchCtrl.clear();
                              _loadUsers();
                            },
                          )
                        : null,
                  ),
                  onSubmitted: (_) => _loadUsers(),
                ),
              ),
              const SizedBox(width: 8),
              AppButton(
                label: 'Find',
                fullWidth: false,
                height: 46,
                onPressed: _loadUsers,
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: _roleFilters.map((role) {
              final selected = role == _selectedRoleFilter;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: Text(
                    role,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : null,
                    ),
                  ),
                  selected: selected,
                  selectedColor: AppTheme.crimson,
                  onSelected: (_) {
                    setState(() => _selectedRoleFilter = role);
                    _loadUsers();
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _users.isEmpty
              ? const EmptyStateWidget(
                  icon: Icons.people_outline,
                  title: 'No Users Found',
                  subtitle: 'Try another search query or role filter.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _users.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final u = _users[index];
                    final suspended =
                        u['suspended'] == true ||
                        u['status']?.toString().toUpperCase() == 'SUSPENDED';
                    return AnimatedStaggerEntrance(
                      index: index,
                      child: DashboardCard(
                        padding: EdgeInsets.zero,
                        borderColor: suspended ? AppTheme.danger : null,
                        child: ListTile(
                          leading: u['blood_group'] != null
                              ? BloodGroupBadge(
                                  bloodGroup: u['blood_group'].toString(),
                                )
                              : CircleAvatar(
                                  backgroundColor: AppTheme.crimsonLight,
                                  child: Text(
                                    (u['full_name'] ?? u['fullName'] ?? 'U')
                                        .toString()
                                        .substring(0, 1)
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      color: AppTheme.crimson,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                          title: Text(
                            (u['full_name'] ?? u['fullName'] ?? 'User')
                                .toString(),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            [
                              (u['email'] ?? '').toString(),
                              if (suspended) 'SUSPENDED',
                            ].where((s) => s.isNotEmpty).join(' • '),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusBadge(
                                status: (u['role'] ?? 'CUSTOMER').toString(),
                              ),
                              IconButton(
                                icon: Icon(
                                  suspended
                                      ? Icons.lock_open_rounded
                                      : Icons.block_rounded,
                                  size: 18,
                                  color: suspended
                                      ? AppTheme.success
                                      : AppTheme.warning,
                                ),
                                tooltip: suspended
                                    ? 'Reactivate User'
                                    : 'Suspend User',
                                onPressed: () => _toggleSuspension(u),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.manage_accounts_rounded,
                                  size: 18,
                                ),
                                tooltip: 'Edit Profile',
                                onPressed: () => _editUserProfileDialog(u),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                tooltip: 'Change Role',
                                onPressed: () => _changeUserRole(u),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmergenciesTab() {
    final emergencyRows = _emergencies['emergencyRequests'];
    final broadcastRows = _emergencies['activeBroadcasts'];
    final activeSos =
        _emergencies['activeSosCount'] ??
        (emergencyRows is List ? emergencyRows.length : 0);
    final broadcasts =
        _emergencies['activeBroadcastCount'] ??
        _emergencies['activeBroadcastsCount'] ??
        (broadcastRows is List ? broadcastRows.length : 0);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth =
                (constraints.maxWidth - 10) /
                (constraints.maxWidth < 320 ? 1 : 2);
            final cards = [
              SizedBox(
                width: cardWidth,
                child: MetricTile(
                  label: 'Active SOS Alerts',
                  value: '$activeSos',
                  icon: Icons.emergency_rounded,
                  accentColor: AppTheme.crimson,
                ),
              ),
              SizedBox(
                width: cardWidth,
                child: MetricTile(
                  label: 'Live Broadcasts',
                  value: '$broadcasts',
                  icon: Icons.sensors_rounded,
                  accentColor: AppTheme.warning,
                ),
              ),
            ];
            return constraints.maxWidth < 320
                ? Column(
                    children: [cards[0], const SizedBox(height: 10), cards[1]],
                  )
                : Wrap(spacing: 10, runSpacing: 10, children: cards);
          },
        ),
        const SizedBox(height: 16),
        const SectionHeader(title: 'Blood Requests & Status Override'),
        const SizedBox(height: 8),
        if (_requests.isEmpty)
          const EmptyStateWidget(
            icon: Icons.emergency_outlined,
            title: 'No Blood Requests',
            subtitle: 'Requests submitted across hospitals appear here.',
          )
        else
          ..._requests.asMap().entries.map((entry) {
            final r = entry.value;
            return AnimatedStaggerEntrance(
              index: entry.key,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DashboardCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          BloodGroupBadge(bloodGroup: r.bloodGroup),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.patientName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${r.component} • ${r.unitsRequested} unit(s) • ${r.priority}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusBadge(status: r.status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () => _overrideRequestDialog(r),
                            child: const Text('Override Status'),
                          ),
                          if (r.status == 'APPROVED')
                            ElevatedButton(
                              onPressed: () async {
                                await context
                                    .read<EBloodApi>()
                                    .acceptBloodRequest(r.id);
                                _load();
                              },
                              child: const Text('Start Search'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildOpsAdminTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_feedbackSummary.isNotEmpty) ...[
          const SectionHeader(title: 'User Satisfaction Summary'),
          const SizedBox(height: 8),
          DashboardCard(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: _feedbackSummary.entries
                  .where((e) => e.value is! List && e.value is! Map)
                  .map((e) => Chip(label: Text('${e.key}: ${e.value}')))
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),
        ],
        SectionHeader(
          title: 'Complaints & Support Queue (${_complaints.length})',
        ),
        const SizedBox(height: 8),
        if (_complaints.isEmpty)
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Text(
              'No open support complaints.',
              style: TextStyle(color: AppTheme.muted),
            ),
          )
        else
          ..._complaints.take(10).map((c) {
            final cid = int.tryParse('${c['id'] ?? 0}') ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (c['subject'] ?? 'Ticket #$cid').toString(),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        StatusBadge(status: (c['status'] ?? 'OPEN').toString()),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: () async {
                            await context.read<EBloodApi>().replyAdminComplaint(
                              cid,
                              'Reviewed by eBlood Admin team. Action is in progress.',
                            );
                            _snack('Reply sent to user.');
                            _load();
                          },
                          child: const Text('Quick Reply'),
                        ),
                        TextButton(
                          onPressed: () async {
                            await context
                                .read<EBloodApi>()
                                .escalateAdminComplaint(
                                  cid,
                                  'Escalated for governance resolution',
                                );
                            _load();
                          },
                          child: const Text('Escalate'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        if (_escalations.isNotEmpty) ...[
          const SizedBox(height: 16),
          SectionHeader(title: 'Escalations (${_escalations.length})'),
          const SizedBox(height: 8),
          ..._escalations.map((esc) {
            final eid = int.tryParse('${esc['id'] ?? 0}') ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        (esc['reason'] ?? 'Escalation #$eid').toString(),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        await context.read<EBloodApi>().resolveAdminEscalation(
                          eid,
                          'Resolved by Admin',
                        );
                        _load();
                      },
                      child: const Text('Resolve'),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Notification Templates (${_templates.length})',
          actionLabel: 'New Template',
          onAction: _createTemplateDialog,
        ),
        const SizedBox(height: 8),
        ..._templates.map((t) {
          final tid = int.tryParse('${t['id'] ?? 0}') ?? 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DashboardCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(
                  Icons.notifications_active_rounded,
                  color: AppTheme.crimson,
                ),
                title: Text(
                  (t['name'] ?? t['subject'] ?? 'Template #$tid').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${t['channel'] ?? 'PUSH'} • ${t['body'] ?? ''}',
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppTheme.danger,
                  ),
                  onPressed: () async {
                    await context.read<EBloodApi>().deleteAdminTemplate(tid);
                    _load();
                  },
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'AI Knowledge Base Articles (${_articles.length})',
          actionLabel: 'Add Article',
          onAction: _createArticleDialog,
        ),
        const SizedBox(height: 8),
        ..._articles.map((a) {
          final aid = int.tryParse('${a['id'] ?? 0}') ?? 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DashboardCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(
                  Icons.menu_book_rounded,
                  color: AppTheme.crimson,
                ),
                title: Text(
                  (a['title'] ?? 'Article #$aid').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${a['category'] ?? 'general'}'),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppTheme.danger,
                  ),
                  onPressed: () async {
                    await context.read<EBloodApi>().deleteAdminKnowledgeArticle(
                      aid,
                    );
                    _load();
                  },
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        if (_emailStatus.isNotEmpty) ...[
          const SectionHeader(title: 'Email Quota & Delivery Logs'),
          const SizedBox(height: 8),
          DashboardCard(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: _emailStatus.entries
                  .map((e) => Chip(label: Text('${e.key}: ${e.value}')))
                  .toList(),
            ),
          ),
          const SizedBox(height: 10),
        ],
        ..._emailLogs
            .take(10)
            .map(
              (el) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DashboardCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.mail_outline_rounded,
                      color: AppTheme.crimson,
                    ),
                    title: Text(
                      (el['subject'] ?? el['template'] ?? 'Email').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'To: ${el['to_email'] ?? '-'} • ${el['created_at'] ?? ''}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: StatusBadge(
                      status: (el['status'] ?? 'SENT').toString(),
                    ),
                  ),
                ),
              ),
            ),
        const SizedBox(height: 16),
        SectionHeader(title: 'Platform Audit Logs (${_auditLogs.length})'),
        const SizedBox(height: 8),
        ..._auditLogs
            .take(15)
            .map(
              (log) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DashboardCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.security_rounded,
                      color: AppTheme.crimson,
                    ),
                    title: Text(
                      (log['action'] ?? 'Event').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${log['entity_type'] ?? ''} #${log['entity_id'] ?? ''} • ${log['created_at'] ?? ''}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _ApprovalCategory {
  final String key;
  final String label;
  final IconData icon;
  const _ApprovalCategory(this.key, this.label, this.icon);
}
