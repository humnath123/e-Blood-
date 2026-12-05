import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../models/app_models.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../map/map_explorer_screen.dart';
import '../requests/blood_requests_screen.dart';
import '../transport/deliveries_screen.dart';

class BloodBankDashboardScreen extends StatefulWidget {
  const BloodBankDashboardScreen({super.key});

  @override
  State<BloodBankDashboardScreen> createState() =>
      _BloodBankDashboardScreenState();
}

class _BloodBankDashboardScreenState extends State<BloodBankDashboardScreen> {
  Map<String, dynamic> _profile = const {};
  List<Map<String, dynamic>> _groups = const [];
  List<Map<String, dynamic>> _lowStock = const [];
  List<Map<String, dynamic>> _expiring = const [];
  List<Map<String, dynamic>> _units = const [];
  List<Map<String, dynamic>> _components = const [];
  List<Map<String, dynamic>> _coldChain = const [];
  List<Map<String, dynamic>> _crossmatches = const [];
  List<Map<String, dynamic>> _reservations = const [];
  List<Map<String, dynamic>> _issues = const [];
  List<Map<String, dynamic>> _supplyRequests = const [];
  List<Map<String, dynamic>> _transfers = const [];
  List<AvailabilityItem> _networkStock = const [];
  List<Map<String, dynamic>> _donors = const [];
  List<Map<String, dynamic>> _donations = const [];
  List<CampEventModel> _camps = const [];
  List<Map<String, dynamic>> _auditTrail = const [];
  List<DemandForecastModel> _forecasts = const [];
  List<BloodRequestModel> _pendingRequests = const [];

