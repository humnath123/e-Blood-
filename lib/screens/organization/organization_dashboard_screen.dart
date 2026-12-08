import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../map/map_explorer_screen.dart';

class OrganizationDashboardScreen extends StatefulWidget {
  const OrganizationDashboardScreen({super.key});

  @override
  State<OrganizationDashboardScreen> createState() =>
      _OrganizationDashboardScreenState();
}

class _OrganizationDashboardScreenState
    extends State<OrganizationDashboardScreen> {
  Map<String, dynamic> _profile = const {};
  List<Map<String, dynamic>> _members = const [];
  List<Map<String, dynamic>> _campaigns = const [];
  List<Map<String, dynamic>> _partners = const [];
  List<Map<String, dynamic>> _announcements = const [];
  List<Map<String, dynamic>> _certificates = const [];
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
    try {
      final results = await Future.wait([
        api.getOrgProfile().catchError((_) => <String, dynamic>{}),
        api.getOrgMembers().catchError((_) => <Map<String, dynamic>>[]),
        api.getOrgCampaigns().catchError((_) => <Map<String, dynamic>>[]),
        api.getOrgPartners().catchError((_) => <Map<String, dynamic>>[]),
        api.getOrgAnnouncements().catchError((_) => <Map<String, dynamic>>[]),
        api.getOrgCertificates().catchError((_) => <Map<String, dynamic>>[]),
        api.getOrgReport().catchError((_) => <String, dynamic>{}),
      ]);
      if (mounted) {
        setState(() {
          _profile = results[0] as Map<String, dynamic>;
          _members = results[1] as List<Map<String, dynamic>>;
          _campaigns = results[2] as List<Map<String, dynamic>>;
          _partners = results[3] as List<Map<String, dynamic>>;
          _announcements = results[4] as List<Map<String, dynamic>>;
          _certificates = results[5] as List<Map<String, dynamic>>;
          _report = results[6] as Map<String, dynamic>;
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

  Future<void> _editOrgProfileDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(
      text: (_profile['name'] ?? _profile['organization_name'] ?? '').toString(),
    );
    final deptCtrl = TextEditingController(
      text: (_profile['sector'] ?? _profile['type'] ?? 'Corporate / University')
          .toString(),
    );
    final phoneCtrl = TextEditingController(
      text: (_profile['phone'] ?? _profile['contact_phone'] ?? '').toString(),
    );
    final districtCtrl = TextEditingController(
      text: (_profile['district'] ?? 'Kathmandu').toString(),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Organization Profile'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Organization Name'),
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: deptCtrl,
                  decoration: const InputDecoration(labelText: 'Sector / Type'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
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
                await context.read<EBloodApi>().updateOrgProfile({
                  'name': nameCtrl.text.trim(),
                  'sector': deptCtrl.text.trim(),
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
    deptCtrl.dispose();
    phoneCtrl.dispose();
    districtCtrl.dispose();
    if (ok == true && mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Profile Updated',
        message: 'Organization details saved successfully.',
      );
      if (mounted) _load();
    }
  }

  Future<void> _postAnnouncementDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    String audience = 'ALL_MEMBERS';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('New Internal Announcement'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (v) =>
                        (v == null || v.trim().length < 3) ? 'Enter title' : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: audience,
                    decoration: const InputDecoration(labelText: 'Audience'),
                    items: const ['ALL_MEMBERS', 'ELIGIBLE_DONORS', 'COORDINATORS']
                        .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => audience = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: msgCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Message'),
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Enter announcement body'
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
                  await context.read<EBloodApi>().createOrgAnnouncement({
                    'title': titleCtrl.text.trim(),
                    'message': msgCtrl.text.trim(),
                    'audience': audience,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    msgCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _addMemberDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final deptCtrl = TextEditingController(text: 'Engineering');
    final phoneCtrl = TextEditingController();
    String bloodGroup = 'O+';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Organization Member'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: (v) =>
                        (v == null || v.trim().length < 2) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) {
                      final s = (v ?? '').trim();
                      if (!s.contains('@')) return 'Valid email required';
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: deptCtrl,
                    decoration: const InputDecoration(labelText: 'Department'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Mobile'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: bloodGroup,
                    decoration: const InputDecoration(labelText: 'Blood Group'),
                    items: const [
                      'A+',
                      'A-',
                      'B+',
                      'B-',
                      'AB+',
                      'AB-',
                      'O+',
                      'O-'
                    ]
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => bloodGroup = v);
                    },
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
                  await context.read<EBloodApi>().addOrgMember({
                    'fullName': nameCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                    'department': deptCtrl.text.trim(),
                    'mobile': phoneCtrl.text.trim(),
                    'bloodGroup': bloodGroup,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Add Member'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    emailCtrl.dispose();
    deptCtrl.dispose();
    phoneCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _bulkImportMembersDialog() async {
    final formKey = GlobalKey<FormState>();
    final bulkCtrl = TextEditingController(
      text: 'Sita Sharma, sita@org.np, O+, IT\nHari Thapa, hari@org.np, A+, Finance',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bulk Import Members'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paste CSV lines (Name, Email, BloodGroup, Department) or a JSON array:',
                  style: TextStyle(fontSize: 12, color: AppTheme.muted),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: bulkCtrl,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Members Payload',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Provide at least 1 member'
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
              final raw = bulkCtrl.text.trim();
              final List<Map<String, dynamic>> parsed = [];
              try {
                if (raw.startsWith('[')) {
                  final decoded = jsonDecode(raw);
                  if (decoded is List) {
                    for (final item in decoded.whereType<Map>()) {
                      parsed.add(Map<String, dynamic>.from(item));
                    }
                  }
                } else {
                  for (final line in raw.split('\n')) {
                    final parts = line
                        .split(',')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();
                    if (parts.length >= 2) {
                      parsed.add({
                        'fullName': parts[0],
                        'email': parts[1],
                        'bloodGroup': parts.length > 2 ? parts[2] : 'O+',
                        'department': parts.length > 3 ? parts[3] : 'General',
                      });
                    }
                  }
                }
                if (parsed.isEmpty) {
                  throw ApiException(
                    statusCode: 400,
                    message: 'Could not parse any valid member rows.',
                  );
                }
                await context.read<EBloodApi>().importOrgMembers(parsed);
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Import All'),
          ),
        ],
      ),
    );
    bulkCtrl.dispose();
    if (ok == true && mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Members Imported',
        message: 'Roster synced with your corporate blood drive workspace.',
      );
      if (mounted) _load();
    }
  }

  Future<void> _updateMemberStatus(Map<String, dynamic> m) async {
    final id = int.tryParse('${m['id'] ?? m['member_id'] ?? 0}') ?? 0;
    final deptCtrl =
        TextEditingController(text: (m['department'] ?? 'General').toString());
    String status = (m['status'] ?? 'ACTIVE').toString().toUpperCase();
    if (!const ['ACTIVE', 'INACTIVE', 'ELIGIBLE'].contains(status)) {
      status = 'ACTIVE';
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Update ${m['fullName'] ?? m['full_name'] ?? 'Member'}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: deptCtrl,
                decoration: const InputDecoration(labelText: 'Department'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const ['ACTIVE', 'ELIGIBLE', 'INACTIVE']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => status = v);
                },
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
                  await context.read<EBloodApi>().updateOrgMember(id, {
                    'department': deptCtrl.text.trim(),
                    'status': status,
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
    deptCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _createCampaignDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final venueCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '40');
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd')
          .format(DateTime.now().add(const Duration(days: 10))),
    );
    bool publishNow = true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Create Internal Blood Campaign'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Campaign Title'),
                    validator: (v) =>
                        (v == null || v.trim().length < 3) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: venueCtrl,
                    decoration: const InputDecoration(labelText: 'Venue / Campus'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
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
                    controller: targetCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Target Units / Donors'),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile.adaptive(
                    value: publishNow,
                    title: const Text('Publish immediately'),
                    onChanged: (v) => setModalState(() => publishNow = v),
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
                  await context.read<EBloodApi>().createOrgCampaign({
                    'title': titleCtrl.text.trim(),
                    'venue': venueCtrl.text.trim(),
                    'date': dateCtrl.text.trim(),
                    'targetUnits': int.tryParse(targetCtrl.text.trim()) ?? 40,
                    'status': publishNow ? 'ACTIVE' : 'DRAFT',
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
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
    venueCtrl.dispose();
    targetCtrl.dispose();
    dateCtrl.dispose();
    if (ok == true && mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Campaign Created',
        message: 'Members can now be invited and participation tracked.',
      );
      if (mounted) _load();
    }
  }

  Future<void> _openCampaignInspector(Map<String, dynamic> c) async {
    final campaignId = int.tryParse('${c['id'] ?? c['campaign_id'] ?? 0}') ?? 0;
    final api = context.read<EBloodApi>();
    List<Map<String, dynamic>> participants = const [];
    Map<String, dynamic> performance = const {};
    try {
      final res = await Future.wait([
        api
            .getOrgCampaignParticipants(campaignId)
            .catchError((_) => <Map<String, dynamic>>[]),
        api
            .getOrgCampaignPerformance(campaignId)
            .catchError((_) => <String, dynamic>{}),
      ]);
      participants = res[0] as List<Map<String, dynamic>>;
      performance = res[1] as Map<String, dynamic>;
    } catch (_) {}
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    (c['title'] ?? 'Campaign #$campaignId').toString(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                StatusBadge(status: (c['status'] ?? 'ACTIVE').toString()),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      await api.inviteOrgCampaignMembers(campaignId, {
                        'message':
                            'Join our organization blood drive: ${c['title'] ?? ''}',
                      });
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                              content: Text('Bulk invitations sent to members.')),
                        );
                      }
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx)
                            .showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }
                  },
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Invite All Members'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await _recordParticipationDialog(campaignId);
                  },
                  icon: const Icon(Icons.how_to_reg_rounded, size: 16),
                  label: const Text('Log Participation'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await api.issueOrgCertificates(campaignId, {
                        'campaignTitle': c['title'] ?? 'Blood Drive',
                      });
                      if (ctx.mounted) {
                        Navigator.of(ctx).pop();
                        _snack('Certificates issued for campaign participants.');
                        _load();
                      }
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx)
                            .showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }
                  },
                  icon: const Icon(Icons.workspace_premium_rounded, size: 16),
                  label: const Text('Issue Certificates'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (performance.isNotEmpty) ...[
              const SectionHeader(title: 'Department Breakdown'),
              const SizedBox(height: 8),
              DashboardCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: performance.entries
                      .where((e) => e.value != null && e.value is! List)
                      .map(
                        (e) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),
            ],
            SectionHeader(title: 'Participants (${participants.length})'),
            const SizedBox(height: 8),
            if (participants.isEmpty)
              const EmptyStateWidget(
                icon: Icons.people_outline,
                title: 'No Participants Yet',
                subtitle: 'Log member check-ins or send invitations above.',
              )
            else
              ...participants.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DashboardCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      dense: true,
                      leading: BloodGroupBadge(
                        bloodGroup:
                            (p['bloodGroup'] ?? p['blood_group'] ?? 'O+')
                                .toString(),
                      ),
                      title: Text(
                        (p['fullName'] ?? p['name'] ?? 'Participant').toString(),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${p['department'] ?? 'General'} • Units: ${p['units'] ?? 1}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: StatusBadge(
                        status: (p['status'] ?? 'DONATED').toString(),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _recordParticipationDialog(int campaignId) async {
    final formKey = GlobalKey<FormState>();
    final memberCtrl = TextEditingController();
    final unitsCtrl = TextEditingController(text: '1');
    final deptCtrl = TextEditingController(text: 'Operations');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Member Participation'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: memberCtrl,
                decoration:
                    const InputDecoration(labelText: 'Member Name or ID'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: deptCtrl,
                decoration: const InputDecoration(labelText: 'Department'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: unitsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Units Donated'),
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
                final asInt = int.tryParse(memberCtrl.text.trim());
                await context
                    .read<EBloodApi>()
                    .recordOrgParticipation(campaignId, {
                  if (asInt != null) 'memberId': asInt,
                  'memberName': memberCtrl.text.trim(),
                  'department': deptCtrl.text.trim(),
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
            child: const Text('Record'),
          ),
        ],
      ),
    );
    memberCtrl.dispose();
    unitsCtrl.dispose();
    deptCtrl.dispose();
    if (ok == true && mounted) _snack('Participation logged.');
  }

  Future<void> _addPartnerDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    String partnerType = 'BLOOD_BANK';
    final contactCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Link Medical Partner'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Partner Name'),
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: partnerType,
                  decoration: const InputDecoration(labelText: 'Partner Type'),
                  items: const ['BLOOD_BANK', 'HOSPITAL', 'NGO']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => partnerType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: contactCtrl,
                  decoration: const InputDecoration(labelText: 'Contact / Phone'),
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
                  await context.read<EBloodApi>().addOrgPartner({
                    'partnerName': nameCtrl.text.trim(),
                    'partnerType': partnerType,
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
              child: const Text('Add Partner'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    contactCtrl.dispose();
    if (ok == true && mounted) _load();
  }

  Future<void> _verifyOrgCertDialog() async {
    final codeCtrl = TextEditingController();
    Map<String, dynamic>? verified;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Verify Org Certificate'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Certificate Code',
                  hintText: 'ORG-CERT-...',
                ),
              ),
              if (verified != null) ...[
                const SizedBox(height: 12),
                DashboardCard(
                  padding: const EdgeInsets.all(12),
                  borderColor: AppTheme.success,
                  child: Text(
                    'Verified: ${verified!['recipientName'] ?? verified!['memberName'] ?? 'Valid Certificate'} • ${verified!['campaignTitle'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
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
                      await context.read<EBloodApi>().verifyOrgCertificate(c);
                  setModalState(() => verified = res);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              child: const Text('Verify'),
            ),
          ],
        ),
      ),
    );
    codeCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    final limited = user?.isLimitedAccount ?? false;
    final orgName = (_profile['name'] ??
            _profile['organization_name'] ??
            user?.organizationName ??
            'Organization Hub')
        .toString();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.crimson,
          foregroundColor: Colors.white,
          title: Text(
            orgName,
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
              tooltip: 'Edit Org Profile',
              onPressed: _editOrgProfileDialog,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Overview & CSR'),
              Tab(text: 'Members'),
              Tab(text: 'Campaigns & Certs'),
            ],
          ),
        ),
        body: _loading
            ? const AppLoadingView(shimmer: true)
            : _error != null
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: ApiErrorCard(
                      title: 'Workspace Error',
                      message: _error!,
                      onRetry: _load,
                    ),
                  )
                : TabBarView(
                    children: [
                      _buildOverviewTab(limited),
                      _buildMembersTab(),
                      _buildCampaignsCertsTab(limited),
                    ],
                  ),
      ),
    );
  }

  Widget _buildOverviewTab(bool limited) {
    final totalUnits =
        _report['totalUnitsCollected'] ?? _report['totalUnits'] ?? 0;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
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
                      'Organization verification pending. Member management is open while Admin reviews your registration.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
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
                  label: 'Members',
                  value: '${_members.length}',
                  icon: Icons.groups_rounded,
                  accentColor: AppTheme.crimson,
                ),
                MetricTile(
                  label: 'Campaigns',
                  value: '${_campaigns.length}',
                  icon: Icons.campaign_rounded,
                  accentColor: AppTheme.info,
                ),
                MetricTile(
                  label: 'Units Collected',
                  value: '$totalUnits',
                  icon: Icons.bloodtype_rounded,
                  accentColor: AppTheme.success,
                ),
                MetricTile(
                  label: 'Certificates',
                  value: '${_certificates.length}',
                  icon: Icons.workspace_premium_rounded,
                  accentColor: AppTheme.gold,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(
            title: 'Internal Announcements',
            actionLabel: 'Post',
            onAction: _postAnnouncementDialog,
          ),
          const SizedBox(height: 8),
          if (_announcements.isEmpty)
            const EmptyStateWidget(
              icon: Icons.campaign_outlined,
              title: 'No Announcements',
              subtitle:
                  'Broadcast upcoming corporate/campus blood drive announcements to members.',
            )
          else
            ..._announcements.asMap().entries.map(
                  (entry) => AnimatedStaggerEntrance(
                    index: entry.key,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DashboardCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    (entry.value['title'] ?? 'Announcement')
                                        .toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                StatusBadge(
                                  status: (entry.value['audience'] ?? 'ALL')
                                      .toString(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              (entry.value['message'] ?? '').toString(),
                              style: const TextStyle(
                                color: AppTheme.muted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 16),
          SectionHeader(
            title: 'CSR & Institutional Impact Report',
            actionLabel: 'Copy CSV Link',
            onAction: () async {
              final url = context.read<EBloodApi>().orgReportCsvUrl();
              await Clipboard.setData(ClipboardData(text: url));
              _snack('CSR CSV export link copied to clipboard.');
            },
          ),
          const SizedBox(height: 8),
          DashboardCard(
            padding: const EdgeInsets.all(14),
            child: _report.isEmpty
                ? const Text(
                    'Run your first member blood drive to generate CSR metrics.',
                    style: TextStyle(color: AppTheme.muted),
                  )
                : Column(
                    children: _report.entries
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
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembersTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _addMemberDialog,
                icon: const Icon(Icons.person_add_rounded, size: 18),
                label: const Text('Add Member'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _bulkImportMembersDialog,
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: const Text('Bulk Import'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_members.isEmpty)
          const EmptyStateWidget(
            icon: Icons.groups_outlined,
            title: 'No Members Added',
            subtitle: 'Add employees/students or paste a CSV roster.',
          )
        else
          ..._members.asMap().entries.map((entry) {
            final m = entry.value;
            return AnimatedStaggerEntrance(
              index: entry.key,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DashboardCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    leading: BloodGroupBadge(
                      bloodGroup:
                          (m['bloodGroup'] ?? m['blood_group'] ?? 'O+')
                              .toString(),
                    ),
                    title: Text(
                      (m['fullName'] ?? m['full_name'] ?? 'Member').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${m['department'] ?? 'General'} • ${m['email'] ?? ''}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatusBadge(
                          status: (m['status'] ?? 'ACTIVE').toString(),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _updateMemberStatus(m),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildCampaignsCertsTab(bool limited) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!limited)
          ElevatedButton.icon(
            onPressed: _createCampaignDialog,
            icon: const Icon(Icons.add_circle_outline_rounded),
            label: const Text('Launch Corporate / Campus Blood Drive'),
          ),
        const SizedBox(height: 14),
        const SectionHeader(title: 'Blood Campaigns'),
        const SizedBox(height: 8),
        if (_campaigns.isEmpty)
          const EmptyStateWidget(
            icon: Icons.event_available_outlined,
            title: 'No Campaigns Yet',
            subtitle: 'Create an internal drive to coordinate donor participation.',
          )
        else
          ..._campaigns.asMap().entries.map((entry) {
            final c = entry.value;
            return AnimatedStaggerEntrance(
              index: entry.key,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DashboardCard(
                  onTap: () => _openCampaignInspector(c),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              (c['title'] ?? 'Campaign').toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          StatusBadge(
                            status: (c['status'] ?? 'ACTIVE').toString(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${c['venue'] ?? 'Campus'} • ${(c['date'] ?? '').toString().split('T').first}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () => _openCampaignInspector(c),
                            icon: const Icon(Icons.analytics_outlined, size: 16),
                            label: const Text('Manage & Metrics'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Hospital & Blood Bank Partners',
          actionLabel: 'Add Partner',
          onAction: _addPartnerDialog,
        ),
        const SizedBox(height: 8),
        if (_partners.isEmpty)
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Text(
              'Link partner hospitals and blood banks for verified collection support.',
              style: TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
          )
        else
          ..._partners.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.handshake_rounded,
                      color: AppTheme.crimson),
                  title: Text(
                    (p['partnerName'] ?? p['name'] ?? 'Partner').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${p['partnerType'] ?? 'MEDICAL'} • ${p['contact'] ?? '-'}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: StatusBadge(
                    status: (p['status'] ?? 'ACTIVE').toString(),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Issued Org Certificates',
          actionLabel: 'Verify Code',
          onAction: _verifyOrgCertDialog,
        ),
        const SizedBox(height: 8),
        if (_certificates.isEmpty)
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Text(
              'Certificates issued from campaigns appear here with QR & PDF verification.',
              style: TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
          )
        else
          ..._certificates.map(
            (cert) {
              final cid =
                  (cert['id'] ?? cert['certificateId'] ?? '').toString();
              final code = (cert['verificationCode'] ?? cid).toString();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DashboardCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CustomQrMatrixWidget(payload: code, size: 62),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (cert['recipientName'] ??
                                      cert['memberName'] ??
                                      'Certificate #$cid')
                                  .toString(),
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
                        tooltip: 'Copy PDF Link',
                        icon: const Icon(Icons.copy_rounded,
                            color: AppTheme.crimson),
                        onPressed: () async {
                          final url = context
                              .read<EBloodApi>()
                              .orgCertificateDownloadUrl(cid);
                          await Clipboard.setData(ClipboardData(text: url));
                          _snack('Certificate PDF link copied.');
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
