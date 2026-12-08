import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class DeliveriesScreen extends StatefulWidget {
  const DeliveriesScreen({super.key});

  @override
  State<DeliveriesScreen> createState() => _DeliveriesScreenState();
}

class _DeliveriesScreenState extends State<DeliveriesScreen> {
  List<DeliveryModel> _deliveries = const [];
  String? _statusFilter;
  bool _loading = true;
  String? _error;

  static const List<String> _statuses = [
    'ASSIGNED',
    'PICKED_UP',
    'ON_THE_WAY',
    'DELIVERED',
    'FAILED',
  ];

  static const List<Map<String, dynamic>> _gpsPresets = [
    {'name': 'Kathmandu', 'lat': 27.7172, 'lng': 85.3240},
    {'name': 'Patan / Lalitpur', 'lat': 27.6644, 'lng': 85.3188},
    {'name': 'Bhaktapur', 'lat': 27.6710, 'lng': 85.4298},
    {'name': 'Pokhara', 'lat': 28.2096, 'lng': 83.9856},
    {'name': 'Chitwan', 'lat': 27.5291, 'lng': 84.3542},
  ];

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
    try {
      final list =
          await context.read<EBloodApi>().getDeliveries(status: _statusFilter);
      if (mounted) setState(() => _deliveries = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to load deliveries: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createDelivery() async {
    final formKey = GlobalKey<FormState>();
    final driverNameCtrl = TextEditingController();
    final driverPhoneCtrl = TextEditingController();
    final requestIdCtrl = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Assign Cold-Chain Delivery'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: driverNameCtrl,
                decoration: const InputDecoration(labelText: 'Driver Name'),
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? 'Enter driver name' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: driverPhoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Driver Phone'),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (!RegExp(r'^[0-9+\-\s]{7,15}$').hasMatch(s)) {
                    return 'Enter valid phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: requestIdCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Blood Request ID (Optional)',
                ),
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
                await context.read<EBloodApi>().createDelivery({
                  'driver_name': driverNameCtrl.text.trim(),
                  'driver_phone': driverPhoneCtrl.text.trim(),
                  if (int.tryParse(requestIdCtrl.text.trim()) != null)
                    'request_id': int.parse(requestIdCtrl.text.trim()),
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Assign'),
          ),
        ],
      ),
    );

    driverNameCtrl.dispose();
    driverPhoneCtrl.dispose();
    requestIdCtrl.dispose();