  String? _unitStatusFilter;
  String? _unitGroupFilter;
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
    try {
      final results = await Future.wait([
        api.getBloodBankProfile().catchError((_) => <String, dynamic>{}),
        api.getInventoryGroups().catchError((_) => <Map<String, dynamic>>[]),
        api.getLowStockAlerts().catchError((_) => <Map<String, dynamic>>[]),
        api.getExpiryAlerts().catchError((_) => <Map<String, dynamic>>[]),
        api
            .getExpiringBloodUnits(days: 7)
            .catchError((_) => <Map<String, dynamic>>[]),
        api
            .getBloodBankUnits(
              status: _unitStatusFilter,
              bloodGroup: _unitGroupFilter,
            )
            .catchError((_) => <Map<String, dynamic>>[]),
        api
            .getBloodBankComponentInventory()
            .catchError((_) => <Map<String, dynamic>>[]),
        api.getColdChainLogs().catchError((_) => <Map<String, dynamic>>[]),
        api.getCrossmatches().catchError((_) => <Map<String, dynamic>>[]),
        api.getReservations().catchError((_) => <Map<String, dynamic>>[]),
        api.getBloodBankIssues().catchError((_) => <Map<String, dynamic>>[]),
        api
            .getBloodBankSupplyRequests()
            .catchError((_) => <Map<String, dynamic>>[]),
        api.getBloodBankTransfers().catchError((_) => <Map<String, dynamic>>[]),
        api.searchNetworkStock().catchError((_) => <AvailabilityItem>[]),
        api.getBloodBankDonors().catchError((_) => <Map<String, dynamic>>[]),
        api.getStaffDonations().catchError((_) => <Map<String, dynamic>>[]),
        api.getBloodBankCamps().catchError((_) => <CampEventModel>[]),
        api.getBloodBankAuditTrail().catchError((_) => <Map<String, dynamic>>[]),
        api
            .getBloodBankForecast(horizonDays: _forecastDays)
            .catchError((_) => <DemandForecastModel>[]),
        api
            .getBloodRequests(status: 'PENDING')
            .catchError((_) => <BloodRequestModel>[]),
      ]);

      final expLegacy = results[3] as List<Map<String, dynamic>>;
      final expUnits = results[4] as List<Map<String, dynamic>>;

      if (mounted) {
        setState(() {
          _profile = results[0] as Map<String, dynamic>;
          _groups = results[1] as List<Map<String, dynamic>>;
          _lowStock = results[2] as List<Map<String, dynamic>>;
          _expiring = expUnits.isNotEmpty ? expUnits : expLegacy;
          _units = results[5] as List<Map<String, dynamic>>;
          _components = results[6] as List<Map<String, dynamic>>;
          _coldChain = results[7] as List<Map<String, dynamic>>;
          _crossmatches = results[8] as List<Map<String, dynamic>>;
          _reservations = results[9] as List<Map<String, dynamic>>;
          _issues = results[10] as List<Map<String, dynamic>>;
          _supplyRequests = results[11] as List<Map<String, dynamic>>;
          _transfers = results[12] as List<Map<String, dynamic>>;
          _networkStock = results[13] as List<AvailabilityItem>;
          _donors = results[14] as List<Map<String, dynamic>>;
          _donations = results[15] as List<Map<String, dynamic>>;
          _camps = results[16] as List<CampEventModel>;
          _auditTrail = results[17] as List<Map<String, dynamic>>;
          _forecasts = results[18] as List<DemandForecastModel>;
          _pendingRequests = results[19] as List<BloodRequestModel>;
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

  Future<void> _reloadForecast(int days) async {
    setState(() => _forecastDays = days);
    try {
      final list = await context
          .read<EBloodApi>()
          .getBloodBankForecast(horizonDays: days);
      if (mounted) setState(() => _forecasts = list);
    } catch (_) {}
  }

  Future<void> _editProfileDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(
      text: (_profile['name'] ?? _profile['blood_bank_name'] ?? '').toString(),
    );
    final phoneCtrl = TextEditingController(
      text: (_profile['phone'] ?? '').toString(),
    );
    final hrsCtrl = TextEditingController(
      text: (_profile['operatingHours'] ?? '24/7 Emergency').toString(),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Blood Bank Profile'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Blood Bank Name'),
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Hotline Phone'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: hrsCtrl,
                decoration: const InputDecoration(labelText: 'Operating Hours'),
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
                await context.read<EBloodApi>().updateBloodBankProfile({
                  'name': nameCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'operatingHours': hrsCtrl.text.trim(),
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
    hrsCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _recordUnitDialog() async {
    final formKey = GlobalKey<FormState>();
    String group = 'O+';
    String component = 'WHOLE_BLOOD';
    final bagVolCtrl = TextEditingController(text: '450');
    final fridgeCtrl = TextEditingController(text: 'FRIDGE-A1');
    final expiryCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd')
          .format(DateTime.now().add(const Duration(days: 35))),
    );

    Map<String, dynamic>? createdUnit;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Collect & Label Blood Unit'),
          content: SingleChildScrollView(
            child: Form(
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
                    items: const ['WHOLE_BLOOD', 'RBC', 'PLATELETS', 'PLASMA']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => component = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: bagVolCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Volume (mL)'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: fridgeCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Storage Unit / Fridge'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: expiryCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Expiry (YYYY-MM-DD)'),
                    validator: (v) =>
                        DateTime.tryParse((v ?? '').trim()) == null
                            ? 'Invalid date'
                            : null,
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
                  final res =
                      await context.read<EBloodApi>().createBloodBankUnit({
                    'bloodGroup': group,
                    'component': component,
                    'volumeMl': int.tryParse(bagVolCtrl.text.trim()) ?? 450,
                    'storageLocation': fridgeCtrl.text.trim(),
                    'expiryDate': expiryCtrl.text.trim(),
                  });
                  createdUnit = (res['data'] is Map)
                      ? Map<String, dynamic>.from(res['data'] as Map)
                      : res;
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Create Unit & QR'),
            ),
          ],
        ),
      ),
    );
    bagVolCtrl.dispose();
    fridgeCtrl.dispose();
    expiryCtrl.dispose();

    if (ok == true && mounted) {
      if (createdUnit != null) {
        final code = (createdUnit!['unitCode'] ??
                createdUnit!['barcode'] ??
                createdUnit!['qrPayload'] ??
                'EB-UNIT')
            .toString();
        await _showUnitQrDialog(code, createdUnit!);
      }
      _load();
    }
  }

  Future<void> _showUnitQrDialog(String code, Map<String, dynamic> unit) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Unit Label: $code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomQrMatrixWidget(
              payload: (unit['qrPayload'] ?? code).toString(),
              size: 160,
            ),
            const SizedBox(height: 12),
            Text(
              '${unit['bloodGroup'] ?? ''} • ${unit['component'] ?? ''} • ${unit['status'] ?? 'QUARANTINED'}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: code));
                _snack('Unit barcode $code copied.');
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy Barcode'),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _scanUnitDialog() async {
    final codeCtrl = TextEditingController();
    Map<String, dynamic>? found;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Scan / Lookup Blood Unit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Barcode / Unit Code',
                  hintText: 'EB-UNIT-...',
                ),
              ),
              if (found != null) ...[
                const SizedBox(height: 12),
                DashboardCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${found!['unitCode'] ?? found!['barcode'] ?? ''} • ${found!['bloodGroup'] ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        'Component: ${found!['component'] ?? ''} • Status: ${found!['status'] ?? ''}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: () async {
                final c = codeCtrl.text.trim();
                if (c.isEmpty) return;
                try {
                  final res =
                      await context.read<EBloodApi>().scanBloodBankUnit(c);
                  setModalState(() => found = res);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Scan Lookup'),
            ),
          ],
        ),
      ),
    );
    codeCtrl.dispose();
  }

  Future<void> _logColdChainDialog() async {
    final formKey = GlobalKey<FormState>();
    final unitCtrl = TextEditingController(text: 'FRIDGE-A1');
    final tempCtrl = TextEditingController(text: '4.2');
    final noteCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Cold-Chain Temperature'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: unitCtrl,
                decoration: const InputDecoration(labelText: 'Storage Unit'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: tempCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration:
                    const InputDecoration(labelText: 'Temperature (°C)'),
                validator: (v) => double.tryParse((v ?? '').trim()) == null
                    ? 'Enter valid °C'
                    : null,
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
                await context.read<EBloodApi>().logColdChainTemp({
                  'storageUnit': unitCtrl.text.trim(),
                  'temperatureC': double.parse(tempCtrl.text.trim()),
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
            child: const Text('Log Reading'),
          ),
        ],
      ),
    );
    unitCtrl.dispose();
    tempCtrl.dispose();
    noteCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _createCrossmatchDialog() async {
    final formKey = GlobalKey<FormState>();
    final unitIdCtrl = TextEditingController();
    final patientCtrl = TextEditingController();
    String method = 'IMMEDIATE_SPIN';
    String result = 'COMPATIBLE';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Record Lab Crossmatch'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: unitIdCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Blood Unit ID'),
                  validator: (v) =>
                      int.tryParse((v ?? '').trim()) == null ? 'Numeric ID' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: patientCtrl,
                  decoration: const InputDecoration(labelText: 'Patient Name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(labelText: 'Method'),
                  items: const ['IMMEDIATE_SPIN', 'AHG', 'GEL']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => method = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: result,
                  decoration: const InputDecoration(labelText: 'Result'),
                  items: const ['COMPATIBLE', 'INCOMPATIBLE', 'INCONCLUSIVE']
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => result = v);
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
                  await context.read<EBloodApi>().createCrossmatch({
                    'unitId': int.parse(unitIdCtrl.text.trim()),
                    'patientName': patientCtrl.text.trim(),
                    'method': method,
                    'result': result,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Save Result'),
            ),
          ],
        ),
      ),
    );
    unitIdCtrl.dispose();
    patientCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _dispatchIssueDialog() async {
    final formKey = GlobalKey<FormState>();
    final recipientCtrl = TextEditingController();
    final unitsCtrl = TextEditingController(text: '1');
    String group = 'O+';
    String mode = 'COURIER';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Dispatch Blood Units'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: recipientCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Recipient Hospital / Patient',
                  ),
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
                TextFormField(
                  controller: unitsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Units'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: mode,
                  decoration:
                      const InputDecoration(labelText: 'Dispatch Method'),
                  items: const ['COURIER', 'AMBULANCE', 'PICKUP']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => mode = v);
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
                  await context.read<EBloodApi>().createBloodBankIssue({
                    'recipientName': recipientCtrl.text.trim(),
                    'bloodGroup': group,
                    'units': int.tryParse(unitsCtrl.text.trim()) ?? 1,
                    'dispatchMode': mode,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Dispatch'),
            ),
          ],
        ),
      ),
    );
    recipientCtrl.dispose();
    unitsCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _confirmDonation(int donationId) async {
    try {
      await context.read<EBloodApi>().confirmDonation(donationId);
      if (!mounted) return;
      await SuccessAnimationDialog.show(
        context,
        title: 'Donation Confirmed',
        message: 'Donor points, promo code & eligibility updated.',
      );
      if (mounted) _load();
    } catch (e) {
      _snack('$e');
    }
  }

  Future<void> _submitDonationResult(Map<String, dynamic> d) async {
    final id = int.tryParse('${d['donation_id'] ?? d['id'] ?? ''}');
    if (id == null) return;
    final summaryCtrl = TextEditingController(text: 'Normal & safe');
    bool abnormal = false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Lab Screening (#$id)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: summaryCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Result Summary'),
              ),
              SwitchListTile.adaptive(
                value: abnormal,
                title: const Text('Flag Abnormal'),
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

  Future<void> _issueCertificate(Map<String, dynamic> d) async {
    final donationId = int.tryParse('${d['donation_id'] ?? d['id'] ?? ''}');
    final donorId = int.tryParse('${d['user_id'] ?? d['donor_id'] ?? ''}');
    if (donationId == null || donorId == null) {
      _snack('Donor ID missing.');
      return;
    }
    try {
      await context.read<EBloodApi>().generateCertificate(
            donationId: donationId,
            donorId: donorId,
          );
      if (!mounted) return;
      await SuccessAnimationDialog.show(
        context,
        title: 'Certificate Generated',
        message: 'Tamper-proof QR certificate issued to donor.',
      );
    } catch (e) {
      _snack('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bankName = (_profile['name'] ??
            _profile['blood_bank_name'] ??
            'Blood Bank Inventory Hub')
        .toString();

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.crimson,
          foregroundColor: Colors.white,
          title: Text(
            bankName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Scan Unit Barcode',
              onPressed: _scanUnitDialog,
              icon: const Icon(Icons.qr_code_scanner_rounded),
            ),
            IconButton(
              tooltip: 'Donor Radar Map',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MapExplorerScreen()),
              ),
              icon: const Icon(Icons.radar_rounded),
            ),
            IconButton(
              tooltip: 'Edit Bank Profile',
              onPressed: _editProfileDialog,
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
              Tab(text: 'Overview & AI'),
              Tab(text: 'Units & Scan'),
              Tab(text: 'Cold-Chain & Lab'),
              Tab(text: 'Dispatch & Net'),
              Tab(text: 'Donors & Audit'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppTheme.crimson,
          foregroundColor: Colors.white,
          onPressed: _recordUnitDialog,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Unit'),
        ),
        body: _loading
            ? const AppLoadingView(shimmer: true)
            : _error != null
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: ApiErrorCard(
                      title: 'Blood Bank Load Failed',
                      message: _error!,
                      onRetry: _load,
                    ),
                  )
                : TabBarView(
                    children: [
                      _buildOverviewForecastTab(),
                      _buildUnitsScanTab(),
                      _buildComponentsColdChainTab(),
                      _buildDispatchNetworkTab(),
                      _buildDonorsAuditTab(),
                    ],
                  ),
      ),
    );
  }

  Widget _buildOverviewForecastTab() {
    final chartMap = <String, int>{for (final g in AppConfig.bloodGroups) g: 0};
    for (final row in _groups) {
      final g = (row['blood_group'] ?? row['bloodGroup'] ?? '').toString();
      final total = int.tryParse(
              '${row['total_available'] ?? row['available'] ?? row['units'] ?? 0}') ??
          0;
      if (chartMap.containsKey(g)) chartMap[g] = total;
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          AnimatedStaggerEntrance(
            index: 0,
            child: GridView.count(
              crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: [
                MetricTile(
                  label: 'Low Stock Groups',
                  value: '${_lowStock.length}',
                  icon: Icons.warning_rounded,
                  accentColor: AppTheme.danger,
                ),
                MetricTile(
                  label: 'Expiring <= 7d',
                  value: '${_expiring.length}',
                  icon: Icons.hourglass_bottom_rounded,
                  accentColor: AppTheme.warning,
                ),
                MetricTile(
                  label: 'Tracked Units',
                  value: '${_units.length}',
                  icon: Icons.qr_code_2_rounded,
                  accentColor: AppTheme.info,
                ),
                MetricTile(
                  label: 'Pending SOS',
                  value: '${_pendingRequests.length}',
                  icon: Icons.emergency_rounded,
                  accentColor: AppTheme.crimson,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const BloodRequestsScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DashboardCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Shelf Inventory by Blood Group',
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
                child: SectionHeader(title: 'AI Shortage Forecast'),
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
          const SizedBox(height: 8),
          DashboardCard(
            padding: const EdgeInsets.all(14),
            child: _forecasts.isEmpty
                ? const Text(
                    'Collect more units and fulfill requests to unlock regional AI demand predictions.',
                    style: TextStyle(color: AppTheme.muted, fontSize: 13),
                  )
                : ForecastComparisonChart(forecasts: _forecasts),
          ),
        ],
      ),
    );
  }

  Widget _buildUnitsScanTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: _scanUnitDialog,
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan Barcode'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final res =
                    await context.read<EBloodApi>().expireOverdueUnits();
                _snack(
                  'Overdue sweep complete: ${res['expiredCount'] ?? 0} units expired.',
                );
                _load();
              },
              icon: const Icon(Icons.auto_delete_outlined, size: 18),
              label: const Text('Sweep Overdue'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              null,
              'QUARANTINED',
              'TESTING',
              'AVAILABLE',
              'RESERVED',
              'CROSSMATCHED',
              'ISSUED',
            ].map((st) {
              final selected = _unitStatusFilter == st;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(st ?? 'ALL'),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => _unitStatusFilter = st);
                    _load();
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              null,
              ...AppConfig.bloodGroups,
            ].map((grp) {
              final selected = _unitGroupFilter == grp;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(grp ?? 'All Groups'),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => _unitGroupFilter = grp);
                    _load();
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (_units.isEmpty)
          const EmptyStateWidget(
            icon: Icons.inventory_2_outlined,
            title: 'No Units Found',
            subtitle:
                'Tap "+ New Unit" to log a blood collection and generate a QR label.',
          )
        else
          ..._units.asMap().entries.map((entry) {
            final u = entry.value;
            final uid = int.tryParse('${u['id'] ?? 0}') ?? 0;
            final code =
                (u['unitCode'] ?? u['barcode'] ?? 'UNIT-$uid').toString();
            final status = (u['status'] ?? 'QUARANTINED').toString();
            final nextStates = switch (status) {
              'QUARANTINED' => ['TESTING'],
              'TESTING' => ['AVAILABLE'],
              'AVAILABLE' => ['RESERVED', 'CROSSMATCHED'],
              'RESERVED' => ['CROSSMATCHED', 'ISSUED'],
              'CROSSMATCHED' => ['ISSUED'],
              _ => const <String>[],
            };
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
                          BloodGroupBadge(
                            bloodGroup:
                                (u['bloodGroup'] ?? u['blood_group'] ?? 'O+')
                                    .toString(),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$code • ${u['component'] ?? 'WHOLE_BLOOD'}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  'Exp: ${(u['expiryDate'] ?? u['expiry_date'] ?? '-').toString().split('T').first}',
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
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _showUnitQrDialog(code, u),
                            icon: const Icon(Icons.qr_code_rounded, size: 15),
                            label: const Text('QR'),
                          ),
                          ...nextStates.map(
                            (ns) => ElevatedButton(
                              onPressed: () async {
                                await context
                                    .read<EBloodApi>()
                                    .updateBloodUnitStatus(uid, ns);
                                _load();
                              },
                              child: Text('Move -> $ns'),
                            ),
                          ),
                          if (status != 'DISCARDED' && status != 'ISSUED')
                            TextButton(
                              onPressed: () async {
                                await context
                                    .read<EBloodApi>()
                                    .discardBloodUnit(uid, 'Safety discard');
                                _load();
                              },
                              child: const Text(
                                'Discard',
                                style: TextStyle(color: AppTheme.danger),
                              ),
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

  Widget _buildComponentsColdChainTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        const SectionHeader(title: 'Component Inventory Breakdown'),
        const SizedBox(height: 8),
        if (_components.isEmpty)
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Text(
              'Component breakdown populates as units are logged.',
              style: TextStyle(color: AppTheme.muted),
            ),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _components
                .map(
                  (c) => SizedBox(
                    width: 160,
                    child: MetricTile(
                      label: (c['component'] ?? 'WHOLE_BLOOD').toString(),
                      value: '${c['available'] ?? c['units'] ?? 0}',
                      icon: Icons.science_rounded,
                      accentColor: AppTheme.crimson,
                      subtitle: c['bloodGroup']?.toString(),
                    ),
                  ),
                )
                .toList(),
          ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Cold-Chain Temperature Logs (${_coldChain.length})',
          actionLabel: 'Log Temp',
          onAction: _logColdChainDialog,
        ),
        const SizedBox(height: 8),
        if (_coldChain.isEmpty)
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Text(
              'No cold-chain readings yet. Optimal red cell range: 2°C – 6°C.',
              style: TextStyle(color: AppTheme.muted),
            ),
          )
        else
          ..._coldChain.map((c) {
            final temp = double.tryParse('${c['temperatureC'] ?? c['temp'] ?? 4}') ?? 4;
            final breach = c['breach'] == true || temp < 1.5 || temp > 6.5;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: EdgeInsets.zero,
                borderColor: breach ? AppTheme.danger : null,
                child: ListTile(
                  leading: Icon(
                    Icons.thermostat_rounded,
                    color: breach ? AppTheme.danger : AppTheme.success,
                  ),
                  title: Text(
                    '${c['storageUnit'] ?? 'Fridge'} • ${temp.toStringAsFixed(1)} °C',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${c['notes'] ?? 'Routine check'} • ${c['recordedAt'] ?? ''}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: StatusBadge(status: breach ? 'BREACH' : 'NORMAL'),
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Crossmatch Records (${_crossmatches.length})',
          actionLabel: 'New Crossmatch',
          onAction: _createCrossmatchDialog,
        ),
        const SizedBox(height: 8),
        ..._crossmatches.map(
          (cm) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DashboardCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.biotech_rounded,
                    color: AppTheme.crimson),
                title: Text(
                  'Unit #${cm['unitId'] ?? ''} -> ${cm['patientName'] ?? 'Patient'}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Method: ${cm['method'] ?? 'AHG'}'),
                trailing: StatusBadge(
                  status: (cm['result'] ?? 'COMPATIBLE').toString(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDispatchNetworkTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _dispatchIssueDialog,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Dispatch Blood'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DeliveriesScreen()),
                ),
                icon: const Icon(Icons.local_shipping_rounded, size: 18),
                label: const Text('Live Fleet'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Hospital Supply Requests (${_supplyRequests.length})',
        ),
        const SizedBox(height: 8),
        if (_supplyRequests.isEmpty)
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Text(
              'Incoming hospital bulk blood supply requests appear here.',
              style: TextStyle(color: AppTheme.muted),
            ),
          )
        else
          ..._supplyRequests.map((sr) {
            final srid = int.tryParse('${sr['id'] ?? 0}') ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    BloodGroupBadge(
                      bloodGroup: (sr['bloodGroup'] ?? 'O+').toString(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (sr['hospitalName'] ?? 'Hospital').toString(),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${sr['units'] ?? 1} unit(s) • ${sr['status'] ?? 'PENDING'}',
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
                        await context
                            .read<EBloodApi>()
                            .fulfillSupplyRequest(srid, {'status': 'FULFILLED'});
                        _load();
                      },
                      child: const Text('Fulfill'),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        SectionHeader(title: 'Reservations (${_reservations.length})'),
        const SizedBox(height: 8),
        ..._reservations.map((r) {
          final rid = int.tryParse('${r['id'] ?? 0}') ?? 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DashboardCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Reservation #$rid • ${r['bloodGroup'] ?? ''} (${r['units'] ?? 1}u)',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await context
                          .read<EBloodApi>()
                          .updateReservation(rid, 'RELEASE');
                      _load();
                    },
                    child: const Text('Release'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      await context
                          .read<EBloodApi>()
                          .updateReservation(rid, 'CONVERT_ISSUE');
                      _load();
                    },
                    child: const Text('Issue'),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        SectionHeader(title: 'Recent Dispatches (${_issues.length})'),
        const SizedBox(height: 8),
        ..._issues.map(
          (i) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DashboardCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: BloodGroupBadge(
                  bloodGroup: (i['bloodGroup'] ?? 'O+').toString(),
                ),
                title: Text(
                  (i['recipientName'] ?? 'Recipient').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${i['units'] ?? 1} units • ${i['dispatchMode'] ?? 'COURIER'}',
                ),
                trailing: StatusBadge(
                  status: (i['status'] ?? 'ISSUED').toString(),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Inter-Bank Network Stock & Transfers (${_transfers.length})',
        ),
        const SizedBox(height: 8),
        ..._networkStock.take(6).map(
              (n) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DashboardCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: BloodGroupBadge(bloodGroup: n.bloodGroup ?? 'O+'),
                    title: Text(
                      n.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${n.availableUnits} units available'),
                  ),
                ),
              ),
            ),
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
                      Expanded(
                        child: Text(
                          'Transfer #$tid • ${t['bloodGroup'] ?? ''} (${t['units'] ?? 1}u)',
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
                    children: ['APPROVE', 'DISPATCH', 'RECEIVE']
                        .map(
                          (act) => OutlinedButton(
                            onPressed: () async {
                              await context
                                  .read<EBloodApi>()
                                  .updateBloodBankTransfer(tid, act);
                              _load();
                            },
                            child:
                                Text(act, style: const TextStyle(fontSize: 11)),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDonorsAuditTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        SectionHeader(title: 'Registered Donors & Screening (${_donors.length})'),
        const SizedBox(height: 8),
        ..._donors.take(15).map((d) {
          final uid = int.tryParse('${d['userId'] ?? d['id'] ?? 0}') ?? 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DashboardCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  BloodGroupBadge(
                    bloodGroup:
                        (d['bloodGroup'] ?? d['blood_group'] ?? 'O+')
                            .toString(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (d['fullName'] ?? d['full_name'] ?? 'Donor')
                              .toString(),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Screening: ${d['screeningStatus'] ?? 'PENDING'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (val) async {
                      await context.read<EBloodApi>().updateDonorScreening(
                            uid,
                            val,
                            'Updated by Blood Bank staff',
                          );
                      _load();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'CLEARED', child: Text('Clear Donor')),
                      PopupMenuItem(value: 'DEFERRED', child: Text('Defer')),
                      PopupMenuItem(value: 'PENDING', child: Text('Reset Pending')),
                    ],
                    child: StatusBadge(
                      status: (d['screeningStatus'] ?? 'PENDING').toString(),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        SectionHeader(title: 'Donor Visits & Lab Queue (${_donations.length})'),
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
                        bloodGroup: (d['blood_group'] ?? 'O+').toString(),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          (d['donor_name'] ?? 'Donor #$id').toString(),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      StatusBadge(status: status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (status != 'COMPLETED')
                        ElevatedButton(
                          onPressed: () => _confirmDonation(id),
                          child: const Text('Confirm'),
                        ),
                      OutlinedButton(
                        onPressed: () => _submitDonationResult(d),
                        child: const Text('Lab Result'),
                      ),
                      TextButton(
                        onPressed: () => _issueCertificate(d),
                        child: const Text('Issue Cert'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Compliance Audit Trail (${_auditTrail.length})',
          actionLabel: 'Copy CSV Link',
          onAction: () async {
            final url = context.read<EBloodApi>().bloodBankAuditCsvUrl();
            await Clipboard.setData(ClipboardData(text: url));
            _snack('Blood bank audit trail CSV URL copied.');
          },
        ),
        const SizedBox(height: 8),
        if (_camps.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            children: _camps
                .map((c) => Chip(label: Text('${c.title} (${c.status})')))
                .toList(),
          ),
          const SizedBox(height: 8),
        ],
        ..._auditTrail.take(12).map(
              (log) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: DashboardCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.verified_user_rounded,
                        color: AppTheme.crimson),
                    title: Text(
                      (log['action'] ?? 'Audit Event').toString(),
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
