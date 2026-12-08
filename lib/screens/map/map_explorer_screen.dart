import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fmap;
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../availability/availability_screen.dart';
import '../requests/sos_request_dialog.dart';

class _CityHub {
  final String name;
  final double lat;
  final double lng;
  const _CityHub(this.name, this.lat, this.lng);
}

enum _PinCategory { donor, bloodBank, hospital, event }

class _MapMarkerItem {
  final String id;
  final _PinCategory category;
  final String title;
  final String subtitle;
  final double lat;
  final double lng;
  final double? distanceKm;
  final String? badgeText;
  final Map<String, dynamic> raw;

  const _MapMarkerItem({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.lat,
    required this.lng,
    this.distanceKm,
    this.badgeText,
    required this.raw,
  });
}

class MapExplorerScreen extends StatefulWidget {
  const MapExplorerScreen({super.key});

  @override
  State<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends State<MapExplorerScreen>
    with SingleTickerProviderStateMixin {
  static const List<_CityHub> _nepalHubs = [
    _CityHub('Kathmandu', 27.7172, 85.3240),
    _CityHub('Lalitpur', 27.6588, 85.3247),
    _CityHub('Bhaktapur', 27.6710, 85.4298),
    _CityHub('Pokhara', 28.2096, 83.9856),
    _CityHub('Chitwan', 27.6833, 84.4333),
    _CityHub('Biratnagar', 26.4525, 87.2718),
    _CityHub('Dharan', 26.8065, 87.2846),
    _CityHub('Butwal', 27.7006, 83.4484),
    _CityHub('Birgunj', 27.0104, 84.8777),
    _CityHub('Janakpur', 26.7288, 85.9263),
    _CityHub('Nepalgunj', 28.0500, 81.6167),
    _CityHub('Dhangadhi', 28.6833, 80.6000),
  ];

  late final TabController _tabCtrl;
  final fmap.MapController _mapController = fmap.MapController();
  double _currentZoom = 12.0;

  List<Map<String, dynamic>> _hospitals = const [];
  List<Map<String, dynamic>> _bloodBanks = const [];
  List<CampEventModel> _events = const [];
  List<Map<String, dynamic>> _nearbyDonors = const [];
  List<BloodRequestModel> _myRequests = const [];

  String? _bloodGroupFilter;
  double _radiusKm = 35;
  double _originLat = 27.7172;
  double _originLng = 85.3240;
  String _selectedHubName = 'Kathmandu';

  bool _showDonors = true;
  bool _showBanks = true;
  bool _showHospitals = true;
  bool _showEvents = true;

  _MapMarkerItem? _selectedMarker;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);

    final user = context.read<AuthState>().user;
    if (user?.gpsLat != null && user?.gpsLng != null) {
      _originLat = user!.gpsLat!;
      _originLng = user.gpsLng!;
      _selectedHubName = user.district ?? 'My Pinned Location';
    } else if (user?.district != null && user!.district!.isNotEmpty) {
      final matched = _matchCityCoords(user.district!);
      if (matched != null) {
        _originLat = matched.lat;
        _originLng = matched.lng;
        _selectedHubName = matched.name;
      }
    }
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  _CityHub? _matchCityCoords(String text) {
    final lower = text.toLowerCase();
    for (final h in _nepalHubs) {
      if (lower.contains(h.name.toLowerCase())) return h;
    }
    return null;
  }