    if (created == true && mounted) {
      await SuccessAnimationDialog.show(
        context,
        title: 'Courier Assigned',
        message: 'Cold-chain courier dispatch created with verification code.',
      );
      if (mounted) _load();
    }
  }

  Future<void> _updateStatus(DeliveryModel d) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Update Delivery #${d.id}'),
        children: _statuses
            .map(
              (s) => SimpleDialogOption(
                onPressed: () => Navigator.of(ctx).pop(s),
                child: Row(
                  children: [
                    Icon(
                      s == d.status
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: AppTheme.crimson,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(s.replaceAll('_', ' ')),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
    if (selected == null || !mounted) return;
    try {
      await context.read<EBloodApi>().updateDeliveryStatus(d.id, selected);
      if (mounted) _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _logTemperature(DeliveryModel d) async {
    final formKey = GlobalKey<FormState>();
    final tempCtrl = TextEditingController(text: '4.0');
    final value = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cold-Chain Log (#${d.id})'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: tempCtrl,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: const InputDecoration(
              labelText: 'Box Temperature (°C)',
              helperText: 'Safe storage range: 2.0°C – 6.0°C',
            ),
            validator: (v) {
              final n = double.tryParse((v ?? '').trim());
              if (n == null || n < -40 || n > 60) {
                return 'Enter valid temperature (-40 to 60°C)';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              Navigator.of(ctx).pop(double.tryParse(tempCtrl.text.trim()));
            },
            child: const Text('Log Reading'),
          ),
        ],
      ),
    );
    tempCtrl.dispose();
    if (value == null || !mounted) return;
    try {
      await context.read<EBloodApi>().postDeliveryTemperature(d.id, value);
      if (mounted) {
        final safe = value >= 2.0 && value <= 6.0;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              safe
                  ? 'Recorded $value°C (within safe cold-chain range).'
                  : 'Recorded $value°C — WARNING: outside 2–6°C blood safety range!',
            ),
          ),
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

  Future<void> _postDriverLocation(DeliveryModel d) async {
    final latCtrl = TextEditingController(text: '27.7172');
    final lngCtrl = TextEditingController(text: '85.3240');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update Courier GPS (#${d.id})'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Active deliveries (Picked Up / On The Way) accept live GPS pings:',
                style: TextStyle(fontSize: 12, color: AppTheme.muted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _gpsPresets
                    .map(
                      (p) => ActionChip(
                        label: Text(p['name'] as String),
                        onPressed: () {
                          latCtrl.text = '${p['lat']}';
                          lngCtrl.text = '${p['lng']}';
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: latCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Latitude'),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  if (n == null || n < -90 || n > 90) return 'Invalid latitude';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: lngCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Longitude'),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  if (n == null || n < -180 || n > 180) return 'Invalid longitude';
                  return null;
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
                await context.read<EBloodApi>().postDeliveryLocation(
                      d.id,
                      double.parse(latCtrl.text.trim()),
                      double.parse(lngCtrl.text.trim()),
                    );
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: const Text('Send GPS Ping'),
          ),
        ],
      ),
    );

    latCtrl.dispose();
    lngCtrl.dispose();

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Live GPS recorded for Delivery #${d.id}.')),
      );
    }
  }

  Future<void> _openDeliveryInspector(DeliveryModel delivery) async {
    final api = context.read<EBloodApi>();
    DeliveryModel detailed = delivery;
    Map<String, dynamic>? liveLoc;
    try {
      detailed = await api.getDeliveryDetail(delivery.id);
    } catch (_) {}
    try {
      liveLoc = await api.getDeliveryLocation(delivery.id);
    } catch (_) {}

    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Delivery #${detailed.id}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                  StatusBadge(status: detailed.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Driver: ${detailed.driverName ?? 'Unassigned'}'
                '${detailed.driverPhone != null ? ' • ${detailed.driverPhone}' : ''}'
                '${detailed.deliveryCode != null ? ' • Code: ${detailed.deliveryCode}' : ''}',
                style: const TextStyle(fontSize: 13, color: AppTheme.muted),
              ),
              const SizedBox(height: 14),
              DashboardCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.my_location_rounded, color: AppTheme.crimson),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        liveLoc != null
                            ? 'Live GPS: ${liveLoc['lat']}, ${liveLoc['lng']}\nUpdated: ${liveLoc['recorded_at'] ?? 'Recent'}'
                            : 'No live GPS ping (only active when Picked Up or On The Way).',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const SectionHeader(title: 'Cold-Chain Temperature Readings'),
              const SizedBox(height: 8),
              if (detailed.temperatureLog.isEmpty)
                const Text(
                  'No temperature readings logged yet.',
                  style: TextStyle(color: AppTheme.muted, fontSize: 13),
                )
              else
                ...detailed.temperatureLog.reversed.take(8).map((entry) {
                  final map = entry is Map ? entry : {'value': entry};
                  final temp = double.tryParse('${map['value']}') ?? 0.0;
                  final safe = temp >= 2.0 && temp <= 6.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.thermostat_rounded,
                          size: 18,
                          color: safe ? AppTheme.success : AppTheme.danger,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$temp°C',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: safe ? AppTheme.navy : AppTheme.danger,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${map['at'] ?? ''}'.split('.').first,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.crimson,
        foregroundColor: Colors.white,
        title: const Text(
          'Blood Transport & Cold-Chain',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.crimson,
        foregroundColor: Colors.white,
        onPressed: _createDelivery,
        icon: const Icon(Icons.local_shipping_rounded),
        label: const Text('Assign Delivery'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _statusFilter == null,
                  selectedColor: AppTheme.crimson,
                  labelStyle: TextStyle(
                    color: _statusFilter == null ? Colors.white : AppTheme.navy,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) {
                    setState(() => _statusFilter = null);
                    _load();
                  },
                ),
                const SizedBox(width: 8),
                ..._statuses.map((s) {
                  final active = _statusFilter == s;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(s.replaceAll('_', ' ')),
                      selected: active,
                      selectedColor: AppTheme.crimson,
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : AppTheme.navy,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) {
                        setState(() => _statusFilter = active ? null : s);
                        _load();
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const AppLoadingView(message: 'Loading active deliveries...')
                : _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: AppErrorBanner(message: _error!, onRetry: _load),
                      )
                    : _deliveries.isEmpty
                        ? AppEmptyView(
                            icon: Icons.local_shipping_outlined,
                            title: 'No Deliveries Yet',
                            subtitle:
                                'Assign a blood courier to track GPS status and cold-chain temperature.',
                            actionLabel: 'Assign Delivery',
                            onAction: _createDelivery,
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 12, 16, 88),
                              itemCount: _deliveries.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final d = _deliveries[index];
                                final isActive = d.status == 'PICKED_UP' ||
                                    d.status == 'ON_THE_WAY';
                                return AnimatedStaggerEntrance(
                                  index: index,
                                  child: DashboardCard(
                                    onTap: () => _openDeliveryInspector(d),
                                    padding: const EdgeInsets.all(16),
                                    borderColor: isActive
                                        ? AppTheme.crimson.withAlpha(90)
                                        : AppTheme.border,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: AppTheme.crimsonLight,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: const Icon(
                                                Icons.local_shipping_rounded,
                                                color: AppTheme.crimson,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Text(
                                                        'Delivery #${d.id}',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontSize: 15,
                                                          color: AppTheme.navy,
                                                        ),
                                                      ),
                                                      if (isActive) ...[
                                                        const SizedBox(width: 8),
                                                        const PulseBeacon(
                                                          color: AppTheme.crimson,
                                                          size: 7,
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                  Text(
                                                    '${d.driverName ?? 'Unassigned'}'
                                                    '${d.driverPhone != null ? ' (${d.driverPhone})' : ''}'
                                                    '${d.deliveryCode != null ? ' • Code ${d.deliveryCode}' : ''}',
                                                    style: const TextStyle(
                                                      color: AppTheme.muted,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            StatusBadge(status: d.status),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          'Cold-Chain Logs: ${d.temperatureLog.length} reading(s) • Tap card for live GPS & history',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.muted,
                                          ),
                                        ),
                                        const Divider(height: 20),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          alignment: WrapAlignment.end,
                                          children: [
                                            if (isActive)
                                              OutlinedButton.icon(
                                                onPressed: () =>
                                                    _postDriverLocation(d),
                                                icon: const Icon(
                                                  Icons.my_location_rounded,
                                                  size: 16,
                                                ),
                                                label: const Text('Send GPS'),
                                              ),
                                            OutlinedButton.icon(
                                              onPressed: () =>
                                                  _logTemperature(d),
                                              icon: const Icon(
                                                Icons.thermostat_rounded,
                                                size: 16,
                                              ),
                                              label: const Text('Log °C'),
                                            ),
                                            ElevatedButton(
                                              onPressed: () => _updateStatus(d),
                                              child: const Text('Update Status'),
                                            ),
                                          ],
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
}
