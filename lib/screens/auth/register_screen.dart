import 'dart:convert';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../models/app_models.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

enum RegisterEntityType {
  customer('Patient / Donor', Icons.favorite_rounded),
  hospital('Hospital', Icons.local_hospital_rounded),
  bloodBank('Blood Bank', Icons.bloodtype_rounded),
  ngo('NGO', Icons.volunteer_activism_rounded),
  organization('Organization', Icons.groups_rounded),
  business('Business Partner', Icons.storefront_rounded);

  final String label;
  final IconData icon;
  const RegisterEntityType(this.label, this.icon);
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollCtrl = ScrollController();

  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _nepalMobileRegex = RegExp(r'^9\d{9}$');
  static final RegExp _nepalLandlineRegex = RegExp(r'^0\d{7,9}$');
  static final RegExp _tenDigitPhoneRegex = RegExp(r'^\d{10}$');
  static final RegExp _panRegex = RegExp(r'^\d{9}$');

  RegisterEntityType _entityType = RegisterEntityType.customer;
  bool _autoValidate = false;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  String _bloodGroup = 'O+';
  String _gender = 'MALE';
  DateTime _dob = DateTime(1998, 1, 1);
  bool _availableToDonate = true;

  final _licenceCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _contactNameCtrl = TextEditingController();
  final _contactMobileCtrl = TextEditingController();
  String _hospitalType = 'Private';
  String _bloodBankOperatorType = 'Community';
  String _orgSubType = 'Youth Club';
  bool _organizesCamps = true;
  bool _providesTransport = false;

  List<LocationItem> _provinces = const [];
  List<LocationItem> _districts = const [];
  List<LocationItem> _municipalities = const [];
  LocationItem? _selectedProvince;
  LocationItem? _selectedDistrict;
  LocationItem? _selectedMunicipality;
  int? _selectedWard;
  bool _loadingLocations = false;

  String? _docFileName;
  String? _docBase64;

  bool _submitting = false;
  String? _error;

  static const List<String> _hospitalTypes = [
    'Government',
    'Private',
    'Public',
    'Community',
    'Teaching',
  ];

  static const List<String> _bloodBankOperators = [
    'Government',
    'Hospital-based',
    'Red Cross',
    'Private',
    'Community',
  ];

  static const List<String> _orgSubTypes = [
    'College',
    'School',
    'Company',
    'Youth Club',
    'Community Group',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadProvinces();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _licenceCtrl.dispose();
    _panCtrl.dispose();
    _contactNameCtrl.dispose();
    _contactMobileCtrl.dispose();
    super.dispose();
  }

  DateTime get _latestEligibleDob {
    final now = DateTime.now();
    return DateTime(now.year - 18, now.month, now.day);
  }

