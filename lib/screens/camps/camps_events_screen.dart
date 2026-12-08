import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../services/locale_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class CampsEventsScreen extends StatefulWidget {
  const CampsEventsScreen({super.key});

  @override
  State<CampsEventsScreen> createState() => _CampsEventsScreenState();
}

class _CampsEventsScreenState extends State<CampsEventsScreen> {
  final _searchCtrl = TextEditingController();
  List<CampEventModel> _camps = const [];
  List<CampEventModel> _publicEvents = const [];
  List<Map<String, dynamic>> _calendarItems = const [];
  String _selectedCategory = 'ALL';
  int _mode = 0; // 0: Camps, 1: Events, 2: Calendar
  bool _loading = true;
  String? _error;

  static const List<String> _categories = [
    'ALL',
    'CAMP',
    'DRIVE',
    'AWARENESS',
    'EMERGENCY',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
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
        api.getCamps().catchError((_) => <CampEventModel>[]),
        api
            .getEvents(
              category: _selectedCategory == 'ALL' ? null : _selectedCategory,
              search: _searchCtrl.text.trim().isEmpty
                  ? null
                  : _searchCtrl.text.trim(),
            )
            .catchError((_) => <CampEventModel>[]),
        api.getCampsCalendar().catchError((_) => <Map<String, dynamic>>[]),
      ]);
      if (mounted) {
        setState(() {
          _camps = results[0] as List<CampEventModel>;
          _publicEvents = results[1] as List<CampEventModel>;
          _calendarItems = results[2] as List<Map<String, dynamic>>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to load camps: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleJoin(CampEventModel camp) async {
    final api = context.read<EBloodApi>();
    try {
      if (_mode == 1) {
        if (camp.isJoined) {
          await api.cancelEventRegistration(camp.id);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text('Registration cancelled for ${camp.title}.')),
            );
          }
        } else {
          await api.registerForEvent(camp.id);
          if (mounted) {
            await SuccessAnimationDialog.show(
              context,
              title: 'Event Registered',
              message: 'You are registered for ${camp.title}.',
            );
          }
        }
      } else {
        if (camp.isJoined) {
          try {
            await api.unregisterFromCamp(camp.id);
          } catch (_) {
            await api.leaveCamp(camp.id);
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('You left ${camp.title}.')),
            );
          }
        } else {
          try {
            await api.registerForCamp(camp.id);
          } catch (_) {
            await api.joinCamp(camp.id);
          }
          if (mounted) {
            await SuccessAnimationDialog.show(
              context,
              title: 'Registration Confirmed',
              message: 'You are registered for ${camp.title}.',
            );
          }
        }
      }
      if (mounted) _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _openCreateCampDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final venueCtrl = TextEditingController();
    final districtCtrl = TextEditingController(text: 'Kathmandu');
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd')
          .format(DateTime.now().add(const Duration(days: 5))),
    );
    final descCtrl = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Publish Blood Donation Event'),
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
                TextFormField(
                  controller: venueCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Venue / Address'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter venue address'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: districtCtrl,
                  decoration: const InputDecoration(labelText: 'District'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter district'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: dateCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Date (YYYY-MM-DD)'),
                  validator: (v) => DateTime.tryParse((v ?? '').trim()) == null
                      ? 'Use YYYY-MM-DD'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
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
                await context.read<EBloodApi>().createCamp({
                  'title': titleCtrl.text.trim(),
                  'venue': venueCtrl.text.trim(),
                  'address': venueCtrl.text.trim(),
                  'district': districtCtrl.text.trim(),
                  'date': dateCtrl.text.trim(),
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
            child: const Text('Publish'),
          ),
        ],
      ),
    );

    titleCtrl.dispose();
    venueCtrl.dispose();
    districtCtrl.dispose();
    dateCtrl.dispose();
    descCtrl.dispose();

    if (created == true && mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Event Published',
        message: 'Community donors can now discover and RSVP to your camp.',
      );
      if (mounted) _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    final locale = context.watch<LocaleState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canCreate = user != null &&
        (user.role == 'NGO' ||
            user.role == 'ORGANIZATION' ||
            user.role == 'HOSPITAL' ||
            user.role == 'BLOOD_BANK' ||
            user.role == 'ADMIN') &&
        !user.isLimitedAccount;

    final q = _searchCtrl.text.trim().toLowerCase();
    final sourceList = _mode == 1 ? _publicEvents : _camps;
    final filtered = sourceList.where((c) {
      if (q.isEmpty) return true;
      return c.title.toLowerCase().contains(q) ||
          (c.district ?? '').toLowerCase().contains(q) ||
          (c.venue ?? '').toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.crimson,
        foregroundColor: Colors.white,
        title: const Text(
          'Blood Camps & Events',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.crimson,
              foregroundColor: Colors.white,
              onPressed: _openCreateCampDialog,
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('Create Event'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Search camp title, venue, or district...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              _load();
                            },
                            icon: const Icon(Icons.clear_rounded),
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _load(),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text('Camps (${_camps.length})'),
                        selected: _mode == 0,
                        selectedColor: AppTheme.crimson,
                        labelStyle: TextStyle(
                          color: _mode == 0
                              ? Colors.white
                              : (isDark ? Colors.white : AppTheme.navy),
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _mode = 0),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('Events (${_publicEvents.length})'),
                        selected: _mode == 1,
                        selectedColor: AppTheme.crimson,
                        labelStyle: TextStyle(
                          color: _mode == 1
                              ? Colors.white
                              : (isDark ? Colors.white : AppTheme.navy),
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _mode = 1),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Calendar'),
                        selected: _mode == 2,
                        selectedColor: AppTheme.crimson,
                        labelStyle: TextStyle(
                          color: _mode == 2
                              ? Colors.white
                              : (isDark ? Colors.white : AppTheme.navy),
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _mode = 2),
                      ),
                    ],
                  ),
                ),
                if (_mode == 1) ...[
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((cat) {
                        final active = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(cat),
                            selected: active,
                            selectedColor: AppTheme.navy,
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                              color: active
                                  ? Colors.white
                                  : (isDark ? Colors.white : AppTheme.navy),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (_) {
                              setState(() => _selectedCategory = cat);
                              _load();
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const AppLoadingView(shimmer: true)
                : _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: AppErrorBanner(message: _error!, onRetry: _load),
                      )
                    : _mode == 2
                        ? _buildCalendarList(locale)
                        : filtered.isEmpty
                            ? const EmptyStateWidget(
                                icon: Icons.event_available_rounded,
                                title: 'No Matching Camps',
                                subtitle:
                                    'Check back soon or adjust your search query for Nepal blood drives.',
                              )
                            : RefreshIndicator(
                                onRefresh: _load,
                                child: ListView.separated(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 10, 16, 88),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) {
                                    final camp = filtered[index];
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
                                                  width: 46,
                                                  height: 46,
                                                  decoration: BoxDecoration(
                                                    color:
                                                        AppTheme.crimsonLight,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            14),
                                                  ),
                                                  child: const Icon(
                                                    Icons.campaign_rounded,
                                                    color: AppTheme.crimson,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        camp.title,
                                                        style: const TextStyle(
                                                          fontSize: 15.5,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                      if (camp.date != null)
                                                        Text(
                                                          locale
                                                              .formatDateLabel(
                                                                  camp.date),
                                                          style:
                                                              const TextStyle(
                                                            color:
                                                                AppTheme.crimson,
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                                StatusBadge(
                                                    status: camp.status),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            if (camp.venue != null ||
                                                camp.district != null)
                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.location_on_outlined,
                                                    size: 16,
                                                    color: AppTheme.muted,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: Text(
                                                      [
                                                        if (camp.venue != null)
                                                          camp.venue!,
                                                        if (camp.district !=
                                                            null)
                                                          camp.district!,
                                                      ].join(', '),
                                                      style: const TextStyle(
                                                        color: AppTheme.muted,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            if (camp.description != null &&
                                                camp.description!
                                                    .isNotEmpty) ...[
                                              const SizedBox(height: 8),
                                              Text(
                                                camp.description!,
                                                style: const TextStyle(
                                                    fontSize: 13),
                                              ),
                                            ],
                                            const SizedBox(height: 14),
                                            AppButton(
                                              label: camp.isJoined
                                                  ? 'Joined • Tap to Leave'
                                                  : 'Register for Event',
                                              icon: camp.isJoined
                                                  ? Icons
                                                      .check_circle_outline_rounded
                                                  : Icons
                                                      .volunteer_activism_rounded,
                                              variant: camp.isJoined
                                                  ? AppButtonVariant.outline
                                                  : AppButtonVariant.primary,
                                              height: 44,
                                              onPressed: () =>
                                                  _toggleJoin(camp),
                                            ),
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
    );
  }

  Widget _buildCalendarList(LocaleState locale) {
    final items = _calendarItems.isNotEmpty
        ? _calendarItems
        : _camps
            .map((c) => {
                  'title': c.title,
                  'date': c.date,
                  'venue': c.venue,
                  'district': c.district,
                  'status': c.status,
                })
            .toList();

    if (items.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.calendar_month_outlined,
        title: 'No Scheduled Dates',
        subtitle: 'Upcoming camp calendar dates will display here.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 88),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final item = items[idx];
        final dateStr =
            (item['date'] ?? item['camp_date'] ?? item['event_date'])
                ?.toString();
        return DashboardCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.crimsonLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        color: AppTheme.crimson, size: 18),
                    const SizedBox(height: 4),
                    Text(
                      locale.formatDateLabel(dateStr),
                      style: const TextStyle(
                        color: AppTheme.crimson,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (item['title'] ?? 'Donation Camp').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${item['venue'] ?? ''} ${item['district'] ?? ''}'.trim(),
                      style:
                          const TextStyle(color: AppTheme.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              StatusBadge(status: (item['status'] ?? 'SCHEDULED').toString()),
            ],
          ),
        );
      },
    );
  }
}
