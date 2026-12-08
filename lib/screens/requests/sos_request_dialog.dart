import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';

class SosRequestDialog extends StatefulWidget {
  final String initialPriority;

  const SosRequestDialog({super.key, this.initialPriority = 'EMERGENCY'});

  static Future<BloodRequestModel?> show(
    BuildContext context, {
    String priority = 'EMERGENCY',
  }) {
    return showDialog<BloodRequestModel>(
      context: context,
      builder: (_) => SosRequestDialog(initialPriority: priority),
    );
  }

  @override
  State<SosRequestDialog> createState() => _SosRequestDialogState();
}

class _SosRequestDialogState extends State<SosRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _patientCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _hospitalIdCtrl = TextEditingController(text: '1');
  final _notesCtrl = TextEditingController();

  int _step = 0;
  String _bloodGroup = 'O+';
  String _component = 'Whole Blood';
  int _units = 1;
  late String _priority;
  DateTime _requiredDate = DateTime.now().add(const Duration(hours: 6));

  List<Map<String, dynamic>> _hospitals = const [];
  int? _selectedHospitalId;
  bool _loadingHospitals = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _priority = widget.initialPriority;
    final user = context.read<AuthState>().user;
    if (user?.mobile != null && user!.mobile!.isNotEmpty) {
      _contactCtrl.text = user.mobile!;
    }
    _loadHospitals();
  }

  @override
  void dispose() {
    _patientCtrl.dispose();
    _contactCtrl.dispose();
    _hospitalIdCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHospitals() async {
    try {
      final list = await context.read<EBloodApi>().getApprovedHospitals();
      if (mounted) {
        setState(() {
          _hospitals = list;
          if (list.isNotEmpty) {
            final firstId = int.tryParse('${list.first['id'] ?? ''}');
            _selectedHospitalId = firstId;
            if (firstId != null) _hospitalIdCtrl.text = '$firstId';
          }
          _loadingHospitals = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingHospitals = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _requiredDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (picked != null && mounted) {
      setState(() => _requiredDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final hospitalId =
        _selectedHospitalId ?? int.tryParse(_hospitalIdCtrl.text.trim()) ?? 1;

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final created = await context.read<EBloodApi>().createBloodRequest({
        'patient_name': _patientCtrl.text.trim(),
        'blood_group': _bloodGroup,
        'component': _component,
        'units_requested': _units,
        'hospital_id': hospitalId,
        'required_date': DateFormat('yyyy-MM-dd').format(_requiredDate),
        'priority': _priority,
        'contact': _contactCtrl.text.trim(),
        if (_notesCtrl.text.trim().isNotEmpty) 'notes': _notesCtrl.text.trim(),
      });
      if (!mounted) return;
      await SuccessAnimationDialog.show(
        context,
        title: 'Request Broadcasted',
        message:
            'Request #${created.id} for $_units unit(s) of $_bloodGroup is live.',
      );
      if (mounted) Navigator.of(context).pop(created);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to submit request: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.crimsonLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _priority == 'EMERGENCY'
                  ? Icons.emergency_rounded
                  : Icons.bloodtype_rounded,
              color: AppTheme.crimson,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _priority == 'EMERGENCY'
                      ? 'SOS Blood Request'
                      : 'Request Blood',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
                Text(
                  'Step ${_step + 1} of 2',
                  style: const TextStyle(fontSize: 12, color: AppTheme.muted),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _step == 0
                  ? Column(
                      key: const ValueKey('req_step_0'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_error != null) ...[
                          AppErrorBanner(message: _error!),
                          const SizedBox(height: 12),
                        ],
                        AppTextField(
                          controller: _patientCtrl,
                          label: 'Patient Name',
                          prefixIcon: Icons.person_outline_rounded,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _bloodGroup,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Blood Group',
                                ),
                                items: AppConfig.bloodGroups
                                    .map(
                                      (g) => DropdownMenuItem(
                                        value: g,
                                        child: Text(
                                          g,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _bloodGroup = v);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _component,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Component',
                                ),
                                items: AppConfig.bloodComponents
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(
                                          c,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _component = v);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: _units,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Units',
                                ),
                                items: [1, 2, 3, 4, 5, 6]
                                    .map(
                                      (u) => DropdownMenuItem(
                                        value: u,
                                        child: Text(
                                          '$u unit(s)',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _units = v);
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _priority,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Priority',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'EMERGENCY',
                                    child: Text(
                                      'EMERGENCY',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'NORMAL',
                                    child: Text(
                                      'NORMAL',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                                onChanged: (v) {
                                  if (v != null) setState(() => _priority = v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Column(
                      key: const ValueKey('req_step_1'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_error != null) ...[
                          AppErrorBanner(message: _error!),
                          const SizedBox(height: 12),
                        ],
                        if (_loadingHospitals)
                          const LinearProgressIndicator(minHeight: 2)
                        else if (_hospitals.isNotEmpty)
                          DropdownButtonFormField<int>(
                            initialValue: _selectedHospitalId,
                            decoration: const InputDecoration(
                              labelText: 'Hospital',
                            ),
                            items: _hospitals
                                .map(
                                  (h) => DropdownMenuItem<int>(
                                    value: int.tryParse('${h['id']}'),
                                    child: Text(
                                      (h['name'] ?? 'Hospital').toString(),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedHospitalId = v),
                          )
                        else
                          AppTextField(
                            controller: _hospitalIdCtrl,
                            label: 'Hospital ID',
                            prefixIcon: Icons.local_hospital_outlined,
                            keyboardType: TextInputType.number,
                            validator: (v) =>
                                int.tryParse((v ?? '').trim()) == null
                                ? 'Enter hospital ID'
                                : null,
                          ),
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: _contactCtrl,
                          label: 'Attendant Contact',
                          prefixIcon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusMd,
                            ),
                            side: const BorderSide(color: AppTheme.border),
                          ),
                          title: const Text('Required Date'),
                          subtitle: Text(
                            DateFormat('yyyy-MM-dd').format(_requiredDate),
                          ),
                          trailing: const Icon(Icons.event_rounded),
                          onTap: _pickDate,
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: _notesCtrl,
                          label: 'Medical Notes (Optional)',
                          maxLines: 2,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
      actions: [
        if (_step == 1)
          TextButton(
            onPressed: _submitting ? null : () => setState(() => _step = 0),
            child: const Text('Back'),
          )
        else
          TextButton(
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        if (_step == 0)
          ElevatedButton(
            onPressed: () {
              if (_patientCtrl.text.trim().isEmpty) {
                setState(() => _error = 'Please enter patient name.');
                return;
              }
              setState(() {
                _error = null;
                _step = 1;
              });
            },
            child: const Text('Next'),
          )
        else
          ElevatedButton(
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Sending...' : 'Broadcast Request'),
          ),
      ],
    );
  }
}