  int _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    var age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  void _showError(String msg) {
    setState(() => _error = msg);
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _loadProvinces() async {
    setState(() => _loadingLocations = true);
    try {
      final list = await context.read<EBloodApi>().getProvinces();
      if (mounted) setState(() => _provinces = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingLocations = false);
    }
  }

  Future<void> _onProvinceChanged(LocationItem? province) async {
    setState(() {
      _selectedProvince = province;
      _selectedDistrict = null;
      _selectedMunicipality = null;
      _selectedWard = null;
      _districts = const [];
      _municipalities = const [];
    });
    if (province == null) return;
    setState(() => _loadingLocations = true);
    try {
      final list = await context.read<EBloodApi>().getDistricts(province.id);
      if (mounted) setState(() => _districts = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingLocations = false);
    }
  }

  Future<void> _onDistrictChanged(LocationItem? district) async {
    setState(() {
      _selectedDistrict = district;
      _selectedMunicipality = null;
      _selectedWard = null;
      _municipalities = const [];
    });
    if (district == null) return;
    setState(() => _loadingLocations = true);
    try {
      final list =
          await context.read<EBloodApi>().getMunicipalities(district.id);
      if (mounted) setState(() => _municipalities = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingLocations = false);
    }
  }

  Future<void> _pickDocument() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final file = res.files.first;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        _showError('Could not read selected file bytes.');
        return;
      }
      if (bytes.length > 5 * 1024 * 1024) {
        _showError('Document must be smaller than 5 MB.');
        return;
      }
      setState(() {
        _error = null;
        _docFileName = file.name;
        _docBase64 = base64Encode(bytes);
      });
    } catch (e) {
      _showError('Document picker error: $e');
    }
  }

  Future<void> _pickDob() async {
    final maxDob = _latestEligibleDob;
    final initial = _dob.isAfter(maxDob) ? maxDob : _dob;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1940),
      lastDate: maxDob,
    );
    if (picked != null && mounted) {
      setState(() => _dob = picked);
    }
  }

  bool get _needsLocationDropdowns =>
      _entityType != RegisterEntityType.business;

  bool get _needsOrgDocs =>
      _entityType == RegisterEntityType.hospital ||
      _entityType == RegisterEntityType.bloodBank ||
      _entityType == RegisterEntityType.ngo ||
      _entityType == RegisterEntityType.organization;

  bool get _requiresAdminApproval =>
      _entityType != RegisterEntityType.customer;

  String? _validateOrgPhone(String? v) {
    final s = (v ?? '').trim();
    if (_entityType == RegisterEntityType.customer) {
      if (!_tenDigitPhoneRegex.hasMatch(s)) {
        return 'Enter a valid 10-digit mobile number';
      }
      return null;
    }
    if (s.isEmpty) {
      return null;
    }
    if (!(_nepalMobileRegex.hasMatch(s) || _nepalLandlineRegex.hasMatch(s))) {
      return 'Use 10-digit mobile (9XXXXXXXXX) or landline (0XXXXXXX)';
    }
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _autoValidate = true);
    if (!(_formKey.currentState?.validate() ?? false)) {
      _showError('Please fix the highlighted fields before continuing.');
      return;
    }

    if (_entityType == RegisterEntityType.customer && _calculateAge(_dob) < 18) {
      _showError('Donors and patients must be at least 18 years old.');
      return;
    }

    if (_entityType != RegisterEntityType.customer &&
        _entityType != RegisterEntityType.business &&
        (_selectedProvince == null ||
            _selectedDistrict == null ||
            _selectedMunicipality == null ||
            _selectedWard == null)) {
      _showError('Please select Province, District, Municipality, and Ward.');
      return;
    }

    if (_entityType == RegisterEntityType.hospital && _docBase64 == null) {
      _showError('Please attach your Hospital Licence (PDF/PNG/JPG).');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final api = context.read<EBloodApi>();
    final email = _emailCtrl.text.trim().toLowerCase();
    final phone = _phoneCtrl.text.trim();
    final pan = _panCtrl.text.trim();

    try {
      Map<String, dynamic> response;
      switch (_entityType) {
        case RegisterEntityType.customer:
          response = await api.registerCustomer({
            'fullName': _nameCtrl.text.trim(),
            'email': email,
            'password': _passwordCtrl.text,
            'phone': phone,
            'dateOfBirth': DateFormat('yyyy-MM-dd').format(_dob),
            'gender': _gender,
            'bloodGroup': _bloodGroup,
            'district': _selectedDistrict?.name ??
                (_addressCtrl.text.trim().isNotEmpty
                    ? _addressCtrl.text.trim()
                    : 'Kathmandu'),
            'address': _addressCtrl.text.trim(),
            'availableToDonate': _availableToDonate,
          });
        case RegisterEntityType.hospital:
          response = await api.registerHospital({
            'name': _nameCtrl.text.trim(),
            'type': _hospitalType,
            'licence_number': _licenceCtrl.text.trim(),
            if (pan.isNotEmpty) 'pan': pan,
            'official_email': email,
            'password': _passwordCtrl.text,
            if (phone.isNotEmpty) 'phone': phone,
            'contact_person_name': _contactNameCtrl.text.trim(),
            'contact_person_mobile': _contactMobileCtrl.text.trim(),
            'province_id': _selectedProvince?.id,
            'district_id': _selectedDistrict?.id,
            'municipality_id': _selectedMunicipality?.id,
            'ward': _selectedWard,
            if (_addressCtrl.text.trim().isNotEmpty)
              'street': _addressCtrl.text.trim(),
            'has_blood_bank': true,
            'open_24_hours': true,
            'documents': [
              if (_docBase64 != null)
                {
                  'docType': 'licence',
                  'fileName': _docFileName ?? 'licence.pdf',
                  'dataBase64': _docBase64,
                },
            ],
          });
        case RegisterEntityType.bloodBank:
          response = await api.registerBloodBank({
            'name': _nameCtrl.text.trim(),
            'operator_type': _bloodBankOperatorType,
            'licence_number': _licenceCtrl.text.trim(),
            if (pan.isNotEmpty) 'pan': pan,
            'official_email': email,
            'password': _passwordCtrl.text,
            if (phone.isNotEmpty) 'phone': phone,
            'incharge_name': _contactNameCtrl.text.trim(),
            'incharge_mobile': _contactMobileCtrl.text.trim(),
            'province_id': _selectedProvince?.id,
            'district_id': _selectedDistrict?.id,
            'municipality_id': _selectedMunicipality?.id,
            'ward': _selectedWard,
            if (_addressCtrl.text.trim().isNotEmpty)
              'street': _addressCtrl.text.trim(),
            'open_24_hours': true,
            'delivery_available': true,
            if (_docBase64 != null)
              'documents': [
                {
                  'docType': 'licence',
                  'fileName': _docFileName ?? 'licence.pdf',
                  'dataBase64': _docBase64,
                },
              ],
          });
        case RegisterEntityType.ngo:
          response = await api.registerNgo({
            'name': _nameCtrl.text.trim(),
            'dao_registration_number': _licenceCtrl.text.trim(),
            if (pan.isNotEmpty) 'pan': pan,
            'official_email': email,
            'password': _passwordCtrl.text,
            if (phone.isNotEmpty) 'phone': phone,
            'contact_person_name': _contactNameCtrl.text.trim(),
            'contact_person_mobile': _contactMobileCtrl.text.trim(),
            'province_id': _selectedProvince?.id,
            'district_id': _selectedDistrict?.id,
            'municipality_id': _selectedMunicipality?.id,
            'ward': _selectedWard,
            if (_addressCtrl.text.trim().isNotEmpty)
              'street': _addressCtrl.text.trim(),
            'organizes_camps': _organizesCamps,
            'provides_transport': _providesTransport,
            if (_docBase64 != null)
              'documents': [
                {
                  'docType': 'registration_certificate',
                  'fileName': _docFileName ?? 'registration.pdf',
                  'dataBase64': _docBase64,
                },
              ],
          });
        case RegisterEntityType.organization:
          response = await api.registerOrganization({
            'name': _nameCtrl.text.trim(),
            'type': _orgSubType,
            if (_licenceCtrl.text.trim().isNotEmpty)
              'registration_number': _licenceCtrl.text.trim(),
            if (pan.isNotEmpty) 'pan': pan,
            'official_email': email,
            'password': _passwordCtrl.text,
            if (phone.isNotEmpty) 'phone': phone,
            'contact_person_name': _contactNameCtrl.text.trim(),
            'contact_person_mobile': _contactMobileCtrl.text.trim(),
            'province_id': _selectedProvince?.id,
            'district_id': _selectedDistrict?.id,
            'municipality_id': _selectedMunicipality?.id,
            'ward': _selectedWard,
            if (_addressCtrl.text.trim().isNotEmpty)
              'street': _addressCtrl.text.trim(),
            if (_docBase64 != null)
              'documents': [
                {
                  'docType': 'registration_certificate',
                  'fileName': _docFileName ?? 'registration.pdf',
                  'dataBase64': _docBase64,
                },
              ],
          });
        case RegisterEntityType.business:
          response = await api.registerBusiness({
            'name': _nameCtrl.text.trim(),
            'official_email': email,
            'password': _passwordCtrl.text,
            if (phone.isNotEmpty) 'phone': phone,
          });
      }

      if (!mounted) return;
      final msg = response['message']?.toString() ?? 'Registration submitted!';
      await SuccessAnimationDialog.show(
        context,
        title: 'Registration Submitted',
        message: msg,
        buttonLabel: 'Continue to Login',
      );
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) {
        final details = e.fieldErrors.values.join(', ');
        _showError(details.isNotEmpty ? '${e.message}: $details' : e.message);
      }
    } catch (e) {
      if (mounted) _showError('Registration failed: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wardCount = _selectedMunicipality?.wardCount ?? 32;
    final age = _calculateAge(_dob);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SingleChildScrollView(
        controller: _scrollCtrl,
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedStaggerEntrance(
                  index: 0,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: AppTheme.royalGradient,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      boxShadow: AppTheme.royalShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(28),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            _entityType.icon,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  PulseBeacon(color: Colors.white, size: 6),
                                  SizedBox(width: 6),
                                  Text(
                                    'JOIN EBLOOD NETWORK',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 240),
                                child: Text(
                                  'Register as ${_entityType.label}',
                                  key: ValueKey(_entityType),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const SectionHeader(title: 'Select Account Type'),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: RegisterEntityType.values.map((t) {
                      final selected = t == _entityType;
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          decoration: BoxDecoration(
                            gradient: selected ? AppTheme.royalGradient : null,
                            color: selected ? null : Colors.white,
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                            border: Border.all(
                              color: selected ? AppTheme.crimson : AppTheme.border,
                            ),
                            boxShadow: selected
                                ? AppTheme.royalShadow
                                : AppTheme.cardShadow,
                          ),
                          child: Material(
                            type: MaterialType.transparency,
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => setState(() {
                                _entityType = t;
                                _error = null;
                                _autoValidate = false;
                              }),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      t.icon,
                                      size: 18,
                                      color: selected
                                          ? Colors.white
                                          : AppTheme.crimson,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      t.label,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        color: selected
                                            ? Colors.white
                                            : AppTheme.navy,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  child: _requiresAdminApproval
                      ? Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: AppTheme.crimsonLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.crimson.withAlpha(55),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.verified_user_outlined,
                                  color: AppTheme.crimson,
                                  size: 20,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Verification required: Hospital, Blood Bank, NGO, Organization, and Business accounts require Admin verification before full dashboard access.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.navy,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 14),
                AnimatedStaggerEntrance(
                  index: 1,
                  child: DashboardCard(
                    padding: const EdgeInsets.all(20),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.025),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: Form(
                        key: _formKey,
                        autovalidateMode: _autoValidate
                            ? AutovalidateMode.onUserInteraction
                            : AutovalidateMode.disabled,
                        child: Column(
                          key: ValueKey(_entityType),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_error != null) ...[
                              ApiErrorCard(
                                title: 'Check Registration Details',
                                message: _error!,
                              ),
                              const SizedBox(height: 14),
                            ],
                            AppTextField(
                              controller: _nameCtrl,
                              label: _entityType == RegisterEntityType.customer
                                  ? 'Full Name'
                                  : '${_entityType.label} Name',
                              prefixIcon: Icons.person_outline_rounded,
                              validator: (v) {
                                final s = (v ?? '').trim();
                                if (s.isEmpty) return 'Name is required';
                                if (s.length < 2) {
                                  return 'Must be at least 2 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _emailCtrl,
                              label: _entityType == RegisterEntityType.customer
                                  ? 'Email Address'
                                  : 'Official Email',
                              hint: 'name@example.com',
                              prefixIcon: Icons.mail_outline_rounded,
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) {
                                final s = (v ?? '').trim();
                                if (s.isEmpty) return 'Email is required';
                                if (!_emailRegex.hasMatch(s)) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _passwordCtrl,
                              label: 'Password (8+ characters)',
                              prefixIcon: Icons.lock_outline_rounded,
                              isPassword: true,
                              validator: (v) {
                                final s = v ?? '';
                                if (s.isEmpty) return 'Password is required';
                                if (s.length < 8) {
                                  return 'Minimum 8 characters required';
                                }
                                if (s.trim().isEmpty) {
                                  return 'Password cannot be only spaces';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _confirmPasswordCtrl,
                              label: 'Confirm Password',
                              prefixIcon: Icons.verified_outlined,
                              isPassword: true,
                              validator: (v) {
                                if ((v ?? '').isEmpty) {
                                  return 'Please confirm your password';
                                }
                                if (v != _passwordCtrl.text) {
                                  return 'Passwords do not match';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _phoneCtrl,
                              label: _entityType == RegisterEntityType.customer
                                  ? 'Mobile Number (10 digits)'
                                  : 'Office Phone (Optional)',
                              hint: _entityType == RegisterEntityType.customer
                                  ? '98XXXXXXXX'
                                  : '01XXXXXXX or 98XXXXXXXX',
                              prefixIcon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                              validator: _validateOrgPhone,
                            ),
                            const SizedBox(height: 12),
                            if (_entityType == RegisterEntityType.customer) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _bloodGroup,
                                      decoration: const InputDecoration(
                                        labelText: 'Blood Group',
                                      ),
                                      items: AppConfig.bloodGroups
                                          .map((g) => DropdownMenuItem(
                                                value: g,
                                                child: Text(g),
                                              ))
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() => _bloodGroup = v);
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _gender,
                                      decoration: const InputDecoration(
                                        labelText: 'Gender',
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'MALE',
                                          child: Text('Male'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'FEMALE',
                                          child: Text('Female'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'OTHER',
                                          child: Text('Other'),
                                        ),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() => _gender = v);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                      AppTheme.radiusMd),
                                  side: BorderSide(
                                    color: age >= 18
                                        ? AppTheme.border
                                        : AppTheme.crimson,
                                  ),
                                ),
                                title: const Text('Date of Birth (18+)'),
                                subtitle: Text(
                                  '${DateFormat('yyyy-MM-dd').format(_dob)} ($age yrs)',
                                ),
                                trailing: const Icon(
                                  Icons.calendar_today_rounded,
                                  color: AppTheme.crimson,
                                ),
                                onTap: _pickDob,
                              ),
                              const SizedBox(height: 8),
                              SwitchListTile(
                                value: _availableToDonate,
                                onChanged: (v) =>
                                    setState(() => _availableToDonate = v),
                                title: const Text(
                                  'Available for Emergency Donation',
                                ),
                              ),
                            ],
                            if (_entityType == RegisterEntityType.hospital)
                              DropdownButtonFormField<String>(
                                initialValue: _hospitalType,
                                decoration: const InputDecoration(
                                  labelText: 'Hospital Type',
                                ),
                                items: _hospitalTypes
                                    .map((e) => DropdownMenuItem(
                                        value: e, child: Text(e)))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _hospitalType = v);
                                  }
                                },
                              ),
                            if (_entityType == RegisterEntityType.bloodBank)
                              DropdownButtonFormField<String>(
                                initialValue: _bloodBankOperatorType,
                                decoration: const InputDecoration(
                                  labelText: 'Operator Type',
                                ),
                                items: _bloodBankOperators
                                    .map((e) => DropdownMenuItem(
                                        value: e, child: Text(e)))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _bloodBankOperatorType = v);
                                  }
                                },
                              ),
                            if (_entityType == RegisterEntityType.organization)
                              DropdownButtonFormField<String>(
                                initialValue: _orgSubType,
                                decoration: const InputDecoration(
                                  labelText: 'Organization Type',
                                ),
                                items: _orgSubTypes
                                    .map((e) => DropdownMenuItem(
                                        value: e, child: Text(e)))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _orgSubType = v);
                                  }
                                },
                              ),
                            if (_entityType != RegisterEntityType.customer &&
                                _entityType != RegisterEntityType.business) ...[
                              const SizedBox(height: 12),
                              AppTextField(
                                controller: _licenceCtrl,
                                label: _entityType == RegisterEntityType.ngo
                                    ? 'DAO Registration Number'
                                    : _entityType ==
                                            RegisterEntityType.organization
                                        ? 'Registration Number (Optional)'
                                        : 'Licence / Registration Number',
                                prefixIcon: Icons.badge_outlined,
                                validator: (v) {
                                  if (_entityType !=
                                          RegisterEntityType.organization &&
                                      (v == null || v.trim().isEmpty)) {
                                    return 'Registration / Licence number is required';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              AppTextField(
                                controller: _panCtrl,
                                label: 'PAN (Optional 9 digits)',
                                hint: '123456789',
                                prefixIcon: Icons.numbers_rounded,
                                keyboardType: TextInputType.number,
                                validator: (v) {
                                  final s = (v ?? '').trim();
                                  if (s.isNotEmpty && !_panRegex.hasMatch(s)) {
                                    return 'PAN must be exact 9 digits';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              AppTextField(
                                controller: _contactNameCtrl,
                                label:
                                    _entityType == RegisterEntityType.bloodBank
                                        ? 'In-Charge Name'
                                        : 'Contact Person Name',
                                prefixIcon: Icons.contact_mail_outlined,
                                validator: (v) {
                                  final s = (v ?? '').trim();
                                  if (s.isEmpty) return 'Contact name required';
                                  if (s.length < 2) {
                                    return 'Enter full contact name';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              AppTextField(
                                controller: _contactMobileCtrl,
                                label:
                                    _entityType == RegisterEntityType.bloodBank
                                        ? 'In-Charge Mobile (9XXXXXXXXX)'
                                        : 'Contact Mobile (9XXXXXXXXX)',
                                hint: '98XXXXXXXX',
                                prefixIcon: Icons.phone_android_rounded,
                                keyboardType: TextInputType.phone,
                                validator: (v) {
                                  if (!_nepalMobileRegex
                                      .hasMatch((v ?? '').trim())) {
                                    return 'Must be 10 digits starting with 9';
                                  }
                                  return null;
                                },
                              ),
                            ],
                            if (_entityType == RegisterEntityType.ngo) ...[
                              const SizedBox(height: 8),
                              SwitchListTile(
                                value: _organizesCamps,
                                onChanged: (v) =>
                                    setState(() => _organizesCamps = v),
                                title:
                                    const Text('Organizes Blood Donation Camps'),
                              ),
                              SwitchListTile(
                                value: _providesTransport,
                                onChanged: (v) =>
                                    setState(() => _providesTransport = v),
                                title: const Text('Provides Blood Transport'),
                              ),
                            ],
                            if (_needsLocationDropdowns) ...[
                              const SizedBox(height: 12),
                              if (_loadingLocations)
                                const LinearProgressIndicator(minHeight: 2),
                              const SizedBox(height: 6),
                              DropdownSearch<LocationItem>(
                                items: _provinces,
                                selectedItem: _selectedProvince,
                                itemAsString: (item) => item.name,
                                compareFn: (a, b) => a.id == b.id,
                                popupProps: PopupProps.menu(showSearchBox: true),
                                dropdownDecoratorProps: DropDownDecoratorProps(
                                  dropdownSearchDecoration:
                                      const InputDecoration(
                                    labelText: 'Province (Nepal)',
                                  ),
                                ),
                                validator: (v) {
                                  if (_entityType !=
                                          RegisterEntityType.customer &&
                                      v == null) {
                                    return 'Select a province';
                                  }
                                  return null;
                                },
                                onChanged: _onProvinceChanged,
                              ),
                              const SizedBox(height: 12),
                              DropdownSearch<LocationItem>(
                                items: _districts,
                                selectedItem: _selectedDistrict,
                                itemAsString: (item) => item.name,
                                compareFn: (a, b) => a.id == b.id,
                                popupProps: PopupProps.menu(showSearchBox: true),
                                dropdownDecoratorProps: DropDownDecoratorProps(
                                  dropdownSearchDecoration:
                                      const InputDecoration(
                                    labelText: 'District',
                                  ),
                                ),
                                validator: (v) {
                                  if (_entityType !=
                                          RegisterEntityType.customer &&
                                      v == null) {
                                    return 'Select a district';
                                  }
                                  return null;
                                },
                                onChanged: _onDistrictChanged,
                              ),
                              if (_entityType !=
                                  RegisterEntityType.customer) ...[
                                const SizedBox(height: 12),
                                DropdownSearch<LocationItem>(
                                  items: _municipalities,
                                  selectedItem: _selectedMunicipality,
                                  itemAsString: (item) => item.toString(),
                                  compareFn: (a, b) => a.id == b.id,
                                  popupProps:
                                      PopupProps.menu(showSearchBox: true),
                                  dropdownDecoratorProps:
                                      DropDownDecoratorProps(
                                    dropdownSearchDecoration:
                                        const InputDecoration(
                                      labelText: 'Municipality / Metro',
                                    ),
                                  ),
                                  validator: (v) => v == null
                                      ? 'Select a municipality'
                                      : null,
                                  onChanged: (m) => setState(() {
                                    _selectedMunicipality = m;
                                    _selectedWard = 1;
                                  }),
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<int>(
                                  key: ValueKey('ward_$_selectedWard'),
                                  initialValue: _selectedWard,
                                  decoration:
                                      const InputDecoration(labelText: 'Ward'),
                                  validator: (v) =>
                                      v == null ? 'Select a ward' : null,
                                  items: List.generate(
                                    wardCount,
                                    (i) => DropdownMenuItem(
                                      value: i + 1,
                                      child: Text('Ward ${i + 1}'),
                                    ),
                                  ),
                                  onChanged: (w) =>
                                      setState(() => _selectedWard = w),
                                ),
                              ],
                              const SizedBox(height: 12),
                              AppTextField(
                                controller: _addressCtrl,
                                label: _entityType ==
                                        RegisterEntityType.customer
                                    ? 'Street / Local Address'
                                    : 'Street / Tole (Optional)',
                                prefixIcon: Icons.location_on_outlined,
                                validator: (v) {
                                  if (_entityType ==
                                      RegisterEntityType.customer) {
                                    final s = (v ?? '').trim();
                                    if (s.isEmpty) {
                                      return 'Address is required';
                                    }
                                    if (s.length < 3) {
                                      return 'Enter a complete address';
                                    }
                                  }
                                  return null;
                                },
                              ),
                            ],
                            if (_needsOrgDocs) ...[
                              const SizedBox(height: 14),
                              AppButton(
                                label: _docFileName == null
                                    ? (_entityType ==
                                            RegisterEntityType.hospital
                                        ? 'Attach Hospital Licence * (PDF/PNG/JPG)'
                                        : 'Attach Verification Document (PDF/PNG/JPG)')
                                    : 'Attached: $_docFileName',
                                icon: _docFileName == null
                                    ? Icons.upload_file_rounded
                                    : Icons.check_circle_outline_rounded,
                                variant: _docFileName == null
                                    ? AppButtonVariant.outline
                                    : AppButtonVariant.softRed,
                                onPressed: _pickDocument,
                              ),
                            ],
                            const SizedBox(height: 20),
                            AppButton(
                              label: 'Register ${_entityType.label}',
                              icon: Icons.how_to_reg_rounded,
                              loading: _submitting,
                              onPressed: _submit,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