  double _haversine(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLon = (lon2 - lon1) * math.pi / 180;
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return r * 2 * math.asin(math.sqrt(a));
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = context.read<EBloodApi>();
    try {
      final results = await Future.wait([
        api.getApprovedHospitals().catchError((_) => <Map<String, dynamic>>[]),
        api.getApprovedBloodBanks().catchError((_) => <Map<String, dynamic>>[]),
        api.getCamps().catchError((_) => <CampEventModel>[]),
        api
            .findNearbyDonors(
              bloodGroup: _bloodGroupFilter,
              maxDistanceKm: _radiusKm,
              latitude: _originLat,
              longitude: _originLng,
            )
            .catchError((_) => <Map<String, dynamic>>[]),
        api.getMyBloodRequests().catchError((_) => <BloodRequestModel>[]),
      ]);

      if (!mounted) return;
      setState(() {
        _hospitals = results[0] as List<Map<String, dynamic>>;
        _bloodBanks = results[1] as List<Map<String, dynamic>>;
        _events = results[2] as List<CampEventModel>;
        _nearbyDonors = results[3] as List<Map<String, dynamic>>;
        _myRequests = results[4] as List<BloodRequestModel>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _refreshNearbyDonors() async {
    try {
      List<Map<String, dynamic>> list = [];
      try {
        list = await context.read<EBloodApi>().findNearbyDonors(
          bloodGroup: _bloodGroupFilter,
          maxDistanceKm: _radiusKm,
          latitude: _originLat,
          longitude: _originLng,
        );
      } catch (_) {}

      if (list.isEmpty) {
        final netMap = await context.read<EBloodApi>().getDonorNetworkMap();
        if (_bloodGroupFilter != null) {
          list = netMap
              .where((d) => (d['blood_group'] ?? '') == _bloodGroupFilter)
              .toList();
        } else {
          list = netMap;
        }
      }

      if (mounted) {
        setState(() => _nearbyDonors = list);
      }
    } catch (_) {}
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;
      Position pos = await Geolocator.getCurrentPosition();
      setState(() {
        _originLat = pos.latitude;
        _originLng = pos.longitude;
        _selectedHubName = 'Current Location';
      });
      _mapController.move(LatLng(_originLat, _originLng), 13);
      _refreshNearbyDonors();
    } catch (_) {}
  }

  Future<void> _saveMyMapPin() async {
    final api = context.read<EBloodApi>();
    final auth = context.read<AuthState>();
    try {
      await api.updateMyLocation(
        latitude: _originLat,
        longitude: _originLng,
        district: _selectedHubName,
      );
      await auth.refreshProfile();
      if (!mounted) return;
      await SuccessAnimationDialog.show(
        context,
        title: 'Location Saved!',
        subtitle: 'Your active radar coordinates are updated.',
      );
      _refreshNearbyDonors();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  void _openPinPickerDialog() {
    final latCtrl = TextEditingController(text: '$_originLat');
    final lngCtrl = TextEditingController(text: '$_originLng');
    String pickedHub = _selectedHubName;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          title: const Text(
            'Select Radar Center & Scan Hub',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.navy),
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Choose a prominent city hub or enter exact GPS coordinates for blood radar scanning:',
                    style: TextStyle(fontSize: 13, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _nepalHubs.any((h) => h.name == pickedHub)
                        ? pickedHub
                        : 'Kathmandu',
                    decoration: const InputDecoration(
                      labelText: 'Nepal City Hub',
                    ),
                    items: _nepalHubs
                        .map(
                          (h) => DropdownMenuItem(
                            value: h.name,
                            child: Text(
                              '${h.name} (${h.lat.toStringAsFixed(2)}, ${h.lng.toStringAsFixed(2)})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() {
                          pickedHub = v;
                          final match = _nepalHubs.firstWhere(
                            (h) => h.name == v,
                          );
                          latCtrl.text = '${match.lat}';
                          lngCtrl.text = '${match.lng}';
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: latCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Latitude',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: lngCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Longitude',
                          ),
                        ),
                      ),
                    ],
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
            OutlinedButton(
              onPressed: () async {
                await _getCurrentLocation();
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Use GPS'),
            ),
            ElevatedButton(
              onPressed: () {
                final lat = double.tryParse(latCtrl.text.trim());
                final lng = double.tryParse(lngCtrl.text.trim());
                if (lat != null && lng != null) {
                  setState(() {
                    _originLat = lat;
                    _originLng = lng;
                    _selectedHubName = pickedHub;
                    _selectedMarker = null;
                  });
                  Navigator.of(ctx).pop();
                  _mapController.move(LatLng(lat, lng), 13);
                  _saveMyMapPin();
                }
              },
              child: const Text('Save & Scan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _inviteDonorFlow(Map<String, dynamic> donor) async {
    final donorId =
        int.tryParse('${donor['id'] ?? donor['user_id'] ?? 0}') ?? 0;
    final donorName = (donor['full_name'] ?? 'Donor').toString();
    final donorGroup = (donor['blood_group'] ?? _bloodGroupFilter ?? 'O+')
        .toString();
    final donorDistrict = (donor['district'] ?? _selectedHubName).toString();

    if (donorId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid donor record selected.')),
      );
      return;
    }

    final api = context.read<EBloodApi>();
    int? selectedReqId;
    bool createNewReq = false;
    final patientCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final hospitalNameCtrl = TextEditingController(text: _selectedHubName);
    String component = 'Whole Blood';
    String urgency = 'EMERGENCY';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          title: Text(
            'Invite $donorName ($donorGroup)',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppTheme.navy,
            ),
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.crimsonLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Distance: ${donor['distance_km'] ?? '-'} km away • $donorDistrict',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.crimson,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_myRequests.isNotEmpty) ...[
                    DropdownButtonFormField<int?>(
                      value: selectedReqId,
                      decoration: const InputDecoration(
                        labelText: 'Link Existing Blood Request',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('-- Create New Request --'),
                        ),
                        ..._myRequests.map(
                          (r) => DropdownMenuItem(
                            value: r.id,
                            child: Text(
                              'Req #${r.id} • ${r.bloodGroup} (${r.unitsRequested} units)',
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setDialogState(() {
                        selectedReqId = v;
                        createNewReq = v == null;
                      }),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (selectedReqId == null) ...[
                    TextField(
                      controller: patientCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Patient Name',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Contact Phone Number',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: hospitalNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Hospital Name',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: component,
                      decoration: const InputDecoration(
                        labelText: 'Blood Component',
                      ),
                      items: AppConfig.bloodComponents
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setDialogState(() => component = v ?? 'Whole Blood'),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: urgency,
                      decoration: const InputDecoration(labelText: 'Urgency'),
                      items: const [
                        DropdownMenuItem(
                          value: 'EMERGENCY',
                          child: Text('Emergency'),
                        ),
                        DropdownMenuItem(
                          value: 'URGENT',
                          child: Text('Urgent'),
                        ),
                        DropdownMenuItem(
                          value: 'ROUTINE',
                          child: Text('Routine'),
                        ),
                      ],
                      onChanged: (v) =>
                          setDialogState(() => urgency = v ?? 'EMERGENCY'),
                    ),
                  ],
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
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Send Invitation'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) {
      patientCtrl.dispose();
      phoneCtrl.dispose();
      hospitalNameCtrl.dispose();
      return;
    }

    try {
      int reqId = selectedReqId ?? 0;
      if (createNewReq || reqId == 0) {
        final created = await api.createBloodRequest({
          'patient_name': patientCtrl.text.trim(),
          'blood_group': donorGroup,
          'component': component,
          'units_requested': 1,
          'hospital_id': 1,
          'location_latitude': _originLat,
          'location_longitude': _originLng,
          'required_date': DateTime.now()
              .add(const Duration(days: 1))
              .toIso8601String()
              .split('T')
              .first,
          'priority': urgency,
          'contact': phoneCtrl.text.trim(),
          'notes': 'Invited nearby donor from Map Radar',
        });
        reqId = created.id;
      }

      await api.inviteDonor({
        'request_id': reqId,
        'user_id': donorId,
        'component': component,
        'units': 1,
        'hospital': hospitalNameCtrl.text.trim(),
        'location': _selectedHubName,
        'urgency': urgency,
        'response_deadline': DateTime.now()
            .add(const Duration(hours: 12))
            .toIso8601String(),
      });

      if (!mounted) return;
      await SuccessAnimationDialog.show(
        context,
        title: 'Donor Invited!',
        subtitle:
            '$donorName ($donorGroup) has been notified via in-app alert & email.',
      );
      _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      patientCtrl.dispose();
      phoneCtrl.dispose();
      hospitalNameCtrl.dispose();
    }
  }

  List<_MapMarkerItem> _buildAllMarkers() {
    final markers = <_MapMarkerItem>[];

    if (_showDonors) {
      for (var i = 0; i < _nearbyDonors.length; i++) {
        final d = _nearbyDonors[i];
        final lat =
            double.tryParse('${d['latitude'] ?? ''}') ??
            (_originLat + math.sin(i * 1.1) * 0.03);
        final lng =
            double.tryParse('${d['longitude'] ?? ''}') ??
            (_originLng + math.cos(i * 1.1) * 0.03);
        final dist = double.tryParse('${d['distance_km'] ?? ''}');
        markers.add(
          _MapMarkerItem(
            id: 'donor_${d['id'] ?? i}',
            category: _PinCategory.donor,
            title: (d['full_name'] ?? 'Donor').toString(),
            subtitle:
                '${d['district'] ?? 'Nepal'}${dist != null ? ' • ${dist.toStringAsFixed(1)} km' : ''}',
            lat: lat,
            lng: lng,
            distanceKm: dist,
            badgeText: (d['blood_group'] ?? 'O+').toString(),
            raw: d,
          ),
        );
      }
    }

    if (_showBanks) {
      for (var i = 0; i < _bloodBanks.length; i++) {
        final b = _bloodBanks[i];
        final city = _matchCityCoords(
          '${b['street'] ?? ''} ${b['name'] ?? ''}',
        );
        final lat =
            double.tryParse('${b['latitude'] ?? ''}') ??
            city?.lat ??
            (_originLat + 0.015 * ((i % 3) - 1));
        final lng =
            double.tryParse('${b['longitude'] ?? ''}') ??
            city?.lng ??
            (_originLng + 0.02 * (((i + 1) % 3) - 1));
        final dist = _haversine(_originLat, _originLng, lat, lng);
        markers.add(
          _MapMarkerItem(
            id: 'bank_${b['id'] ?? i}',
            category: _PinCategory.bloodBank,
            title: (b['name'] ?? 'Blood Bank').toString(),
            subtitle: [
              if (b['open_24_hours'] == 1) '24/7 Open',
              '${dist.toStringAsFixed(1)} km away',
            ].join(' • '),
            lat: lat,
            lng: lng,
            distanceKm: dist,
            raw: b,
          ),
        );
      }
    }

    if (_showHospitals) {
      for (var i = 0; i < _hospitals.length; i++) {
        final h = _hospitals[i];
        final city = _matchCityCoords(
          '${h['street'] ?? ''} ${h['name'] ?? ''}',
        );
        final lat =
            double.tryParse('${h['latitude'] ?? ''}') ??
            city?.lat ??
            (_originLat - 0.02 * ((i % 3) - 1));
        final lng =
            double.tryParse('${h['longitude'] ?? ''}') ??
            city?.lng ??
            (_originLng - 0.015 * (((i + 1) % 3) - 1));
        final dist = _haversine(_originLat, _originLng, lat, lng);
        markers.add(
          _MapMarkerItem(
            id: 'hospital_${h['id'] ?? i}',
            category: _PinCategory.hospital,
            title: (h['name'] ?? 'Hospital').toString(),
            subtitle: '${dist.toStringAsFixed(1)} km away',
            lat: lat,
            lng: lng,
            distanceKm: dist,
            raw: h,
          ),
        );
      }
    }

    if (_showEvents) {
      for (var i = 0; i < _events.length; i++) {
        final ev = _events[i];
        final city = _matchCityCoords('${ev.venue ?? ''} ${ev.title ?? ''}');
        final lat = city?.lat ?? (_originLat + 0.01 * ((i % 2 == 0) ? 1 : -1));
        final lng = city?.lng ?? (_originLng + 0.01 * ((i % 2 == 0) ? -1 : 1));
        final dist = _haversine(_originLat, _originLng, lat, lng);
        markers.add(
          _MapMarkerItem(
            id: 'event_${ev.id ?? i}',
            category: _PinCategory.event,
            title: ev.title,
            subtitle: '${ev.venue ?? 'Nepal'} • ${dist.toStringAsFixed(1)} km',
            lat: lat,
            lng: lng,
            distanceKm: dist,
            raw: {'id': ev.id, 'title': ev.title, 'venue': ev.venue},
          ),
        );
      }
    }

    return markers;
  }

  List<fmap.Marker> _buildFlutterMapMarkers() {
    final list = _buildAllMarkers();
    final markers = <fmap.Marker>[];
    for (final m in list) {
      Color pinColor = AppTheme.crimson;
      if (m.category == _PinCategory.bloodBank) pinColor = Colors.blue;
      if (m.category == _PinCategory.hospital) pinColor = AppTheme.success;
      if (m.category == _PinCategory.event) pinColor = AppTheme.warning;

      markers.add(
        fmap.Marker(
          point: LatLng(m.lat, m.lng),
          width: 42,
          height: 42,
          child: GestureDetector(
            onTap: () => setState(() => _selectedMarker = m),
            child: Container(
              decoration: BoxDecoration(
                color: pinColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                _iconForCategory(m.category),
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ),
      );
    }
    // Origin pin
    markers.add(
      fmap.Marker(
        point: LatLng(_originLat, _originLng),
        width: 48,
        height: 48,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.crimson, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(
            Icons.my_location_rounded,
            color: AppTheme.crimson,
            size: 24,
          ),
        ),
      ),
    );
    return markers;
  }

  Color _colorForCategory(_PinCategory c) {
    switch (c) {
      case _PinCategory.donor:
        return AppTheme.crimson;
      case _PinCategory.bloodBank:
        return Colors.blue;
      case _PinCategory.hospital:
        return AppTheme.success;
      case _PinCategory.event:
        return AppTheme.warning;
    }
  }

  IconData _iconForCategory(_PinCategory c) {
    switch (c) {
      case _PinCategory.donor:
        return Icons.person_rounded;
      case _PinCategory.bloodBank:
        return Icons.bloodtype_rounded;
      case _PinCategory.hospital:
        return Icons.local_hospital_rounded;
      case _PinCategory.event:
        return Icons.campaign_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final markers = _buildAllMarkers();
    final donorsCount = _nearbyDonors.length;
    final banksCount = _bloodBanks.length;
    final hospitalsCount = _hospitals.length;
    final eventsCount = _events.length;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          'Explore Network & Map',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: false,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          labelColor: AppTheme.crimson,
          unselectedLabelColor: AppTheme.muted,
          indicatorColor: AppTheme.crimson,
          tabs: [
            _fitTab('Donors ($donorsCount)'),
            _fitTab('Blood Banks ($banksCount)'),
            _fitTab('Hospitals ($hospitalsCount)'),
            _fitTab('Camps ($eventsCount)'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.pin_drop_rounded),
            tooltip: 'Set Radar Center / Hub',
            onPressed: _openPinPickerDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Map Data',
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : Column(
              children: [
                _buildInteractiveRadarPanel(markers),
                _buildControlBar(),
                Expanded(
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _buildDonorsTab(),
                      _FacilityList(
                        items: _bloodBanks,
                        icon: Icons.bloodtype_rounded,
                        emptyTitle: 'No Approved Blood Banks',
                        onTapItem: (f) => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AvailabilityScreen(),
                          ),
                        ),
                      ),
                      _FacilityList(
                        items: _hospitals,
                        icon: Icons.local_hospital_rounded,
                        emptyTitle: 'No Approved Hospitals',
                        onTapItem: (_) => showDialog(
                          context: context,
                          builder: (_) => const SosRequestDialog(),
                        ),
                      ),
                      _buildEventsTab(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildInteractiveRadarPanel(List<_MapMarkerItem> markers) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      decoration: BoxDecoration(
        color: AppTheme.navy,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          SizedBox(
            height: 225,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child: Stack(
                children: [
                  fmap.FlutterMap(
                    mapController: _mapController,
                    options: fmap.MapOptions(
                      initialCenter: LatLng(_originLat, _originLng),
                      initialZoom: _currentZoom,
                      onPositionChanged: (pos, hasGesture) {
                        _originLat = pos.center.latitude;
                        _originLng = pos.center.longitude;
                        _currentZoom = pos.zoom;
                      },
                      onTap: (_, __) => setState(() => _selectedMarker = null),
                    ),
                    children: [
                      fmap.TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.eblood.nepal',
                      ),
                      fmap.CircleLayer(
                        circles: [
                          fmap.CircleMarker(
                            point: LatLng(_originLat, _originLng),
                            radius: _radiusKm * 1000,
                            useRadiusInMeter: true,
                            color: AppTheme.crimson.withAlpha(35),
                            borderColor: AppTheme.crimson,
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),
                      MarkerClusterLayerWidget(
                        options: MarkerClusterLayerOptions(
                          maxClusterRadius: 45,
                          size: const Size(40, 40),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(50),
                          markers: _buildFlutterMapMarkers(),
                          builder: (context, clusterMarkers) {
                            return Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                color: AppTheme.crimson,
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  clusterMarkers.length.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Column(
                      children: [
                        FloatingActionButton.small(
                          heroTag: 'map_zoom_in',
                          backgroundColor: Colors.white,
                          child: const Icon(
                            Icons.add_rounded,
                            color: AppTheme.navy,
                            size: 20,
                          ),
                          onPressed: () {
                            _currentZoom = (_currentZoom + 1).clamp(3.0, 19.0);
                            _mapController.move(
                              LatLng(_originLat, _originLng),
                              _currentZoom,
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                        FloatingActionButton.small(
                          heroTag: 'map_zoom_out',
                          backgroundColor: Colors.white,
                          child: const Icon(
                            Icons.remove_rounded,
                            color: AppTheme.navy,
                            size: 20,
                          ),
                          onPressed: () {
                            _currentZoom = (_currentZoom - 1).clamp(3.0, 19.0);
                            _mapController.move(
                              LatLng(_originLat, _originLng),
                              _currentZoom,
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                        FloatingActionButton.small(
                          heroTag: 'map_current_loc',
                          backgroundColor: Colors.white,
                          child: const Icon(
                            Icons.gps_fixed_rounded,
                            color: AppTheme.navy,
                            size: 20,
                          ),
                          onPressed: _getCurrentLocation,
                        ),
                        const SizedBox(height: 6),
                        FloatingActionButton.small(
                          heroTag: 'map_recenter',
                          backgroundColor: AppTheme.crimson,
                          child: const Icon(
                            Icons.my_location_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          onPressed: () {
                            _mapController.move(
                              LatLng(_originLat, _originLng),
                              13,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: InkWell(
                      onTap: _openPinPickerDialog,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const PulseBeacon(color: AppTheme.crimson, size: 7),
                            const SizedBox(width: 6),
                            Text(
                              '$_selectedHubName • ${_radiusKm.round()} km',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 4,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      color: Colors.black45,
                      child: const Text(
                        '© OpenStreetMap contributors',
                        style: TextStyle(color: Colors.white70, fontSize: 9),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_selectedMarker != null)
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.white,
              child: Row(
                children: [
                  Icon(
                    _iconForCategory(_selectedMarker!.category),
                    color: _colorForCategory(_selectedMarker!.category),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedMarker!.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppTheme.navy,
                          ),
                        ),
                        Text(
                          _selectedMarker!.subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_selectedMarker!.category == _PinCategory.donor)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.crimson,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                      icon: const Icon(Icons.mail_outline_rounded, size: 16),
                      label: const Text(
                        'Invite',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: () => _inviteDonorFlow(_selectedMarker!.raw),
                    ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() => _selectedMarker = null),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildControlBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final dropdownWidth = constraints.maxWidth < 380
                  ? 176.0
                  : 190.0;
              final gap = constraints.maxWidth < 380 ? 8.0 : 12.0;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: dropdownWidth.clamp(
                      0,
                      constraints.maxWidth - 130,
                    ).toDouble(),
                    child: DropdownButtonFormField<String?>(
                      initialValue: _bloodGroupFilter,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'Filter Blood Group',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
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
                      onChanged: (v) {
                        setState(() => _bloodGroupFilter = v);
                        _refreshNearbyDonors();
                      },
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Search Radius: ${_radiusKm.round()} km',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                          ),
                        ),
                        Slider(
                          value: _radiusKm,
                          min: 5,
                          max: 150,
                          divisions: 29,
                          activeColor: AppTheme.crimson,
                          onChanged: (v) => setState(() => _radiusKm = v),
                          onChangeEnd: (_) => _refreshNearbyDonors(),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildCategoryChip(
                label: 'Donors',
                count: _nearbyDonors.length,
                active: _showDonors,
                color: AppTheme.crimson,
                onTap: () => setState(() => _showDonors = !_showDonors),
              ),
              _buildCategoryChip(
                label: 'Blood Banks',
                count: _bloodBanks.length,
                active: _showBanks,
                color: Colors.blue,
                onTap: () => setState(() => _showBanks = !_showBanks),
              ),
              _buildCategoryChip(
                label: 'Hospitals',
                count: _hospitals.length,
                active: _showHospitals,
                color: AppTheme.success,
                onTap: () => setState(() => _showHospitals = !_showHospitals),
              ),
              _buildCategoryChip(
                label: 'Camps',
                count: _events.length,
                active: _showEvents,
                color: AppTheme.warning,
                onTap: () => setState(() => _showEvents = !_showEvents),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Tab _fitTab(String label) => Tab(
    child: SizedBox(
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(label, maxLines: 1, softWrap: false),
      ),
    ),
  );

  Widget _buildCategoryChip({
    required String label,
    required int count,
    required bool active,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? color.withAlpha(30) : Colors.grey.withAlpha(30),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? color : Colors.grey.withAlpha(80),
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: active ? color : Colors.grey,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              '$label ($count)',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: active ? color : AppTheme.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonorsTab() {
    if (_nearbyDonors.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.person_search_rounded,
        title: 'No Nearby Donors Found',
        subtitle:
            'Try widening your radius above ${_radiusKm.round()} km or selecting All Blood Groups.',
        actionLabel: 'Save My Pin & Re-scan',
        onAction: _openPinPickerDialog,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
      itemCount: _nearbyDonors.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final d = _nearbyDonors[index];
        final bg = (d['blood_group'] ?? 'O+').toString();
        final dist = d['distance_km'];
        return AnimatedStaggerEntrance(
          index: index,
          child: DashboardCard(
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
                        (d['full_name'] ?? 'Anonymous Donor').toString(),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${d['district'] ?? _selectedHubName}${dist != null ? ' • ${dist.toStringAsFixed(1)} km away' : ''}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.crimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onPressed: () => _inviteDonorFlow(d),
                  child: const Text('Invite', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEventsTab() {
    if (_events.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.campaign_rounded,
        title: 'No Donation Camps Found',
        subtitle: 'Upcoming blood donation camps will appear here.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
      itemCount: _events.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final ev = _events[index];
        return AnimatedStaggerEntrance(
          index: index,
          child: DashboardCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.event_rounded, color: AppTheme.warning),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ev.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Venue: ${ev.venue ?? 'N/A'} • ${ev.date != null ? ev.date!.split('T').first : 'Upcoming'}',
                  style: const TextStyle(fontSize: 12.5, color: AppTheme.muted),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FacilityList extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final IconData icon;
  final String emptyTitle;
  final void Function(Map<String, dynamic>)? onTapItem;

  const _FacilityList({
    required this.items,
    required this.icon,
    required this.emptyTitle,
    this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return EmptyStateWidget(
        icon: icon,
        title: emptyTitle,
        subtitle: 'Approved network facilities will appear here.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final f = items[index];
        return AnimatedStaggerEntrance(
          index: index,
          child: DashboardCard(
            onTap: onTapItem != null ? () => onTapItem!(f) : null,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.crimsonLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppTheme.crimson),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (f['name'] ?? 'Facility').toString(),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        (f['address'] ?? f['street'] ?? 'Nepal').toString(),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
              ],
            ),
          ),
        );
      },
    );
  }
}
