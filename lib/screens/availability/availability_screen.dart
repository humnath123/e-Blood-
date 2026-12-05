import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  String _selectedGroup = 'ALL';
  String _selectedComponent = 'Whole Blood';
  List<LocationItem> _provinces = const [];
  List<LocationItem> _districts = const [];
  LocationItem? _province;
  LocationItem? _district;

  bool _networkMode = false;
  bool _surplusOnly = false;
  List<AvailabilityItem> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadLocations();
    _search();
  }

  Future<void> _loadLocations() async {
    try {
      final list = await context.read<EBloodApi>().getProvinces();
      if (mounted) setState(() => _provinces = list);
    } catch (_) {}
  }

  Future<void> _onProvinceChanged(LocationItem? p) async {
    setState(() {
      _province = p;
      _district = null;
      _districts = const [];
    });
    if (p == null) {
      _search();
      return;
    }
    try {
      final list = await context.read<EBloodApi>().getDistricts(p.id);
      if (mounted) setState(() => _districts = list);
    } catch (_) {}
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = context.read<EBloodApi>();
    final user = context.read<AuthState>().user;
    try {
      List<AvailabilityItem> list;
      if (_networkMode && context.read<AuthState>().isAuthenticated) {
        try {
          list = await api.searchNetworkStock(
            bloodGroup: _selectedGroup == 'ALL' ? null : _selectedGroup,
            component: _selectedComponent,
            latitude: user?.gpsLat,
            longitude: user?.gpsLng,
            surplusOnly: _surplusOnly,
          );
        } catch (_) {
          list = await api.searchBloodAvailability(
            bloodGroup: _selectedGroup == 'ALL' ? null : _selectedGroup,
            component: _selectedComponent,
            districtId: _district?.id,
          );
        }
      } else {
        list = await api.searchBloodAvailability(
          bloodGroup: _selectedGroup == 'ALL' ? null : _selectedGroup,
          component: _selectedComponent,
          districtId: _district?.id,
        );
      }
      if (mounted) setState(() => _items = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Search failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reserveUnits(AvailabilityItem item) async {
    final group =
        item.bloodGroup ?? (_selectedGroup == 'ALL' ? 'O+' : _selectedGroup);
    final comp = item.component ?? _selectedComponent;
    final unitsCtrl = TextEditingController(text: '1');

    final count = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reserve Units at ${item.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Blood Group: $group • $comp'),
            const SizedBox(height: 12),
            TextField(
              controller: unitsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Units to Reserve'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.of(ctx).pop(int.tryParse(unitsCtrl.text.trim())),
            child: const Text('Reserve'),
          ),
        ],
      ),
    );
    unitsCtrl.dispose();
    if (count == null || count <= 0 || !mounted) return;

    try {
      await context.read<EBloodApi>().reserveBloodBankStock(
            bloodBankId: item.bloodBankId,
            bloodGroup: group,
            component: comp,
            units: count,
          );
      if (mounted) {
        await SuccessAnimationDialog.show(
          context,
          title: 'Units Reserved',
          message: 'Reserved $count unit(s) of $group at ${item.name}.',
        );
        _search();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _subscribeAlert() async {
    final group = _selectedGroup == 'ALL' ? 'O+' : _selectedGroup;
    try {
      await context.read<EBloodApi>().subscribeAvailabilityAlert(
            bloodGroup: group,
            component: _selectedComponent,
            districtId: _district?.id,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Alert enabled: we will notify you when $group ($_selectedComponent) is restocked.',
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Map<String, int> _groupTotals() {
    final map = <String, int>{for (final g in AppConfig.bloodGroups) g: 0};
    for (final item in _items) {
      final g = item.bloodGroup;
      if (g != null && map.containsKey(g)) {
        map[g] = (map[g] ?? 0) + item.availableUnits;
      }
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = context.watch<AuthState>().isAuthenticated;
    final groups = ['ALL', ...AppConfig.bloodGroups];
    final totals = _groupTotals();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Blood & Network Stock'),
        actions: [
          if (isAuthenticated)
            IconButton(
              tooltip: 'Notify Me on Restock',
              onPressed: _subscribeAlert,
              icon: const Icon(Icons.notifications_active_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: isDark ? AppTheme.darkSurface : Colors.white,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isAuthenticated) ...[
                  Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                                value: false, label: Text('Public Stock')),
                            ButtonSegment(
                                value: true, label: Text('Connected Network')),
                          ],
                          selected: {_networkMode},
                          onSelectionChanged: (s) {
                            setState(() => _networkMode = s.first);
                            _search();
                          },
                        ),
                      ),
                      if (_networkMode) ...[
                        const SizedBox(width: 8),
                        FilterChip(
                          label: const Text('Surplus'),
                          selected: _surplusOnly,
                          onSelected: (v) {
                            setState(() => _surplusOnly = v);
                            _search();
                          },
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: groups.map((g) {
                      final selected = _selectedGroup == g;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            g,
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : (isDark ? Colors.white : AppTheme.navy),
                            ),
                          ),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _selectedGroup = g);
                            _search();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedComponent,
                        decoration: const InputDecoration(
                          labelText: 'Component',
                          isDense: true,
                        ),
                        items: AppConfig.bloodComponents
                            .map((c) =>
                                DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _selectedComponent = v);
                            _search();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<LocationItem?>(
                        initialValue: _province,
                        decoration: const InputDecoration(
                          labelText: 'Province',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<LocationItem?>(
                            value: null,
                            child: Text('All Nepal'),
                          ),
                          ..._provinces.map(
                            (p) => DropdownMenuItem<LocationItem?>(
                              value: p,
                              child: Text(p.name),
                            ),
                          ),
                        ],
                        onChanged: _onProvinceChanged,
                      ),
                    ),
                  ],
                ),
                if (_districts.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<LocationItem?>(
                    initialValue: _district,
                    decoration: const InputDecoration(
                      labelText: 'District Filter',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<LocationItem?>(
                        value: null,
                        child: Text('All Districts'),
                      ),
                      ..._districts.map(
                        (d) => DropdownMenuItem<LocationItem?>(
                          value: d,
                          child: Text(d.name),
                        ),
                      ),
                    ],
                    onChanged: (d) {
                      setState(() => _district = d);
                      _search();
                    },
                  ),
                ],
              ],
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
                          message: _error!,
                          onRetry: _search,
                        ),
                      )
                    : _items.isEmpty
                        ? EmptyStateWidget(
                            icon: Icons.bloodtype_outlined,
                            title: 'No Matching Stock Available',
                            subtitle:
                                'Subscribe to restock alerts or try another blood group.',
                            actionLabel: isAuthenticated
                                ? 'Notify Me When Available'
                                : 'Refresh',
                            onAction:
                                isAuthenticated ? _subscribeAlert : _search,
                          )
                        : RefreshIndicator(
                            onRefresh: _search,
                            child: ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                if (_selectedGroup == 'ALL') ...[
                                  const SectionHeader(title: 'Group Summary'),
                                  const SizedBox(height: 10),
                                  GridView.count(
                                    crossAxisCount: 4,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    mainAxisSpacing: 8,
                                    crossAxisSpacing: 8,
                                    childAspectRatio: 0.78,
                                    children: totals.entries
                                        .map(
                                          (e) => BloodGroupCard(
                                            bloodGroup: e.key,
                                            units: e.value,
                                            onTap: () {
                                              setState(
                                                  () => _selectedGroup = e.key);
                                              _search();
                                            },
                                          ),
                                        )
                                        .toList(),
                                  ),
                                  const SizedBox(height: 18),
                                ],
                                SectionHeader(
                                  title: _networkMode
                                      ? 'Connected Network Facilities'
                                      : 'Verified Blood Banks',
                                ),
                                const SizedBox(height: 10),
                                ..._items.asMap().entries.map(
                                      (entry) {
                                        final item = entry.value;
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 10),
                                          child: AnimatedStaggerEntrance(
                                            index: entry.key,
                                            child: DashboardCard(
                                              padding: const EdgeInsets.all(15),
                                              child: Row(
                                                children: [
                                                  BloodGroupBadge(
                                                    bloodGroup:
                                                        item.bloodGroup ??
                                                            _selectedGroup,
                                                    large: true,
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            Expanded(
                                                              child: Text(
                                                                item.name,
                                                                style:
                                                                    const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w800,
                                                                  fontSize: 15,
                                                                ),
                                                              ),
                                                            ),
                                                            if (item.isSurplus)
                                                              const StatusBadge(
                                                                  status:
                                                                      'SURPLUS'),
                                                          ],
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        Text(
                                                          '${item.component ?? _selectedComponent} • ${item.availableUnits} units available',
                                                          style:
                                                              const TextStyle(
                                                            color: AppTheme
                                                                .success,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            fontSize: 12.5,
                                                          ),
                                                        ),
                                                        if (item.district !=
                                                                null ||
                                                            item.phone != null ||
                                                            item.distanceKm !=
                                                                null)
                                                          Text(
                                                            [
                                                              if (item.district !=
                                                                  null)
                                                                item.district!,
                                                              if (item.distanceKm !=
                                                                  null)
                                                                '${item.distanceKm!.toStringAsFixed(1)} km',
                                                              if (item.phone !=
                                                                  null)
                                                                item.phone!,
                                                            ].join(' • '),
                                                            style:
                                                                const TextStyle(
                                                              color: AppTheme
                                                                  .muted,
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                  if (isAuthenticated)
                                                    AppButton(
                                                      label: 'Reserve',
                                                      fullWidth: false,
                                                      height: 40,
                                                      variant:
                                                          AppButtonVariant.navy,
                                                      onPressed: () =>
                                                          _reserveUnits(item),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      },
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
