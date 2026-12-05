import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../map/map_explorer_screen.dart';
import '../requests/blood_requests_screen.dart';
import '../requests/sos_request_dialog.dart';
import '../transport/deliveries_screen.dart';

class HospitalDashboardScreen extends StatefulWidget {
  const HospitalDashboardScreen({super.key});

  @override
  State<HospitalDashboardScreen> createState() =>
      _HospitalDashboardScreenState();
}

class _HospitalDashboardScreenState extends State<HospitalDashboardScreen> {
  Map<String, dynamic> _profile = const {};
  Map<String, dynamic> _analytics = const {};
  List<BloodRequestModel> _requests = const [];
  List<SmartDonorMatchModel> _smartMatches = const [];
  List<Map<String, dynamic>> _legacyDonors = const [];
  List<Map<String, dynamic>> _inventory = const [];
  List<Map<String, dynamic>> _parLevels = const [];
  List<Map<String, dynamic>> _alerts = const [];
  List<DemandForecastModel> _forecasts = const [];
  List<Map<String, dynamic>> _appointments = const [];
  List<Map<String, dynamic>> _donations = const [];
  List<Map<String, dynamic>> _issues = const [];
  List<CampEventModel> _camps = const [];
  List<AvailabilityItem> _networkStock = const [];
  List<Map<String, dynamic>> _transfers = const [];
  List<Map<String, dynamic>> _staff = const [];
  List<Map<String, dynamic>> _branches = const [];
  List<Map<String, dynamic>> _auditLogs = const [];

  String _matchGroup = 'O+';
  int? _selectedRequestForMatch;
  int _forecastDays = 7;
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
    final api = context.read<EBloodApi>();
    final user = context.read<AuthState>().user;
    final lat = user?.gpsLat ?? 27.7172;
    final lng = user?.gpsLng ?? 85.3240;

