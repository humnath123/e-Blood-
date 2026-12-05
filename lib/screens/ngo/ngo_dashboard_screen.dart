import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../camps/camps_events_screen.dart';
import '../map/map_explorer_screen.dart';
import '../transport/deliveries_screen.dart';

class NgoDashboardScreen extends StatefulWidget {
  const NgoDashboardScreen({super.key});

  @override
  State<NgoDashboardScreen> createState() => _NgoDashboardScreenState();
}

class _NgoDashboardScreenState extends State<NgoDashboardScreen> {
  Map<String, dynamic> _profile = const {};
  Map<String, dynamic> _analytics = const {};
  List<CampEventModel> _camps = const [];
  int? _selectedCampId;
  List<Map<String, dynamic>> _volunteers = const [];
  List<Map<String, dynamic>> _campDonors = const [];
  List<Map<String, dynamic>> _attendance = const [];
  Map<String, dynamic> _progress = const {};
  List<Map<String, dynamic>> _certificates = const [];
  List<Map<String, dynamic>> _partners = const [];
  Map<String, dynamic> _finances = const {};
  Map<String, dynamic> _report = const {};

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
    try {
      final results = await Future.wait([
        api.getNgoProfile().catchError((_) => <String, dynamic>{}),
        api.getNgoAnalytics().catchError((_) => <String, dynamic>{}),
        api.getNgoCamps().catchError((_) => <CampEventModel>[]),
        if (user != null)
          api.getNgoEvents(user.userId).catchError((_) => <CampEventModel>[])
        else
          Future.value(<CampEventModel>[]),
        api.getNgoPartners().catchError((_) => <Map<String, dynamic>>[]),
        api.getNgoFinances().catchError((_) => <String, dynamic>{}),
        api.getNgoReport().catchError((_) => <String, dynamic>{}),
      ]);

      final ngoCamps = results[2] as List<CampEventModel>;
      final ngoEvents = results[3] as List<CampEventModel>;
      final combined = ngoCamps.isNotEmpty
          ? ngoCamps
          : (ngoEvents.isNotEmpty
              ? ngoEvents
              : await api.getCamps().catchError((_) => <CampEventModel>[]));

      var campId = _selectedCampId;
      if (campId == null && combined.isNotEmpty) {
        campId = combined.first.id;
      }

      if (mounted) {
        setState(() {
          _profile = results[0] as Map<String, dynamic>;
          _analytics = results[1] as Map<String, dynamic>;
          _camps = combined;
          _selectedCampId = campId;
          _partners = results[4] as List<Map<String, dynamic>>;
          _finances = results[5] as Map<String, dynamic>;
          _report = results[6] as Map<String, dynamic>;
        });
      }

      if (campId != null) {
        await _loadCampDetails(campId);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadCampDetails(int campId) async {
    final api = context.read<EBloodApi>();
    setState(() => _selectedCampId = campId);
    try {
      final res = await Future.wait([
        api.getNgoVolunteers(campId).catchError((_) => <Map<String, dynamic>>[]),
        api.getNgoCampDonors(campId).catchError((_) => <Map<String, dynamic>>[]),
        api.getNgoAttendance(campId).catchError((_) => <Map<String, dynamic>>[]),
        api.getNgoCampProgress(campId).catchError((_) => <String, dynamic>{}),
        api
            .getNgoCampCertificates(campId)
            .catchError((_) => <Map<String, dynamic>>[]),
      ]);
      if (mounted) {
        setState(() {
          _volunteers = res[0] as List<Map<String, dynamic>>;
          _campDonors = res[1] as List<Map<String, dynamic>>;
          _attendance = res[2] as List<Map<String, dynamic>>;
          _progress = res[3] as Map<String, dynamic>;
          _certificates = res[4] as List<Map<String, dynamic>>;
        });
      }
    } catch (_) {}
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _editNgoProfileDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(
      text: (_profile['name'] ?? _profile['organization_name'] ?? '').toString(),
    );
    final phoneCtrl = TextEditingController(
      text: (_profile['phone'] ?? '').toString(),
    );
    final districtCtrl = TextEditingController(
      text: (_profile['district'] ?? 'Kathmandu').toString(),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit NGO Profile'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'NGO Name'),
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Contact Phone'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: districtCtrl,
                decoration: const InputDecoration(labelText: 'District'),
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
                await context.read<EBloodApi>().updateNgoProfile({
                  'name': nameCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'district': districtCtrl.text.trim(),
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
    districtCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _createEventDialog() async {
    final formKey = GlobalKey<FormState>();
    final user = context.read<AuthState>().user;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final venueCtrl = TextEditingController();
    final districtCtrl =
        TextEditingController(text: user?.district ?? 'Kathmandu');
    final bannerCtrl = TextEditingController();
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd')
          .format(DateTime.now().add(const Duration(days: 7))),
    );
    String category = 'DRIVE';

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Create NGO Blood Camp'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Camp Title'),
                    validator: (v) => (v == null || v.trim().length < 3)
                        ? 'Enter camp title'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: const ['DRIVE', 'CAMP', 'AWARENESS', 'EMERGENCY']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: venueCtrl,
                    decoration: const InputDecoration(labelText: 'Venue'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter venue'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: districtCtrl,
                    decoration: const InputDecoration(labelText: 'District'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: dateCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Date (YYYY-MM-DD)'),
                    validator: (v) =>
                        DateTime.tryParse((v ?? '').trim()) == null
                            ? 'Use YYYY-MM-DD'
                            : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: bannerCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Banner Poster URL (optional)'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description'),
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Enter brief description'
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
                final body = {
                  'title': titleCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'category': category,
                  'date': dateCtrl.text.trim(),
                  'venue': venueCtrl.text.trim(),
                  'district': districtCtrl.text.trim(),
                  if (bannerCtrl.text.trim().isNotEmpty)
                    'bannerUrl': bannerCtrl.text.trim(),
                  'organizer': '${user?.userId ?? user?.organizationName ?? 'NGO'}',
                };
                try {
                  await context.read<EBloodApi>().createCamp(body);
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (_) {
                  try {
                    await context.read<EBloodApi>().createEvent(body);
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx)
                          .showSnackBar(SnackBar(content: Text('$e')));
                    }
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    descCtrl.dispose();
    venueCtrl.dispose();
    districtCtrl.dispose();
    bannerCtrl.dispose();
    dateCtrl.dispose();

    if (created == true && mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Camp Created',
        message: 'Manage volunteers, targets, and outreach from your tabs.',
      );
      if (mounted) _load();
    }
  }

  Future<void> _addVolunteerDialog() async {
    if (_selectedCampId == null) return;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final roleCtrl = TextEditingController(text: 'Registration Coordinator');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Camp Volunteer'),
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
                decoration: const InputDecoration(labelText: 'Email / Phone'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: roleCtrl,
                decoration: const InputDecoration(labelText: 'Assigned Role'),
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
                await context.read<EBloodApi>().addNgoVolunteer(_selectedCampId!, {
                  'name': nameCtrl.text.trim(),
                  'contact': emailCtrl.text.trim(),
                  'role': roleCtrl.text.trim(),
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Add Volunteer'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    emailCtrl.dispose();
    roleCtrl.dispose();
    if (ok == true && mounted) _loadCampDetails(_selectedCampId!);
  }

  Future<void> _addCampDonorDialog() async {
    if (_selectedCampId == null) return;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    String group = 'O+';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Register Walk-In Camp Donor'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Donor Name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: group,
                  decoration: const InputDecoration(labelText: 'Blood Group'),
                  items: const ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => group = v);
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
                  await context
                      .read<EBloodApi>()
                      .addNgoCampDonor(_selectedCampId!, {
                    'fullName': nameCtrl.text.trim(),
                    'bloodGroup': group,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Register Donor'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    if (ok == true && mounted) _loadCampDetails(_selectedCampId!);
  }

  Future<void> _checkInDialog() async {
    if (_selectedCampId == null) return;
    final codeCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Check-In Donor / Volunteer'),
        content: TextField(
          controller: codeCtrl,
          decoration: const InputDecoration(
            labelText: 'Donor QR / Registration ID / Name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (codeCtrl.text.trim().isEmpty) return;
              try {
                await context
                    .read<EBloodApi>()
                    .checkInNgoAttendance(_selectedCampId!, {
                  'identifier': codeCtrl.text.trim(),
                  'method': 'MANUAL',
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Check In'),
          ),
        ],
      ),
    );
    codeCtrl.dispose();
    if (ok == true && mounted) _loadCampDetails(_selectedCampId!);
  }

  Future<void> _setTargetsDialog() async {
    if (_selectedCampId == null) return;
    final unitsCtrl = TextEditingController(
      text: '${_progress['targetUnits'] ?? 50}',
    );
    final volCtrl = TextEditingController(
      text: '${_progress['targetVolunteers'] ?? 10}',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Camp Donation Targets'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: unitsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Target Blood Units'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: volCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Target Volunteers'),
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
                await context
                    .read<EBloodApi>()
                    .updateNgoCampTargets(_selectedCampId!, {
                  'targetUnits': int.tryParse(unitsCtrl.text.trim()) ?? 50,
                  'targetVolunteers': int.tryParse(volCtrl.text.trim()) ?? 10,
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Save Targets'),
          ),
        ],
      ),
    );
    unitsCtrl.dispose();
    volCtrl.dispose();
    if (ok == true && mounted) _loadCampDetails(_selectedCampId!);
  }

  Future<void> _addPartnerDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    String type = 'HOSPITAL';
    final contactCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Hospital / Blood Bank Partner'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Partner Name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Facility Type'),
                  items: const ['HOSPITAL', 'BLOOD_BANK']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => type = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: contactCtrl,
                  decoration: const InputDecoration(labelText: 'Phone / Email'),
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
                  await context.read<EBloodApi>().addNgoPartner({
                    'partnerName': nameCtrl.text.trim(),
                    'partnerType': type,
                    'contact': contactCtrl.text.trim(),
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Save Partner'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    contactCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _addFinanceDialog() async {
    final formKey = GlobalKey<FormState>();
    String entryType = 'EXPENSE';
    final amtCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Record Financial Entry'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: entryType,
                  decoration: const InputDecoration(labelText: 'Entry Type'),
                  items: const ['INCOME', 'EXPENSE']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => entryType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount (NPR)'),
                  validator: (v) =>
                      (double.tryParse((v ?? '').trim()) ?? 0) <= 0
                          ? 'Enter positive amount'
                          : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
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
                  await context.read<EBloodApi>().addNgoFinanceEntry({
                    'type': entryType,
                    'amount': double.parse(amtCtrl.text.trim()),
                    'description': descCtrl.text.trim(),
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
    amtCtrl.dispose();
    descCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    final limited = user?.isLimitedAccount ?? false;
    final ngoTitle =
        (_profile['name'] ?? user?.organizationName ?? 'NGO & Outreach Hub')
            .toString();

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.crimson,
          foregroundColor: Colors.white,
          title: Text(
            ngoTitle,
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
              tooltip: 'Edit NGO Profile',
              onPressed: _editNgoProfileDialog,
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
              Tab(text: 'Camps & Outreach'),
              Tab(text: 'Volunteers & Check-In'),
              Tab(text: 'Targets & Certs'),
              Tab(text: 'Partners'),
              Tab(text: 'Finances'),
            ],
          ),
        ),
        floatingActionButton: !limited
            ? FloatingActionButton.extended(
                backgroundColor: AppTheme.crimson,
                foregroundColor: Colors.white,
                onPressed: _createEventDialog,
                icon: const Icon(Icons.event_note_rounded),
                label: const Text('New Camp'),
              )
            : null,
        body: _loading
            ? const AppLoadingView(shimmer: true)
            : _error != null
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: ApiErrorCard(
                      title: 'NGO Load Failed',
                      message: _error!,
                      onRetry: _load,
                    ),
                  )
                : TabBarView(
                    children: [
                      _buildCampsOutreachTab(limited),
                      _buildVolunteersCheckInTab(),
                      _buildTargetsCertsTab(),
                      _buildPartnersTab(),
                      _buildFinancesTab(),
                    ],
                  ),
      ),
    );
  }

  Widget _campSelectorHeader() {
    if (_camps.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        initialValue: _selectedCampId,
        decoration: const InputDecoration(labelText: 'Active Camp Workspace'),
        items: _camps
            .map((c) => DropdownMenuItem<int>(value: c.id, child: Text(c.title)))
            .toList(),
        onChanged: (id) {
          if (id != null) _loadCampDetails(id);
        },
      ),
    );
  }

  Widget _buildCampsOutreachTab(bool limited) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          if (limited) ...[
            DashboardCard(
              padding: const EdgeInsets.all(14),
              borderColor: AppTheme.warning,
              child: const Row(
                children: [
                  Icon(Icons.hourglass_top_rounded, color: AppTheme.warning),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Verification pending: You can organize volunteer lists now, and publish public drives once verified by Admin.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              MetricTile(
                label: 'Total Camps',
                value: '${_analytics['totalCamps'] ?? _camps.length}',
                icon: Icons.campaign_rounded,
                accentColor: AppTheme.crimson,
              ),
              MetricTile(
                label: 'Units Collected',
                value:
                    '${_analytics['totalUnitsCollected'] ?? _report['totalUnits'] ?? 0}',
                icon: Icons.bloodtype_rounded,
                accentColor: AppTheme.success,
              ),
              MetricTile(
                label: 'Volunteers',
                value: '${_volunteers.length}',
                icon: Icons.groups_rounded,
                accentColor: AppTheme.info,
              ),
              MetricTile(
                label: 'Partners',
                value: '${_partners.length}',
                icon: Icons.handshake_rounded,
                accentColor: AppTheme.gold,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CampsEventsScreen()),
                  ),
                  icon: const Icon(Icons.campaign_rounded),
                  label: const Text('Public Camps'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DeliveriesScreen()),
                  ),
                  icon: const Icon(Icons.local_shipping_rounded),
                  label: const Text('Transport'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Managed Camps & Outreach'),
          const SizedBox(height: 8),
          if (_camps.isEmpty)
            const EmptyStateWidget(
              icon: Icons.event_note_outlined,
              title: 'No Camps Listed',
              subtitle: 'Tap "+ New Camp" to create your first blood camp.',
            )
          else
            ..._camps.asMap().entries.map((entry) {
              final ev = entry.value;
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
                            Expanded(
                              child: Text(
                                ev.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            StatusBadge(status: ev.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          [
                            if (ev.venue != null) ev.venue!,
                            if (ev.district != null) ev.district!,
                            if (ev.date != null) ev.date!.split('T').first,
                          ].join(' • '),
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                final share = await context
                                    .read<EBloodApi>()
                                    .getNgoCampShare(ev.id);
                                final text =
                                    (share['shareText'] ?? share['url'] ?? ev.title)
                                        .toString();
                                await Clipboard.setData(ClipboardData(text: text));
                                _snack('Camp share metadata copied to clipboard.');
                              },
                              icon: const Icon(Icons.share_rounded, size: 15),
                              label: const Text('Share'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await context
                                    .read<EBloodApi>()
                                    .notifyNgoCamp(ev.id, {
                                  'message':
                                      'Reminder: ${ev.title} starts soon at ${ev.venue ?? 'venue'}.',
                                });
                                _snack('Registrants & volunteers notified.');
                              },
                              icon: const Icon(Icons.notifications_active_rounded,
                                  size: 15),
                              label: const Text('Notify'),
                            ),
                            if (!limited && ev.status == 'DRAFT')
                              ElevatedButton(
                                onPressed: () async {
                                  await context
                                      .read<EBloodApi>()
                                      .updateCampStatus(ev.id, 'PUBLISHED');
                                  _load();
                                },
                                child: const Text('Publish'),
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
      ),
    );
  }

  Widget _buildVolunteersCheckInTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        _campSelectorHeader(),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: _addVolunteerDialog,
              icon: const Icon(Icons.person_add_rounded, size: 16),
              label: const Text('Add Volunteer'),
            ),
            OutlinedButton.icon(
              onPressed: _addCampDonorDialog,
              icon: const Icon(Icons.bloodtype_rounded, size: 16),
              label: const Text('Add Walk-In Donor'),
            ),
            OutlinedButton.icon(
              onPressed: _checkInDialog,
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
              label: const Text('Check-In'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionHeader(title: 'Camp Volunteers (${_volunteers.length})'),
        const SizedBox(height: 8),
        if (_volunteers.isEmpty)
          const EmptyStateWidget(
            icon: Icons.groups_outlined,
            title: 'No Volunteers Assigned',
            subtitle: 'Add volunteers to track roles, hours, and certificates.',
          )
        else
          ..._volunteers.map((v) {
            final vid = int.tryParse('${v['id'] ?? v['volunteer_id'] ?? 0}') ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.crimsonLight,
                    child: Icon(Icons.volunteer_activism_rounded,
                        color: AppTheme.crimson, size: 18),
                  ),
                  title: Text(
                    (v['name'] ?? v['fullName'] ?? 'Volunteer').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${v['role'] ?? 'Coordinator'} • ${v['hours'] ?? 0} hrs',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Issue Certificate',
                        icon: const Icon(Icons.workspace_premium_rounded,
                            color: AppTheme.gold),
                        onPressed: () async {
                          if (_selectedCampId == null) return;
                          await context
                              .read<EBloodApi>()
                              .issueVolunteerCertificate(_selectedCampId!, vid);
                          _snack('Volunteer certificate issued.');
                          _loadCampDetails(_selectedCampId!);
                        },
                      ),
                      IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppTheme.danger),
                        onPressed: () async {
                          if (_selectedCampId == null) return;
                          await context
                              .read<EBloodApi>()
                              .removeNgoVolunteer(_selectedCampId!, vid);
                          _loadCampDetails(_selectedCampId!);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Camp Donors (${_campDonors.length}) • Attendance (${_attendance.length})',
        ),
        const SizedBox(height: 8),
        ..._campDonors.map(
          (d) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: DashboardCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                dense: true,
                leading: BloodGroupBadge(
                  bloodGroup: (d['bloodGroup'] ?? 'O+').toString(),
                ),
                title: Text(
                  (d['fullName'] ?? d['name'] ?? 'Donor').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Status: ${d['status'] ?? 'REGISTERED'}'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTargetsCertsTab() {
    final targetUnits =
        double.tryParse('${_progress['targetUnits'] ?? 50}') ?? 50;
    final collectedUnits =
        double.tryParse('${_progress['collectedUnits'] ?? 0}') ?? 0;
    final pct = (collectedUnits / (targetUnits <= 0 ? 1 : targetUnits))
        .clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        _campSelectorHeader(),
        DashboardCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Live Donation Target Progress',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                  TextButton(
                    onPressed: _setTargetsDialog,
                    child: const Text('Set Targets'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${collectedUnits.toInt()} / ${targetUnits.toInt()} blood units collected',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Volunteer Certificates (${_certificates.length})',
        ),
        const SizedBox(height: 8),
        if (_certificates.isEmpty)
          const EmptyStateWidget(
            icon: Icons.workspace_premium_outlined,
            title: 'No Certificates Issued Yet',
            subtitle:
                'Tap the award icon beside any volunteer to issue a QR certificate.',
          )
        else
          ..._certificates.map((cert) {
            final cid = (cert['id'] ?? cert['certificateId'] ?? '').toString();
            final code = (cert['verificationCode'] ?? cid).toString();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CustomQrMatrixWidget(payload: code, size: 60),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (cert['volunteerName'] ?? 'Volunteer Cert').toString(),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Code: $code',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded,
                          color: AppTheme.crimson),
                      onPressed: () async {
                        final url = context
                            .read<EBloodApi>()
                            .volunteerCertificateDownloadUrl(cid);
                        await Clipboard.setData(ClipboardData(text: url));
                        _snack('Volunteer certificate download URL copied.');
                      },
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPartnersTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        ElevatedButton.icon(
          onPressed: _addPartnerDialog,
          icon: const Icon(Icons.handshake_rounded, size: 18),
          label: const Text('Add Hospital / Blood Bank Partner'),
        ),
        const SizedBox(height: 14),
        if (_partners.isEmpty)
          const EmptyStateWidget(
            icon: Icons.handshake_outlined,
            title: 'No Active Partners',
            subtitle:
                'Establish clinical partnerships with hospitals and blood banks.',
          )
        else
          ..._partners.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.local_hospital_rounded,
                      color: AppTheme.crimson),
                  title: Text(
                    (p['partnerName'] ?? p['name'] ?? 'Partner').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${p['partnerType'] ?? 'FACILITY'} • ${p['contact'] ?? '-'}',
                  ),
                  trailing: StatusBadge(
                    status: (p['status'] ?? 'ACTIVE').toString(),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFinancesTab() {
    final entries = (_finances['entries'] as List?) ??
        (_finances['items'] as List?) ??
        const [];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        ElevatedButton.icon(
          onPressed: _addFinanceDialog,
          icon: const Icon(Icons.account_balance_wallet_rounded, size: 18),
          label: const Text('Add Transparency Ledger Entry'),
        ),
        const SizedBox(height: 14),
        if (_finances.isNotEmpty)
          DashboardCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Text('Income',
                        style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                    Text(
                      'NPR ${_finances['totalIncome'] ?? 0}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.success,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Text('Expense',
                        style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                    Text(
                      'NPR ${_finances['totalExpense'] ?? 0}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.danger,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Text('Balance',
                        style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                    Text(
                      'NPR ${_finances['balance'] ?? 0}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          const EmptyStateWidget(
            icon: Icons.receipt_long_outlined,
            title: 'No Financial Entries',
            subtitle: 'Log sponsorships, grants, and camp logistics expenses.',
          )
        else
          ...entries.map((raw) {
            final e = Map<String, dynamic>.from(raw as Map);
            final isInc = (e['type'] ?? '').toString().toUpperCase() == 'INCOME';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: Icon(
                    isInc
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                    color: isInc ? AppTheme.success : AppTheme.danger,
                  ),
                  title: Text(
                    (e['description'] ?? 'Entry').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${e['createdAt'] ?? ''}'),
                  trailing: Text(
                    'NPR ${e['amount'] ?? 0}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isInc ? AppTheme.success : AppTheme.danger,
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
