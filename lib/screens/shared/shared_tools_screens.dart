import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../services/locale_state.dart';
import '../../services/preferences_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';
import '../../widgets/app_widgets.dart';

/// Shared Support Centre, Complaints & Star-Rating Feedback Screen
class SupportFeedbackScreen extends StatefulWidget {
  const SupportFeedbackScreen({super.key});

  @override
  State<SupportFeedbackScreen> createState() => _SupportFeedbackScreenState();
}

class _SupportFeedbackScreenState extends State<SupportFeedbackScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<Map<String, dynamic>> _tickets = const [];
  bool _loading = true;
  String? _error;

  int _rating = 5;
  final _feedbackCtrl = TextEditingController();
  String _feedbackCategory = 'APP';
  bool _sendingFeedback = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadTickets();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _feedbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await context.read<EBloodApi>().getSupportTickets();
      if (mounted) setState(() => _tickets = rows);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load tickets: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateTicketDialog() async {
    final formKey = GlobalKey<FormState>();
    final subjectCtrl = TextEditingController();
    final messageCtrl = TextEditingController();
    String category = 'COMPLAINT';
    String priority = 'MEDIUM';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Submit Support Ticket / Complaint'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: const [
                      'COMPLAINT',
                      'ACCOUNT',
                      'DONATION',
                      'REQUEST',
                      'APP',
                      'CERTIFICATE',
                      'OTHER',
                    ]
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setLocal(() => category = v ?? category),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: priority,
                    decoration: const InputDecoration(labelText: 'Priority'),
                    items: const ['LOW', 'MEDIUM', 'HIGH', 'URGENT']
                        .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                        .toList(),
                    onChanged: (v) => setLocal(() => priority = v ?? priority),
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    controller: subjectCtrl,
                    label: 'Subject',
                    validator: (v) => (v == null || v.trim().length < 4)
                        ? 'Enter at least 4 characters'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    controller: messageCtrl,
                    label: 'Details',
                    maxLines: 4,
                    validator: (v) => (v == null || v.trim().length < 8)
                        ? 'Describe the issue (min 8 chars)'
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
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(ctx).pop(true);
                }
              },
              child: const Text('Submit Ticket'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && mounted) {
      try {
        await context.read<EBloodApi>().createSupportTicket({
          'category': category,
          'priority': priority,
          'subject': subjectCtrl.text.trim(),
          'message': messageCtrl.text.trim(),
        });
        if (mounted) {
          await SuccessAnimationDialog.show(
            context,
            title: 'Ticket Submitted',
            message: 'Our support team has logged your request.',
          );
          _loadTickets();
        }
      } on ApiException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
      }
    }
    subjectCtrl.dispose();
    messageCtrl.dispose();
  }

  Future<void> _openTicketThread(Map<String, dynamic> ticket) async {
    final id = int.tryParse('${ticket['id'] ?? ticket['ticket_id'] ?? 0}') ?? 0;
    if (id <= 0) return;
    final replyCtrl = TextEditingController();
    Map<String, dynamic>? detail;
    try {
      detail = await context.read<EBloodApi>().getSupportTicketDetail(id);
    } catch (_) {
      detail = ticket;
    }
    if (!mounted) return;
    final msgs = (detail['messages'] as List?) ?? const [];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      (ticket['subject'] ?? 'Support Ticket #$id').toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  StatusBadge(status: (ticket['status'] ?? 'OPEN').toString()),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: msgs.isEmpty
                    ? Center(
                        child: Text(
                          (ticket['message'] ??
                                  ticket['description'] ??
                                  'No replies yet.')
                              .toString(),
                          style: const TextStyle(color: AppTheme.muted),
                        ),
                      )
                    : ListView.separated(
                        itemCount: msgs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final m = Map<String, dynamic>.from(msgs[idx] as Map);
                          return DashboardCard(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (m['senderName'] ??
                                          m['sender_role'] ??
                                          'Support')
                                      .toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: AppTheme.crimson,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text((m['message'] ?? m['body'] ?? '').toString()),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: replyCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Write a reply...',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      final text = replyCtrl.text.trim();
                      if (text.isEmpty) return;
                      await context
                          .read<EBloodApi>()
                          .replySupportTicket(id, text);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      _loadTickets();
                    },
                    child: const Text('Send'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    replyCtrl.dispose();
  }

  Future<void> _submitRating() async {
    setState(() => _sendingFeedback = true);
    try {
      await context.read<EBloodApi>().submitStarFeedback(
            rating: _rating,
            comment: _feedbackCtrl.text.trim(),
            category: _feedbackCategory,
          );
      _feedbackCtrl.clear();
      if (mounted) {
        await SuccessAnimationDialog.show(
          context,
          title: 'Thank You!',
          message: 'Your $_rating-star feedback helps improve eBlood.',
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _sendingFeedback = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Support & Feedback'),
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: AppTheme.crimson,
          indicatorColor: AppTheme.crimson,
          tabs: const [
            Tab(text: 'Tickets & Complaints'),
            Tab(text: 'Rate Experience'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.crimson,
        foregroundColor: Colors.white,
        onPressed: _openCreateTicketDialog,
        icon: const Icon(Icons.add_comment_rounded),
        label: const Text('New Ticket'),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _loading
              ? const AppLoadingView(shimmer: true)
              : _error != null
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: AppErrorBanner(
                        message: _error!,
                        onRetry: _loadTickets,
                      ),
                    )
                  : _tickets.isEmpty
                      ? const EmptyStateWidget(
                          icon: Icons.support_agent_rounded,
                          title: 'No Support Tickets',
                          subtitle:
                              'Need help or want to file a complaint? Tap New Ticket below.',
                        )
                      : RefreshIndicator(
                          onRefresh: _loadTickets,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                            itemCount: _tickets.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final t = _tickets[i];
                              return AnimatedStaggerEntrance(
                                index: i,
                                child: DashboardCard(
                                  onTap: () => _openTicketThread(t),
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              (t['subject'] ?? 'Support Ticket')
                                                  .toString(),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                          StatusBadge(
                                            status: (t['status'] ?? 'OPEN')
                                                .toString(),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${t['category'] ?? 'GENERAL'} • ${t['priority'] ?? 'MEDIUM'}',
                                        style: const TextStyle(
                                          color: AppTheme.muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: DashboardCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Rate eBlood Experience',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Share quick feedback with the platform team.',
                    style: TextStyle(color: AppTheme.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final star = index + 1;
                      return IconButton(
                        onPressed: () => setState(() => _rating = star),
                        iconSize: 38,
                        icon: Icon(
                          star <= _rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: AppTheme.gold,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _feedbackCategory,
                    decoration: const InputDecoration(labelText: 'Area'),
                    items: const [
                      'APP',
                      'DONATION',
                      'EMERGENCY',
                      'SUPPORT',
                      'HOSPITAL',
                    ]
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _feedbackCategory = v ?? 'APP'),
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _feedbackCtrl,
                    label: 'Comments (Optional)',
                    maxLines: 4,
                    hint: 'What worked well or what can be faster?',
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Submit $_rating-Star Feedback',
                    icon: Icons.send_rounded,
                    loading: _sendingFeedback,
                    onPressed: _submitRating,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared Settings, Theme, Accessibility, Language (EN/NE + AD/BS),
/// Privacy Controls, Activity History, FAQ & Public Verification Hub.
class AccessibilityThemePrivacyScreen extends StatefulWidget {
  const AccessibilityThemePrivacyScreen({super.key});

  @override
  State<AccessibilityThemePrivacyScreen> createState() =>
      _AccessibilityThemePrivacyScreenState();
}

class _AccessibilityThemePrivacyScreenState
    extends State<AccessibilityThemePrivacyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  // Privacy
  bool _privacyLoading = false;
  bool _shareLocation = true;
  bool _searchableByHospitals = true;
  bool _allowEmergencyBroadcast = true;
  bool _showInLeaderboard = true;

  // Activity & FAQ
  List<Map<String, dynamic>> _activity = const [];
  List<Map<String, dynamic>> _faqs = const [];
  bool _loadingInfo = false;

  // AD <-> BS Date Converter
  final _dateInputCtrl = TextEditingController(text: '2026-12-04');
  String _dateDirection = 'AD';
  String? _convertedDate;

  // Verifier
  final _verifyCodeCtrl = TextEditingController();
  final _sigPayloadCtrl = TextEditingController();
  final _sigHashCtrl = TextEditingController();
  String _verifyType = 'CERTIFICATE';
  Map<String, dynamic>? _verifyResult;
  String? _verifyError;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _loadExtras();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _dateInputCtrl.dispose();
    _verifyCodeCtrl.dispose();
    _sigPayloadCtrl.dispose();
    _sigHashCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadExtras() async {
    final api = context.read<EBloodApi>();
    final locale = context.read<LocaleState>();
    setState(() {
      _privacyLoading = true;
      _loadingInfo = true;
    });
    try {
      final p = await api.getPrivacySettings();
      if (mounted && p.isNotEmpty) {
        setState(() {
          _shareLocation = p['shareLocation'] != false;
          _searchableByHospitals = p['searchableByHospitals'] != false;
          _allowEmergencyBroadcast = p['allowEmergencyBroadcast'] != false;
          _showInLeaderboard = p['showInLeaderboard'] != false;
        });
      }
    } catch (_) {}
    try {
      final act = await api.getActivityHistory();
      final faq = await api.getFaq(locale: locale.locale.languageCode);
      if (mounted) {
        setState(() {
          _activity = act;
          _faqs = faq;
        });
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        _privacyLoading = false;
        _loadingInfo = false;
      });
    }
  }

  Future<void> _savePrivacy() async {
    try {
      await context.read<EBloodApi>().updatePrivacySettings({
        'shareLocation': _shareLocation,
        'searchableByHospitals': _searchableByHospitals,
        'allowEmergencyBroadcast': _allowEmergencyBroadcast,
        'showInLeaderboard': _showInLeaderboard,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Privacy preferences updated.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _convertDate() async {
    final api = context.read<EBloodApi>();
    final raw = _dateInputCtrl.text.trim();
    if (raw.isEmpty) return;
    try {
      final res = await api.convertDate(date: raw, from: _dateDirection);
      setState(() {
        _convertedDate =
            (res['converted'] ?? res['bsDate'] ?? res['adDate'] ?? res.toString())
                .toString();
      });
    } catch (_) {
      final dt = DateTime.tryParse(raw);
      if (dt != null) {
        setState(() => _convertedDate = LocaleState.formatAdAsApproxBs(dt));
      }
    }
  }

  Future<void> _runVerification() async {
    final api = context.read<EBloodApi>();
    setState(() {
      _verifyError = null;
      _verifyResult = null;
    });
    try {
      Map<String, dynamic> res;
      switch (_verifyType) {
        case 'SIGNATURE':
          res = await api.verifyDonorSignature(
            payload: _sigPayloadCtrl.text.trim(),
            signature: _sigHashCtrl.text.trim(),
          );
          break;
        case 'DONOR_ID':
          res = await api.verifyDonorId(_verifyCodeCtrl.text.trim());
          break;
        case 'VOLUNTEER_CERT':
          res = await api
              .verifyVolunteerCertificate(_verifyCodeCtrl.text.trim());
          break;
        case 'ORG_CERT':
          res = await api.verifyOrgCertificate(_verifyCodeCtrl.text.trim());
          break;
        default:
          res = await api.verifyCertificateCode(_verifyCodeCtrl.text.trim());
      }
      setState(() => _verifyResult = res);
    } on ApiException catch (e) {
      setState(() => _verifyError = e.message);
    } catch (e) {
      setState(() => _verifyError = 'Verification failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesState>();
    final locale = context.watch<LocaleState>();
    final api = context.read<EBloodApi>();
    final role = context.watch<AuthState>().role;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings, Accessibility & Tools'),
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          labelColor: AppTheme.crimson,
          indicatorColor: AppTheme.crimson,
          tabs: const [
            Tab(text: 'Appearance & Locale'),
            Tab(text: 'Privacy'),
            Tab(text: 'Activity & FAQ'),
            Tab(text: 'QR / Code Verifier'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // 1. Appearance, Accessibility, EN/NE, AD/BS
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SectionHeader(title: 'Theme Mode'),
              const SizedBox(height: 10),
              DashboardCard(
                padding: const EdgeInsets.all(14),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'light',
                      icon: Icon(Icons.light_mode_rounded),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: 'dark',
                      icon: Icon(Icons.dark_mode_rounded),
                      label: Text('Dark'),
                    ),
                    ButtonSegment(
                      value: 'system',
                      icon: Icon(Icons.brightness_auto_rounded),
                      label: Text('System'),
                    ),
                  ],
                  selected: {prefs.theme},
                  onSelectionChanged: (s) =>
                      prefs.update(api: api, theme: s.first),
                ),
              ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'Accessibility'),
              const SizedBox(height: 10),
              DashboardCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('High Contrast Borders & Text'),
                      subtitle: const Text('Improves legibility for low vision'),
                      value: prefs.highContrast,
                      activeThumbColor: AppTheme.crimson,
                      onChanged: (v) =>
                          prefs.update(api: api, highContrast: v),
                    ),
                    SwitchListTile(
                      title: const Text('Large Text Mode'),
                      value: prefs.largeText,
                      activeThumbColor: AppTheme.crimson,
                      onChanged: (v) => prefs.update(api: api, largeText: v),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Font Scale: ${prefs.fontScale.toStringAsFixed(2)}x',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Slider(
                            min: 0.85,
                            max: 1.45,
                            divisions: 12,
                            value: prefs.fontScale,
                            activeColor: AppTheme.crimson,
                            onChanged: (v) =>
                                prefs.update(api: api, fontScale: v),
                          ),
                        ],
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('Reduce Animations'),
                      value: prefs.reduceMotion,
                      activeThumbColor: AppTheme.crimson,
                      onChanged: (v) =>
                          prefs.update(api: api, reduceMotion: v),
                    ),
                    SwitchListTile(
                      title: const Text('Screen Reader Hints'),
                      value: prefs.screenReaderHints,
                      activeThumbColor: AppTheme.crimson,
                      onChanged: (v) =>
                          prefs.update(api: api, screenReaderHints: v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'Language & Calendar (AD / BS)'),
              const SizedBox(height: 10),
              DashboardCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(value: 'en', label: Text('English')),
                              ButtonSegment(value: 'ne', label: Text('नेपाली')),
                            ],
                            selected: {locale.locale.languageCode},
                            onSelectionChanged: (s) =>
                                locale.setLanguage(s.first, api: api),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'AD', label: Text('AD (Gregorian)')),
                        ButtonSegment(value: 'BS', label: Text('BS (Bikram Sambat)')),
                      ],
                      selected: {locale.dateFormatMode},
                      onSelectionChanged: (s) =>
                          locale.setDateFormatMode(s.first, api: api),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _dateInputCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Convert Date (YYYY-MM-DD)',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        DropdownButton<String>(
                          value: _dateDirection,
                          items: const [
                            DropdownMenuItem(value: 'AD', child: Text('AD->BS')),
                            DropdownMenuItem(value: 'BS', child: Text('BS->AD')),
                          ],
                          onChanged: (v) =>
                              setState(() => _dateDirection = v ?? 'AD'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _convertDate,
                          child: const Text('Convert'),
                        ),
                      ],
                    ),
                    if (_convertedDate != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Converted: $_convertedDate',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.crimson,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          // 2. Privacy Controls
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DashboardCard(
                padding: const EdgeInsets.all(16),
                child: _privacyLoading
                    ? const AppLoadingView(shimmer: false)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Privacy & Broadcast Visibility ($role)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SwitchListTile(
                            title: const Text('Share Live GPS Location'),
                            subtitle: const Text(
                                'Allows nearby blood requests & donor map routing'),
                            value: _shareLocation,
                            activeThumbColor: AppTheme.crimson,
                            onChanged: (v) =>
                                setState(() => _shareLocation = v),
                          ),
                          SwitchListTile(
                            title: const Text('Searchable by Hospitals'),
                            value: _searchableByHospitals,
                            activeThumbColor: AppTheme.crimson,
                            onChanged: (v) =>
                                setState(() => _searchableByHospitals = v),
                          ),
                          SwitchListTile(
                            title: const Text('Receive Emergency Broadcasts'),
                            value: _allowEmergencyBroadcast,
                            activeThumbColor: AppTheme.crimson,
                            onChanged: (v) =>
                                setState(() => _allowEmergencyBroadcast = v),
                          ),
                          SwitchListTile(
                            title: const Text('Appear on Donor Leaderboard'),
                            value: _showInLeaderboard,
                            activeThumbColor: AppTheme.crimson,
                            onChanged: (v) =>
                                setState(() => _showInLeaderboard = v),
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            label: 'Save Privacy Settings',
                            icon: Icons.verified_user_rounded,
                            onPressed: _savePrivacy,
                          ),
                        ],
                      ),
              ),
            ],
          ),

          // 3. Activity History & FAQ
          _loadingInfo
              ? const AppLoadingView(shimmer: true)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const SectionHeader(title: 'Recent Account Activity'),
                    const SizedBox(height: 8),
                    if (_activity.isEmpty)
                      const DashboardCard(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'No recent activity logs returned.',
                          style: TextStyle(color: AppTheme.muted),
                        ),
                      )
                    else
                      ..._activity.take(15).map(
                            (a) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: DashboardCard(
                                padding: const EdgeInsets.all(12),
                                child: ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.history_rounded,
                                      color: AppTheme.crimson),
                                  title: Text(
                                    (a['action'] ??
                                            a['title'] ??
                                            a['type'] ??
                                            'Activity')
                                        .toString(),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(
                                    '${a['description'] ?? a['details'] ?? ''} • ${locale.formatDateLabel((a['createdAt'] ?? a['created_at'])?.toString())}',
                                  ),
                                ),
                              ),
                            ),
                          ),
                    const SizedBox(height: 18),
                    SectionHeader(
                      title: locale.isNepali
                          ? 'बारम्बार सोधिने प्रश्न (FAQ)'
                          : 'Help & Frequently Asked Questions',
                    ),
                    const SizedBox(height: 8),
                    if (_faqs.isEmpty)
                      const DashboardCard(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Whole blood donors can donate every 90 days if healthy, aged 18-65, and weighing at least 50 kg.',
                          style: TextStyle(fontSize: 13.5),
                        ),
                      )
                    else
                      ..._faqs.map(
                        (f) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: DashboardCard(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: ExpansionTile(
                              title: Text(
                                (f['question'] ?? f['q'] ?? 'Question')
                                    .toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(4, 0, 4, 14),
                                  child: Text(
                                    (f['answer'] ?? f['a'] ?? '').toString(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

          // 4. Public / Cryptographic Verifier
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DashboardCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Tamper-Evident Identity & Certificate Verifier',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _verifyType,
                      decoration: const InputDecoration(
                        labelText: 'Verification Type',
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'CERTIFICATE',
                            child: Text('Donor Certificate Code')),
                        DropdownMenuItem(
                            value: 'SIGNATURE',
                            child: Text('Signed Donor QR Payload')),
                        DropdownMenuItem(
                            value: 'DONOR_ID', child: Text('Donor ID')),
                        DropdownMenuItem(
                            value: 'VOLUNTEER_CERT',
                            child: Text('NGO Volunteer Certificate')),
                        DropdownMenuItem(
                            value: 'ORG_CERT',
                            child: Text('Organization Member Certificate')),
                      ],
                      onChanged: (v) =>
                          setState(() => _verifyType = v ?? 'CERTIFICATE'),
                    ),
                    const SizedBox(height: 12),
                    if (_verifyType == 'SIGNATURE') ...[
                      AppTextField(
                        controller: _sigPayloadCtrl,
                        label: 'QR Payload',
                      ),
                      const SizedBox(height: 10),
                      AppTextField(
                        controller: _sigHashCtrl,
                        label: 'Cryptographic Signature',
                      ),
                    ] else
                      AppTextField(
                        controller: _verifyCodeCtrl,
                        label: 'Verification Code or Donor ID',
                        hint: 'e.g. EB-CERT-9021 or EB-000012',
                      ),
                    const SizedBox(height: 14),
                    AppButton(
                      label: 'Verify Authenticity',
                      icon: Icons.verified_rounded,
                      onPressed: _runVerification,
                    ),
                    if (_verifyError != null) ...[
                      const SizedBox(height: 12),
                      ApiErrorCard(
                        title: 'Verification Failed',
                        message: _verifyError!,
                      ),
                    ],
                    if (_verifyResult != null) ...[
                      const SizedBox(height: 14),
                      DashboardCard(
                        softRed: true,
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          _verifyResult.toString(),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