    try {
      final results = await Future.wait([
        api.getHospitalProfile().catchError((_) => <String, dynamic>{}),
        api.getHospitalAnalytics(days: 30).catchError((_) => <String, dynamic>{}),
        api.getHospitalRequests().catchError((_) => <BloodRequestModel>[]),
        api.getBloodRequests().catchError((_) => <BloodRequestModel>[]),
        api
            .getSmartDonorMatching(
              bloodGroup: _matchGroup,
              latitude: lat,
              longitude: lng,
              radiusKm: 35,
            )
            .catchError((_) => <SmartDonorMatchModel>[]),
        api
            .findNearbyDonors(
              bloodGroup: _matchGroup,
              maxDistanceKm: 40,
              latitude: lat,
              longitude: lng,
            )
            .catchError((_) => <Map<String, dynamic>>[]),
        api.getHospitalInventory().catchError((_) => <Map<String, dynamic>>[]),
        api.getHospitalParLevels().catchError((_) => <Map<String, dynamic>>[]),
        api
            .getHospitalInventoryAlerts()
            .catchError((_) => <Map<String, dynamic>>[]),
        api
            .getHospitalForecast(horizonDays: _forecastDays)
            .catchError((_) => <DemandForecastModel>[]),
        api.getHospitalAppointments().catchError((_) => <Map<String, dynamic>>[]),
        api.getHospitalDonations().catchError((_) => <Map<String, dynamic>>[]),
        api.getStaffDonations().catchError((_) => <Map<String, dynamic>>[]),
        api.getHospitalIssues().catchError((_) => <Map<String, dynamic>>[]),
        api.getHospitalCamps().catchError((_) => <CampEventModel>[]),
        api
            .searchNetworkStock(latitude: lat, longitude: lng, radiusKm: 50)
            .catchError((_) => <AvailabilityItem>[]),
        api.getHospitalTransfers().catchError((_) => <Map<String, dynamic>>[]),
        api.getHospitalStaff().catchError((_) => <Map<String, dynamic>>[]),
        api.getHospitalBranches().catchError((_) => <Map<String, dynamic>>[]),
        api.getHospitalAuditLogs().catchError((_) => <Map<String, dynamic>>[]),
      ]);

      final hospReqs = results[2] as List<BloodRequestModel>;
      final allReqs = results[3] as List<BloodRequestModel>;
      final hospDon = results[11] as List<Map<String, dynamic>>;
      final staffDon = results[12] as List<Map<String, dynamic>>;

      if (mounted) {
        setState(() {
          _profile = results[0] as Map<String, dynamic>;
          _analytics = results[1] as Map<String, dynamic>;
          _requests = hospReqs.isNotEmpty ? hospReqs : allReqs;
          _smartMatches = results[4] as List<SmartDonorMatchModel>;
          _legacyDonors = results[5] as List<Map<String, dynamic>>;
          _inventory = results[6] as List<Map<String, dynamic>>;
          _parLevels = results[7] as List<Map<String, dynamic>>;
          _alerts = results[8] as List<Map<String, dynamic>>;
          _forecasts = results[9] as List<DemandForecastModel>;
          _appointments = results[10] as List<Map<String, dynamic>>;
          _donations = hospDon.isNotEmpty ? hospDon : staffDon;
          _issues = results[13] as List<Map<String, dynamic>>;
          _camps = results[14] as List<CampEventModel>;
          _networkStock = results[15] as List<AvailabilityItem>;
          _transfers = results[16] as List<Map<String, dynamic>>;
          _staff = results[17] as List<Map<String, dynamic>>;
          _branches = results[18] as List<Map<String, dynamic>>;
          _auditLogs = results[19] as List<Map<String, dynamic>>;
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

  Future<void> _reloadSmartMatches({int? requestId}) async {
    final api = context.read<EBloodApi>();
    final user = context.read<AuthState>().user;
    try {
      List<SmartDonorMatchModel> smart;
      if (requestId != null) {
        smart = await api.getRequestSmartMatches(requestId);
      } else {
        smart = await api.getSmartDonorMatching(
          bloodGroup: _matchGroup,
          latitude: user?.gpsLat ?? 27.7172,
          longitude: user?.gpsLng ?? 85.3240,
          radiusKm: 35,
        );
      }
      final legacy = await api
          .findNearbyDonors(
            bloodGroup: _matchGroup,
            maxDistanceKm: 40,
            latitude: user?.gpsLat ?? 27.7172,
            longitude: user?.gpsLng ?? 85.3240,
          )
          .catchError((_) => <Map<String, dynamic>>[]);
      if (mounted) {
        setState(() {
          _selectedRequestForMatch = requestId;
          _smartMatches = smart;
          _legacyDonors = legacy;
        });
      }
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _reloadForecast(int days) async {
    setState(() => _forecastDays = days);
    try {
      final list =
          await context.read<EBloodApi>().getHospitalForecast(horizonDays: days);
      if (mounted) setState(() => _forecasts = list);
    } catch (_) {}
  }

  Future<void> _editHospitalProfileDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(
      text: (_profile['name'] ?? _profile['hospital_name'] ?? '').toString(),
    );
    final phoneCtrl = TextEditingController(
      text: (_profile['phone'] ?? _profile['emergency_phone'] ?? '').toString(),
    );
    final addrCtrl = TextEditingController(
      text: (_profile['address'] ?? _profile['district'] ?? '').toString(),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Hospital Profile'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Hospital Name'),
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Emergency Phone'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: addrCtrl,
                decoration: const InputDecoration(labelText: 'Address'),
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
                await context.read<EBloodApi>().updateHospitalProfile({
                  'name': nameCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'address': addrCtrl.text.trim(),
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
    );
    nameCtrl.dispose();
    phoneCtrl.dispose();
    addrCtrl.dispose();
    if (ok == true && mounted) {
      _snack('Hospital profile saved.');
      _load();
    }
  }

  Future<void> _launchBroadcastDialog(BloodRequestModel req) async {
    final formKey = GlobalKey<FormState>();
    final radiusCtrl = TextEditingController(text: '25');
    final msgCtrl = TextEditingController(
      text:
          'Urgent ${req.bloodGroup} (${req.component}) needed at ${req.hospitalName ?? 'hospital'}.',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const PulseBeacon(size: 10),
            const SizedBox(width: 8),
            Expanded(child: Text('Emergency Broadcast (#${req.id})')),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: radiusCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Alert Radius (km)'),
                validator: (v) {
                  final r = int.tryParse((v ?? '').trim()) ?? 0;
                  if (r < 1 || r > 200) return 'Enter 1-200 km';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: msgCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Broadcast Note'),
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
                await context.read<EBloodApi>().launchEmergencyBroadcast(
                      req.id,
                      radiusKm: int.tryParse(radiusCtrl.text.trim()) ?? 25,
                      message: msgCtrl.text.trim(),
                    );
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Send SOS Broadcast'),
          ),
        ],
      ),
    );
    radiusCtrl.dispose();
    msgCtrl.dispose();
    if (ok == true && mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Broadcast Dispatched',
        message: 'Nearby compatible donors have been alerted in real time.',
      );
      if (mounted) _viewBroadcastStats(req.id);
    }
  }

  Future<void> _viewBroadcastStats(int requestId) async {
    try {
      final stats =
          await context.read<EBloodApi>().getRequestBroadcast(requestId);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Live Broadcast Tracker (#$requestId)'),
          content: stats.isEmpty
              ? const Text('No active broadcast recorded yet for this request.')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: stats.entries
                      .where((e) => e.value != null && e.value is! List)
                      .map(
                        (e) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                e.key.replaceAll('_', ' ').toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.muted,
                                ),
                              ),
                              Text(
                                '${e.value}',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _inviteSmartDonor(int donorId, String name) async {
    if (_requests.isEmpty) {
      _snack('Create a blood request first to invite a donor.');
      return;
    }
    final user = context.read<AuthState>().user;
    final req = _selectedRequestForMatch != null
        ? _requests.firstWhere(
            (r) => r.id == _selectedRequestForMatch,
            orElse: () => _requests.first,
          )
        : _requests.first;
    try {
      await context.read<EBloodApi>().inviteDonor({
        'request_id': req.id,
        'user_id': donorId,
        'component': req.component,
        'units': req.unitsRequested,
        'hospital': user?.organizationName ?? user?.fullName ?? 'Hospital',
        'location': user?.district ?? 'Kathmandu',
        'urgency': req.priority,
        'response_deadline':
            DateTime.now().add(const Duration(hours: 6)).toIso8601String(),
      });
      if (!mounted) return;
      await SuccessAnimationDialog.show(
        context,
        title: 'Invitation Sent',
        message: 'Urgent ping delivered to $name for Request #${req.id}.',
      );
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _notifyAllMatchedDonors() async {
    if (_requests.isEmpty) {
      _snack('Create an open blood request first.');
      return;
    }
    final req = _requests.first;
    try {
      await context.read<EBloodApi>().notifyMatchedDonors({
        'requestId': req.id,
        'bloodGroup': _matchGroup,
        'donorIds': _smartMatches.map((m) => m.userId).toList(),
      });
      if (!mounted) return;
      await SuccessAnimationDialog.show(
        context,
        title: 'Donors Alerted',
        message: 'Batch notification sent to top matched $_matchGroup donors.',
      );
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _updateInventoryDialog() async {
    final formKey = GlobalKey<FormState>();
    String group = 'O+';
    String component = 'Whole Blood';
    final unitsCtrl = TextEditingController(text: '10');
    final expiryCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd')
          .format(DateTime.now().add(const Duration(days: 35))),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Update Hospital Blood Stock'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: group,
                  decoration: const InputDecoration(labelText: 'Blood Group'),
                  items: AppConfig.bloodGroups
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => group = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: component,
                  decoration: const InputDecoration(labelText: 'Component'),
                  items: AppConfig.bloodComponents
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => component = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: unitsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Units'),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim()) ?? -1;
                    if (n < 0) return 'Enter valid count';
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: expiryCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Expiry (YYYY-MM-DD)'),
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
                  await context.read<EBloodApi>().updateHospitalInventory({
                    'bloodGroup': group,
                    'blood_group': group,
                    'component': component,
                    'units': int.parse(unitsCtrl.text.trim()),
                    'expiryDate': expiryCtrl.text.trim(),
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Save Stock'),
            ),
          ],
        ),
      ),
    );
    unitsCtrl.dispose();
    expiryCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _updateParDialog() async {
    final formKey = GlobalKey<FormState>();
    String group = 'O+';
    final minCtrl = TextEditingController(text: '8');
    final targetCtrl = TextEditingController(text: '20');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Configure Par Minimum Levels'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: group,
                  decoration: const InputDecoration(labelText: 'Blood Group'),
                  items: AppConfig.bloodGroups
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => group = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: minCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Minimum Units'),
                  validator: (v) =>
                      (int.tryParse((v ?? '').trim()) ?? -1) < 0
                          ? 'Required'
                          : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: targetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Target Par'),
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
                  await context.read<EBloodApi>().updateHospitalParLevels({
                    'bloodGroup': group,
                    'minUnits': int.parse(minCtrl.text.trim()),
                    'targetUnits': int.tryParse(targetCtrl.text.trim()) ?? 20,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Save Par'),
            ),
          ],
        ),
      ),
    );
    minCtrl.dispose();
    targetCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _recordCollectionDialog() async {
    final formKey = GlobalKey<FormState>();
    final donorCtrl = TextEditingController();
    String group = 'O+';
    String component = 'Whole Blood';
    final unitsCtrl = TextEditingController(text: '1');
    final bagCtrl = TextEditingController(
      text: 'BAG-${DateTime.now().millisecondsSinceEpoch % 100000}',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Record Hospital Collection'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: donorCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Donor Name / ID'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: group,
                  decoration: const InputDecoration(labelText: 'Blood Group'),
                  items: AppConfig.bloodGroups
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => group = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: component,
                  decoration: const InputDecoration(labelText: 'Component'),
                  items: AppConfig.bloodComponents
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => component = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: unitsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Units'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: bagCtrl,
                  decoration: const InputDecoration(labelText: 'Bag Reference'),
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
                  final donorId = int.tryParse(donorCtrl.text.trim());
                  await context.read<EBloodApi>().recordHospitalCollection({
                    if (donorId != null) 'donorId': donorId,
                    'donorName': donorCtrl.text.trim(),
                    'bloodGroup': group,
                    'component': component,
                    'units': int.tryParse(unitsCtrl.text.trim()) ?? 1,
                    'bagCode': bagCtrl.text.trim(),
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Record'),
            ),
          ],
        ),
      ),
    );
    donorCtrl.dispose();
    unitsCtrl.dispose();
    bagCtrl.dispose();
    if (ok == true && mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Collection Logged',
        message: 'Hospital collection recorded and added to processing.',
      );
      if (mounted) _load();
    }
  }

  Future<void> _issueToWardDialog() async {
    final formKey = GlobalKey<FormState>();
    final wardCtrl = TextEditingController(text: 'ICU / Emergency Ward');
    final patientCtrl = TextEditingController();
    String group = 'O+';
    final unitsCtrl = TextEditingController(text: '1');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Issue Blood to Patient / Ward'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: patientCtrl,
                  decoration: const InputDecoration(labelText: 'Patient Name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: wardCtrl,
                  decoration: const InputDecoration(labelText: 'Ward / Unit'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: group,
                  decoration: const InputDecoration(labelText: 'Blood Group'),
                  items: AppConfig.bloodGroups
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => group = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: unitsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Units'),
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
                  await context.read<EBloodApi>().createHospitalIssue({
                    'patientName': patientCtrl.text.trim(),
                    'ward': wardCtrl.text.trim(),
                    'bloodGroup': group,
                    'units': int.tryParse(unitsCtrl.text.trim()) ?? 1,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Issue Blood'),
            ),
          ],
        ),
      ),
    );
    wardCtrl.dispose();
    patientCtrl.dispose();
    unitsCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _createTransferDialog({AvailabilityItem? target}) async {
    final formKey = GlobalKey<FormState>();
    final targetCtrl = TextEditingController(
      text: target != null ? '${target.bloodBankId}' : '',
    );
    String group = target?.bloodGroup ?? 'O+';
    String component = target?.component ?? 'Whole Blood';
    final unitsCtrl = TextEditingController(text: '2');
    final noteCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(target != null
              ? 'Request Transfer from ${target.name}'
              : 'Request Inter-Facility Transfer'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: targetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Source Facility ID',
                  ),
                  validator: (v) =>
                      int.tryParse((v ?? '').trim()) == null ? 'Numeric ID' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: AppConfig.bloodGroups.contains(group)
                      ? group
                      : 'O+',
                  decoration: const InputDecoration(labelText: 'Blood Group'),
                  items: AppConfig.bloodGroups
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => group = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: unitsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Units'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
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
                  await context.read<EBloodApi>().createHospitalTransfer({
                    'targetFacilityId': int.parse(targetCtrl.text.trim()),
                    'bloodGroup': group,
                    'component': component,
                    'units': int.tryParse(unitsCtrl.text.trim()) ?? 2,
                    if (noteCtrl.text.trim().isNotEmpty)
                      'notes': noteCtrl.text.trim(),
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Send Request'),
            ),
          ],
        ),
      ),
    );
    targetCtrl.dispose();
    unitsCtrl.dispose();
    noteCtrl.dispose();
    if (ok == true && mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Transfer Requested',
        message: 'Inter-hospital/bank stock transfer queued.',
      );
      if (mounted) _load();
    }
  }

  Future<void> _addStaffDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    String role = 'TECHNICIAN';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add / Invite Hospital Staff'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Staff Email'),
                  validator: (v) => !(v ?? '').contains('@')
                      ? 'Valid email required'
                      : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Staff Role'),
                  items: const ['DOCTOR', 'NURSE', 'TECHNICIAN', 'COORDINATOR']
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => role = v);
                  },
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
                  await context.read<EBloodApi>().addHospitalStaff({
                    'name': nameCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                    'staffRole': role,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (_) {
                  try {
                    await context.read<EBloodApi>().inviteHospitalStaff({
                      'name': nameCtrl.text.trim(),
                      'email': emailCtrl.text.trim(),
                      'role': role,
                    });
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx)
                          .showSnackBar(SnackBar(content: Text('$e')));
                    }
                  }
                }
              },
              child: const Text('Save Staff'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    emailCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _addBranchDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Hospital Branch'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Branch Name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: addrCtrl,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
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
                await context.read<EBloodApi>().createHospitalBranch({
                  'name': nameCtrl.text.trim(),
                  'address': addrCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Create Branch'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    addrCtrl.dispose();
    phoneCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _acceptRequest(BloodRequestModel req) async {
    try {
      await context.read<EBloodApi>().acceptBloodRequest(req.id);
      _load();
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _rejectRequest(BloodRequestModel req) async {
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
      await context.read<EBloodApi>().rejectBloodRequest(req.id, reason);
      _load();
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _confirmDonation(int donationId) async {
    try {
      await context.read<EBloodApi>().confirmDonation(donationId);
      if (!mounted) return;
      await SuccessAnimationDialog.show(
        context,
        title: 'Donation Confirmed',
        message: 'Donation #$donationId verified and promo code issued.',
      );
      if (mounted) _load();
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _submitResult(Map<String, dynamic> d) async {
    final id = int.tryParse('${d['donation_id'] ?? d['id'] ?? ''}');
    if (id == null) return;
    final summaryCtrl = TextEditingController(text: 'Cleared for transfusion');
    bool abnormal = false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Submit Lab Result (#$id)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: summaryCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Summary'),
              ),
              SwitchListTile.adaptive(
                value: abnormal,
                title: const Text('Abnormal Flag'),
                onChanged: (v) => setDialogState(() => abnormal = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await context.read<EBloodApi>().submitDonationResult(
                        donationId: id,
                        summary: summaryCtrl.text.trim(),
                        abnormal: abnormal,
                      );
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
    summaryCtrl.dispose();
    if (saved == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final hospName = (_profile['name'] ??
            _profile['hospital_name'] ??
            'Hospital Command Center')
        .toString();

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.crimson,
          foregroundColor: Colors.white,
          title: Text(
            hospName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Donor Radar Map',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MapExplorerScreen()),
              ),
              icon: const Icon(Icons.radar_rounded),
            ),
            IconButton(
              tooltip: 'Hospital Profile',
              onPressed: _editHospitalProfileDialog,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Command'),
              Tab(text: 'Smart Match'),
              Tab(text: 'Stock & AI'),
              Tab(text: 'Clinical'),
              Tab(text: 'Network & Ops'),
            ],
          ),
        ),
        body: _loading
            ? const AppLoadingView(shimmer: true)
            : _error != null
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: ApiErrorCard(
                      title: 'Hospital Load Failed',
                      message: _error!,
                      onRetry: _load,
                    ),
                  )
                : TabBarView(
                    children: [
                      _buildCommandTab(),
                      _buildSmartMatchTab(),
                      _buildStockForecastTab(),
                      _buildClinicalTab(),
                      _buildNetworkOpsTab(),
                    ],
                  ),
      ),
    );
  }

  Widget _buildCommandTab() {
    final pendingCount = _requests.where((r) => r.status == 'PENDING').length;
    final fulfilled = _analytics['fulfilledRequests'] ??
        _analytics['completedDonations'] ??
        _donations.length;
    final avgResp =
        _analytics['avgResponseMinutes'] ?? _analytics['responseRate'] ?? '-';

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AnimatedStaggerEntrance(
            index: 0,
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final created = await SosRequestDialog.show(context);
                      if (created != null) _load();
                    },
                    icon: const Icon(Icons.emergency_rounded),
                    label: const Text('SOS Request'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DeliveriesScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.local_shipping_rounded),
                    label: const Text('Deliveries'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              MetricTile(
                label: 'Pending SOS',
                value: '$pendingCount',
                icon: Icons.warning_amber_rounded,
                accentColor: AppTheme.crimson,
              ),
              MetricTile(
                label: '30d Fulfilled',
                value: '$fulfilled',
                icon: Icons.check_circle_rounded,
                accentColor: AppTheme.success,
              ),
              MetricTile(
                label: 'Response KPI',
                value: '$avgResp',
                icon: Icons.speed_rounded,
                accentColor: AppTheme.info,
              ),
              MetricTile(
                label: 'Unread Alerts',
                value: '${_alerts.length}',
                icon: Icons.notifications_active_rounded,
                accentColor: AppTheme.warning,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SectionHeader(
            title: 'Hospital Requests & Emergency Broadcasts',
            actionLabel: 'All Requests',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BloodRequestsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          if (_requests.isEmpty)
            const EmptyStateWidget(
              icon: Icons.bloodtype_outlined,
              title: 'No Open Requests',
              subtitle: 'Tap SOS Request above to summon nearby donors.',
            )
          else
            ..._requests.take(12).toList().asMap().entries.map((entry) {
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
                          runSpacing: 6,
                          alignment: WrapAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _launchBroadcastDialog(r),
                              icon: const Icon(Icons.sensors_rounded, size: 16),
                              label: const Text('SOS Broadcast'),
                            ),
                            TextButton(
                              onPressed: () => _viewBroadcastStats(r.id),
                              child: const Text('Tracker'),
                            ),
                            if (r.status == 'PENDING') ...[
                              TextButton(
                                onPressed: () => _rejectRequest(r),
                                child: const Text(
                                  'Reject',
                                  style: TextStyle(color: AppTheme.danger),
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () => _acceptRequest(r),
                                child: const Text('Accept'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSmartMatchTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DashboardCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Smart Emergency Donor Matching',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _notifyAllMatchedDonors,
                    icon: const Icon(Icons.notifications_active_rounded,
                        size: 16),
                    label: const Text('Notify All'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _matchGroup,
                decoration: const InputDecoration(labelText: 'Blood Group'),
                items: AppConfig.bloodGroups
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _matchGroup = v);
                    _reloadSmartMatches();
                  }
                },
              ),
              if (_requests.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  initialValue: _selectedRequestForMatch,
                  decoration: const InputDecoration(
                    labelText: 'Match Against Specific Request (Optional)',
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('General Nearby Ranked Match'),
                    ),
                    ..._requests.map(
                      (r) => DropdownMenuItem<int?>(
                        value: r.id,
                        child: Text(
                          '#${r.id} • ${r.bloodGroup} (${r.patientName})',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (id) => _reloadSmartMatches(requestId: id),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_smartMatches.isNotEmpty)
          ..._smartMatches.asMap().entries.map((entry) {
            final m = entry.value;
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
                          BloodGroupBadge(bloodGroup: m.bloodGroup),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.fullName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  '${m.district ?? 'Nepal'} • ${m.distanceKm?.toStringAsFixed(1) ?? '-'} km • Score ${m.score.toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () =>
                                _inviteSmartDonor(m.userId, m.fullName),
                            child: const Text('Invite'),
                          ),
                        ],
                      ),
                      if (m.scoreBreakdown.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: m.scoreBreakdown.entries
                              .map(
                                (e) => Chip(
                                  label: Text(
                                    '${e.key}: ${e.value}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          })
        else if (_legacyDonors.isNotEmpty)
          ..._legacyDonors.asMap().entries.map((entry) {
            final d = entry.value;
            final uid = int.tryParse('${d['user_id'] ?? d['id'] ?? 0}') ?? 0;
            final name = (d['full_name'] ?? 'Donor').toString();
            return AnimatedStaggerEntrance(
              index: entry.key,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DashboardCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      BloodGroupBadge(
                        bloodGroup:
                            (d['blood_group'] ?? _matchGroup).toString(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${d['district'] ?? 'Nepal'} • ${d['distance_km'] ?? '-'} km',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => _inviteSmartDonor(uid, name),
                        child: const Text('Invite'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          })
        else
          AppEmptyView(
            icon: Icons.person_search_outlined,
            title: 'No Matching Donors Nearby',
            subtitle:
                'Expand radius on the Radar Map or launch an Emergency SOS Broadcast.',
            actionLabel: 'Open Radar Map',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MapExplorerScreen()),
            ),
          ),
      ],
    );
  }

  Widget _buildStockForecastTab() {
    final chartMap = <String, int>{for (final g in AppConfig.bloodGroups) g: 0};
    for (final row in _inventory) {
      final g = (row['bloodGroup'] ?? row['blood_group'] ?? '').toString();
      final u = int.tryParse('${row['units'] ?? row['available'] ?? 0}') ?? 0;
      if (chartMap.containsKey(g)) chartMap[g] = chartMap[g]! + u;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _updateInventoryDialog,
                icon: const Icon(Icons.add_box_rounded, size: 18),
                label: const Text('Update Stock'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _updateParDialog,
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: const Text('Par Thresholds'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_alerts.isNotEmpty) ...[
          const SectionHeader(title: 'Inventory Alerts'),
          const SizedBox(height: 8),
          ..._alerts.map((a) {
            final aid = int.tryParse('${a['id'] ?? 0}') ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: const EdgeInsets.all(12),
                borderColor: AppTheme.warning,
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: AppTheme.warning),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        (a['message'] ?? '${a['bloodGroup'] ?? ''} low stock')
                            .toString(),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await context
                            .read<EBloodApi>()
                            .markHospitalAlertRead(aid);
                        _load();
                      },
                      child: const Text('Dismiss'),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
        ],
        DashboardCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hospital Blood Inventory by Group',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              BloodInventoryChart(groupUnits: chartMap),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: SectionHeader(title: 'AI Blood Demand Prediction'),
            ),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7d')),
                ButtonSegment(value: 14, label: Text('14d')),
                ButtonSegment(value: 30, label: Text('30d')),
              ],
              selected: {_forecastDays},
              onSelectionChanged: (s) => _reloadForecast(s.first),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DashboardCard(
          padding: const EdgeInsets.all(14),
          child: _forecasts.isEmpty
              ? const Text(
                  'Forecast model awaits sufficient hospital utilization history.',
                  style: TextStyle(color: AppTheme.muted, fontSize: 13),
                )
              : ForecastComparisonChart(forecasts: _forecasts),
        ),
        if (_parLevels.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionHeader(title: 'Configured Par Minimums'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _parLevels
                .map(
                  (p) => Chip(
                    label: Text(
                      '${p['bloodGroup'] ?? p['blood_group']}: min ${p['minUnits'] ?? p['min_units'] ?? 0} / target ${p['targetUnits'] ?? 0}',
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildClinicalTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _recordCollectionDialog,
                icon: const Icon(Icons.bloodtype_rounded, size: 18),
                label: const Text('Log Collection'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _issueToWardDialog,
                icon: const Icon(Icons.local_hospital_rounded, size: 18),
                label: const Text('Issue to Ward'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Scheduled Donor Appointments (${_appointments.length})',
        ),
        const SizedBox(height: 8),
        if (_appointments.isEmpty)
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Text(
              'No donor appointments queued.',
              style: TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
          )
        else
          ..._appointments.map((a) {
            final aid = int.tryParse('${a['id'] ?? a['appointment_id'] ?? 0}') ?? 0;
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
                            (a['donorName'] ?? a['donor_name'] ?? 'Donor #$aid')
                                .toString(),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        StatusBadge(
                          status: (a['status'] ?? 'SCHEDULED').toString(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${a['scheduledAt'] ?? a['date'] ?? ''} • ${a['notes'] ?? ''}',
                      style:
                          const TextStyle(fontSize: 12, color: AppTheme.muted),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['CONFIRM', 'COMPLETE', 'NO_SHOW', 'CANCEL']
                          .map(
                            (st) => OutlinedButton(
                              onPressed: () async {
                                await context
                                    .read<EBloodApi>()
                                    .updateHospitalAppointmentStatus(aid, st);
                                _load();
                              },
                              child: Text(st, style: const TextStyle(fontSize: 11)),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        SectionHeader(title: 'Ward Issues (${_issues.length})'),
        const SizedBox(height: 8),
        if (_issues.isEmpty)
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Text(
              'Record ward/patient transfusions using "Issue to Ward".',
              style: TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
          )
        else
          ..._issues.map(
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: BloodGroupBadge(
                    bloodGroup:
                        (i['bloodGroup'] ?? i['blood_group'] ?? 'O+').toString(),
                  ),
                  title: Text(
                    (i['patientName'] ?? 'Patient').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${i['ward'] ?? 'Ward'} • ${i['units'] ?? 1} unit(s)',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        SectionHeader(title: 'Donation Records (${_donations.length})'),
        const SizedBox(height: 8),
        ..._donations.map((d) {
          final id = int.tryParse('${d['donation_id'] ?? d['id'] ?? ''}') ?? 0;
          final status = (d['status'] ?? 'SCHEDULED').toString();
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DashboardCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      BloodGroupBadge(
                        bloodGroup:
                            (d['blood_group'] ?? d['bloodGroup'] ?? 'O+')
                                .toString(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (d['donor_name'] ??
                                      d['donorName'] ??
                                      'Donor #$id')
                                  .toString(),
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${d['component'] ?? 'Whole Blood'} • ${d['units'] ?? 1} unit(s)',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(status: status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => _submitResult(d),
                        child: const Text('Lab Result'),
                      ),
                      if (status != 'COMPLETED') ...[
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => _confirmDonation(id),
                          child: const Text('Confirm'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
        if (_camps.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionHeader(title: 'Co-Hosted Hospital Camps'),
          const SizedBox(height: 8),
          ..._camps.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  title: Text(
                    c.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${c.venue ?? ''} • ${c.date ?? ''}'),
                  trailing: IconButton(
                    tooltip: 'Copy Camp PDF Report URL',
                    icon: const Icon(Icons.picture_as_pdf_rounded,
                        color: AppTheme.crimson),
                    onPressed: () async {
                      final url =
                          context.read<EBloodApi>().campReportPdfUrl(c.id);
                      await Clipboard.setData(ClipboardData(text: url));
                      _snack('Camp PDF report URL copied.');
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNetworkOpsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Connected Regional Network Stock (${_networkStock.length})',
        ),
        const SizedBox(height: 8),
        if (_networkStock.isEmpty)
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Text(
              'No nearby surplus facilities reported.',
              style: TextStyle(color: AppTheme.muted),
            ),
          )
        else
          ..._networkStock.take(8).map(
                (n) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DashboardCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        BloodGroupBadge(bloodGroup: n.bloodGroup ?? 'O+'),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                n.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                              Text(
                                '${n.availableUnits} units • ${n.distanceKm?.toStringAsFixed(1) ?? '-'} km',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => _createTransferDialog(target: n),
                          child: const Text('Request Transfer'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Inter-Hospital Transfers (${_transfers.length})',
          actionLabel: 'New Transfer',
          onAction: _createTransferDialog,
        ),
        const SizedBox(height: 8),
        if (_transfers.isEmpty)
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Text(
              'No active stock transfers.',
              style: TextStyle(color: AppTheme.muted),
            ),
          )
        else
          ..._transfers.map((t) {
            final tid = int.tryParse('${t['id'] ?? 0}') ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        BloodGroupBadge(
                          bloodGroup: (t['bloodGroup'] ?? 'O+').toString(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Transfer #$tid • ${t['units'] ?? 1} units',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        StatusBadge(
                          status: (t['status'] ?? 'PENDING').toString(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        'APPROVE',
                        'DISPATCH',
                        'RECEIVE',
                        'REJECT',
                        'CANCEL',
                      ]
                          .map(
                            (act) => OutlinedButton(
                              onPressed: () async {
                                await context
                                    .read<EBloodApi>()
                                    .updateHospitalTransfer(tid, act);
                                _load();
                              },
                              child: Text(act,
                                  style: const TextStyle(fontSize: 11)),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Staff Roster (${_staff.length})',
          actionLabel: 'Add Staff',
          onAction: _addStaffDialog,
        ),
        const SizedBox(height: 8),
        ..._staff.map((s) {
          final sid = int.tryParse('${s['id'] ?? 0}') ?? 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DashboardCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.crimsonLight,
                  child: Icon(Icons.medical_services_rounded,
                      color: AppTheme.crimson, size: 18),
                ),
                title: Text(
                  (s['name'] ?? s['fullName'] ?? 'Staff #$sid').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${s['staffRole'] ?? s['role'] ?? 'STAFF'} • ${s['email'] ?? ''}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppTheme.danger),
                  onPressed: () async {
                    await context.read<EBloodApi>().deleteHospitalStaff(sid);
                    _load();
                  },
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Hospital Branches (${_branches.length})',
          actionLabel: 'Add Branch',
          onAction: _addBranchDialog,
        ),
        const SizedBox(height: 8),
        ..._branches.map((b) {
          final bid = int.tryParse('${b['id'] ?? 0}') ?? 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DashboardCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.apartment_rounded,
                    color: AppTheme.crimson),
                title: Text(
                  (b['name'] ?? 'Branch #$bid').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${b['address'] ?? ''} • ${b['phone'] ?? ''}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppTheme.danger),
                  onPressed: () async {
                    await context.read<EBloodApi>().deleteHospitalBranch(bid);
                    _load();
                  },
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Compliance Reports & Audit Trail (${_auditLogs.length})',
          actionLabel: 'Copy CSV Link',
          onAction: () async {
            final url =
                context.read<EBloodApi>().hospitalReportCsvUrl('inventory');
            await Clipboard.setData(ClipboardData(text: url));
            _snack('Hospital inventory CSV report URL copied.');
          },
        ),
        const SizedBox(height: 8),
        ..._auditLogs.take(10).map(
              (log) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: DashboardCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.history_rounded,
                        color: AppTheme.crimson),
                    title: Text(
                      (log['action'] ?? 'Event').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${log['createdAt'] ?? log['created_at'] ?? ''}',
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
