import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../core/media_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/media_picker_field.dart';

Future<bool> showAddDriverDialog(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const _DriverFormDialog(),
      ) ??
      false;
}

Future<bool> showEditDriverDialog(
  BuildContext context,
  Map<String, dynamic> driver,
) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _DriverFormDialog(driver: driver),
      ) ??
      false;
}

class _DriverFormDialog extends StatefulWidget {
  const _DriverFormDialog({this.driver});

  final Map<String, dynamic>? driver;

  @override
  State<_DriverFormDialog> createState() => _DriverFormDialogState();
}

class _DriverFormDialogState extends State<_DriverFormDialog> {
  final _formKey = GlobalKey<FormState>();

  final _garage = TextEditingController();
  final _nameBn = TextEditingController();
  final _nameEn = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _nid = TextEditingController();
  final _address = TextEditingController();
  final _license = TextEditingController();
  final _licenseExpiry = TextEditingController();
  final _dateOfBirth = TextEditingController();

  final _nomineeBn = TextEditingController();
  final _nomineeEn = TextEditingController();
  final _nomineeRelation = TextEditingController();
  final _nomineePhone = TextEditingController();
  final _nomineeNid = TextEditingController();
  final _nomineeAddress = TextEditingController();

  String? _gender;
  bool _saving = false;

  PickedMedia? _driverPhoto;
  PickedMedia? _driverNidFront;
  PickedMedia? _driverNidBack;
  PickedMedia? _licenseFront;
  PickedMedia? _licenseBack;
  PickedMedia? _nomineePhoto;
  PickedMedia? _nomineeNidFront;
  PickedMedia? _nomineeNidBack;

  bool get _editing => widget.driver != null;

  @override
  void initState() {
    super.initState();
    final driver = widget.driver;
    if (driver == null) return;
    final nominee = driver['nominee'] is Map
        ? Map<String, dynamic>.from(driver['nominee'] as Map)
        : <String, dynamic>{};
    _garage.text = '${driver['garageId'] ?? ''}';
    _nameBn.text = '${driver['nameBn'] ?? ''}';
    _nameEn.text = '${driver['nameEn'] ?? ''}';
    _phone.text = '${driver['phone'] ?? ''}';
    _email.text = '${driver['email'] ?? ''}';
    _nid.text = '${driver['nidNumber'] ?? ''}';
    _address.text = '${driver['address'] ?? ''}';
    _license.text = '${driver['licenseNo'] ?? ''}';
    _licenseExpiry.text = _dateOnly(driver['licenseExpiry']);
    _dateOfBirth.text = _dateOnly(driver['dateOfBirth']);
    _gender = driver['gender']?.toString();
    _nomineeBn.text = '${nominee['nameBn'] ?? ''}';
    _nomineeEn.text = '${nominee['nameEn'] ?? ''}';
    _nomineeRelation.text = '${nominee['relation'] ?? ''}';
    _nomineePhone.text = '${nominee['phone'] ?? ''}';
    _nomineeNid.text = '${nominee['nidNumber'] ?? ''}';
    _nomineeAddress.text = '${nominee['address'] ?? ''}';
  }

  String _dateOnly(dynamic value) {
    final text = value?.toString() ?? '';
    return text.length >= 10 ? text.substring(0, 10) : text;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_garage.text.isEmpty) {
      final controller = context.read<AppController>();
      _garage.text =
          controller.selectedGarageId ?? controller.user?.garageId ?? '';
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _garage,
      _nameBn,
      _nameEn,
      _phone,
      _email,
      _nid,
      _address,
      _license,
      _licenseExpiry,
      _dateOfBirth,
      _nomineeBn,
      _nomineeEn,
      _nomineeRelation,
      _nomineePhone,
      _nomineeNid,
      _nomineeAddress,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value, String label) =>
      (value?.trim().isEmpty ?? true) ? '$label প্রয়োজন' : null;

  String? _emailValidator(String? value) {
    final requiredError = _required(value, 'ইমেইল');
    if (requiredError != null) return requiredError;
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
            .hasMatch(value!.trim())
        ? null
        : 'সঠিক ইমেইল লিখুন';
  }

  String? _phoneValidator(String? value) {
    final requiredError = _required(value, 'ফোন');
    if (requiredError != null) return requiredError;
    final normalized = value!.replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^\+?[0-9]{10,15}$').hasMatch(normalized)
        ? null
        : '১০–১৫ সংখ্যার ফোন নম্বর লিখুন';
  }

  String? _nidValidator(String? value) {
    final requiredError = _required(value, 'NID');
    if (requiredError != null) return requiredError;
    return RegExp(r'^[0-9]{10,17}$').hasMatch(value!.trim())
        ? null
        : 'NID ১০–১৭ সংখ্যার হতে হবে';
  }

  Future<void> _pickDate(
    TextEditingController controller, {
    required bool birthDate,
  }) async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      firstDate: birthDate ? DateTime(1940) : now,
      lastDate: birthDate ? now : DateTime(now.year + 20),
      initialDate: birthDate ? DateTime(now.year - 25) : now,
    );
    if (selected == null) return;
    controller.text = selected.toIso8601String().substring(0, 10);
  }

  Map<String, PickedMedia> get _files => {
        if (_driverPhoto != null) 'photoUrl': _driverPhoto!,
        if (_driverNidFront != null) 'nidFrontUrl': _driverNidFront!,
        if (_driverNidBack != null) 'nidBackUrl': _driverNidBack!,
        if (_licenseFront != null) 'licenseFrontUrl': _licenseFront!,
        if (_licenseBack != null) 'licenseBackUrl': _licenseBack!,
        if (_nomineePhoto != null) 'nomineePhotoUrl': _nomineePhoto!,
        if (_nomineeNidFront != null)
          'nomineeNidFrontUrl': _nomineeNidFront!,
        if (_nomineeNidBack != null)
          'nomineeNidBackUrl': _nomineeNidBack!,
      };

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final nominee = {
      'nameBn': _nomineeBn.text.trim(),
      'nameEn': _nomineeEn.text.trim(),
      'relation': _nomineeRelation.text.trim(),
      'phone': _nomineePhone.text.trim(),
      'nidNumber': _nomineeNid.text.trim(),
      'address': _nomineeAddress.text.trim(),
    };
    try {
      await context.read<AppController>().submitMultipartFiles(
            method: _editing ? 'PATCH' : 'POST',
            path: _editing
                ? ApiPaths.updateDriver('${widget.driver!['id']}')
                : ApiPaths.addDriver,
            filePaths: _files.map(
              (key, value) => MapEntry(key, value.path),
            ),
            fileNames: _files.map(
              (key, value) => MapEntry(key, value.name),
            ),
            fields: {
              'garageId': _garage.text.trim(),
              'nameBn': _nameBn.text.trim(),
              'nameEn': _nameEn.text.trim(),
              'phone': _phone.text.trim(),
              'email': _email.text.trim(),
              'nidNumber': _nid.text.trim(),
              'address': _address.text.trim(),
              'licenseNo': _license.text.trim(),
              'licenseExpiry': _licenseExpiry.text.trim(),
              'dateOfBirth': _dateOfBirth.text.trim(),
              'gender': _gender!,
              'nominee': jsonEncode(nominee),
            },
          );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$error'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      titlePadding: const EdgeInsets.fromLTRB(24, 22, 16, 0),
      title: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.mint,
            foregroundColor: AppColors.forest,
            child: Icon(Icons.badge_rounded),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _editing
                      ? 'চালক ও Nominee সম্পাদনা'
                      : 'চালক ও বাধ্যতামূলক Nominee',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const Text(
                  'সব তথ্য ও ৮টি ছবি/document আবশ্যক',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
      content: SizedBox(
        width: 920,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Section(
                  title: 'Driver information',
                  icon: Icons.person_rounded,
                  children: [
                    _field(_garage, 'Garage ID'),
                    _field(_nameBn, 'চালকের বাংলা নাম'),
                    _field(_nameEn, 'Driver name (English)'),
                    _field(
                      _phone,
                      'ফোন',
                      validator: _phoneValidator,
                      keyboardType: TextInputType.phone,
                    ),
                    _field(
                      _email,
                      'ইমেইল',
                      validator: _emailValidator,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    _field(
                      _nid,
                      'NID নম্বর',
                      validator: _nidValidator,
                      keyboardType: TextInputType.number,
                    ),
                    _field(_address, 'ঠিকানা', maxLines: 2),
                    _field(_license, 'Driving licence নম্বর'),
                    _dateField(
                      _licenseExpiry,
                      'Licence expiry',
                      birthDate: false,
                    ),
                    _dateField(
                      _dateOfBirth,
                      'জন্মতারিখ',
                      birthDate: true,
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: _gender,
                      decoration: const InputDecoration(labelText: 'Gender'),
                      items: const [
                        DropdownMenuItem(value: 'MALE', child: Text('Male')),
                        DropdownMenuItem(
                          value: 'FEMALE',
                          child: Text('Female'),
                        ),
                        DropdownMenuItem(value: 'OTHER', child: Text('Other')),
                      ],
                      validator: (value) =>
                          value == null ? 'Gender প্রয়োজন' : null,
                      onChanged: (value) => setState(() => _gender = value),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _MediaSection(
                  title: 'Driver photo & documents',
                  children: [
                    MediaPickerField(
                      label: 'Driver photo',
                      helperText: 'Camera অথবা file',
                      required: !_editing,
                      onChanged: (value) => _driverPhoto = value,
                    ),
                    MediaPickerField(
                      label: 'Driver NID front',
                      helperText: 'Camera অথবা file',
                      required: !_editing,
                      onChanged: (value) => _driverNidFront = value,
                    ),
                    MediaPickerField(
                      label: 'Driver NID back',
                      helperText: 'Camera অথবা file',
                      required: !_editing,
                      onChanged: (value) => _driverNidBack = value,
                    ),
                    MediaPickerField(
                      label: 'Licence front',
                      helperText: 'Camera অথবা file',
                      required: !_editing,
                      onChanged: (value) => _licenseFront = value,
                    ),
                    MediaPickerField(
                      label: 'Licence back',
                      helperText: 'Camera অথবা file',
                      required: !_editing,
                      onChanged: (value) => _licenseBack = value,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _Section(
                  title: 'Nominee information',
                  icon: Icons.family_restroom_rounded,
                  children: [
                    _field(_nomineeBn, 'Nominee বাংলা নাম'),
                    _field(_nomineeEn, 'Nominee name (English)'),
                    _field(_nomineeRelation, 'চালকের সাথে সম্পর্ক'),
                    _field(
                      _nomineePhone,
                      'Nominee ফোন',
                      validator: _phoneValidator,
                      keyboardType: TextInputType.phone,
                    ),
                    _field(
                      _nomineeNid,
                      'Nominee NID',
                      validator: _nidValidator,
                      keyboardType: TextInputType.number,
                    ),
                    _field(_nomineeAddress, 'Nominee ঠিকানা', maxLines: 2),
                  ],
                ),
                const SizedBox(height: 18),
                _MediaSection(
                  title: 'Nominee photo & NID',
                  children: [
                    MediaPickerField(
                      label: 'Nominee photo',
                      helperText: 'Camera অথবা file',
                      required: !_editing,
                      onChanged: (value) => _nomineePhoto = value,
                    ),
                    MediaPickerField(
                      label: 'Nominee NID front',
                      helperText: 'Camera অথবা file',
                      required: !_editing,
                      onChanged: (value) => _nomineeNidFront = value,
                    ),
                    MediaPickerField(
                      label: 'Nominee NID back',
                      helperText: 'Camera অথবা file',
                      required: !_editing,
                      onChanged: (value) => _nomineeNidBack = value,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('বাতিল'),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _submit,
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.person_add_alt_1_rounded),
          label: Text(_editing ? 'পরিবর্তন সংরক্ষণ করুন' : 'চালক সংরক্ষণ করুন'),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label),
      validator: validator ?? (value) => _required(value, label),
    );
  }

  Widget _dateField(
    TextEditingController controller,
    String label, {
    required bool birthDate,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: () => _pickDate(controller, birthDate: birthDate),
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.calendar_month_rounded),
      ),
      validator: (value) => _required(value, label),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth >= 680
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: children
                      .map((child) => SizedBox(width: width, child: child))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaSection extends StatelessWidget {
  const _MediaSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth >= 680
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: children
                      .map((child) => SizedBox(width: width, child: child))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

