import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../core/media_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/chalok_logo.dart';
import '../widgets/common.dart';
import '../widgets/media_picker_field.dart';

String _garageValue(Map<String, dynamic> garage, String key) =>
    (garage[key] ?? '').toString();

class GarageAccessScreen extends StatefulWidget {
  const GarageAccessScreen({super.key});

  @override
  State<GarageAccessScreen> createState() => _GarageAccessScreenState();
}

class _GarageAccessScreenState extends State<GarageAccessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameBn = TextEditingController();
  final _nameEn = TextEditingController();
  final _location = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _description = TextEditingController();
  PickedMedia? _logo;

  late Future<dynamic> _future;
  bool _submitting = false;
  String? _reviewingId;

  bool get _isAdmin {
    final role = context.read<AppController>().user?.role;
    return role == 'ADMIN' || role == 'SUPER_ADMIN';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final controller = context.read<AppController>();
    _future = controller.cachedGet(
      _isAdmin ? 'all_garages' : 'my_garages',
      _isAdmin ? ApiPaths.garages : ApiPaths.myGarages,
    );
  }

  @override
  void dispose() {
    for (final controller in [
      _nameBn,
      _nameEn,
      _location,
      _phone,
      _email,
      _description,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final controller = context.read<AppController>();
      final fields = <String, dynamic>{
          'nameBn': _nameBn.text.trim(),
          'nameEn': _nameEn.text.trim(),
          'location': _location.text.trim(),
          if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
          if (_email.text.trim().isNotEmpty) 'email': _email.text.trim(),
          if (_description.text.trim().isNotEmpty)
            'description': _description.text.trim(),
        };
      final synced = _logo == null
          ? await controller.mutate('POST', ApiPaths.garages, fields)
          : await controller.submitMultipart(
              method: 'POST',
              path: ApiPaths.garages,
              filePath: _logo!.path,
              fileName: _logo!.name,
              fields: fields,
            ) != null;
      if (!mounted) return;
      _load();
      setState(() => _submitting = false);
      _message(
        synced
            ? 'গ্যারেজ আবেদন জমা হয়েছে। Admin review-এর অপেক্ষায় আছে।'
            : 'Offline-এ আবেদন save হয়েছে। Online হলে sync হবে।',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _message('$error', isError: true);
    }
  }

  Future<void> _review(String garageId, bool approved) async {
    setState(() => _reviewingId = garageId);
    try {
      await context.read<AppController>().mutate(
        'PATCH',
        ApiPaths.reviewGarage(garageId),
        {
          'approved': approved,
          'approvalRemarks': approved
              ? 'Approved by administrator.'
              : 'Rejected by administrator.',
        },
      );
      if (!mounted) return;
      _load();
      setState(() => _reviewingId = null);
      _message(approved ? 'গ্যারেজ অনুমোদিত হয়েছে।' : 'আবেদন বাতিল হয়েছে।');
    } catch (error) {
      if (!mounted) return;
      setState(() => _reviewingId = null);
      _message('$error', isError: true);
    }
  }

  Future<void> _setStatus(String garageId, bool isActive) async {
    setState(() => _reviewingId = garageId);
    try {
      await context.read<AppController>().mutate(
        'PATCH',
        ApiPaths.garageStatus(garageId),
        {'isActive': isActive},
      );
      if (!mounted) return;
      _load();
      setState(() => _reviewingId = null);
      _message(isActive ? 'গ্যারেজ চালু হয়েছে।' : 'গ্যারেজ disable হয়েছে।');
    } catch (error) {
      if (!mounted) return;
      setState(() => _reviewingId = null);
      _message('$error', isError: true);
    }
  }

  Future<void> _refresh() async {
    final refreshed = await context.read<AppController>().refreshUser();
    if (!mounted) return;
    _load();
    setState(() {});
    if (!refreshed) _message('Refresh করা যায়নি।', isError: true);
  }

  void _message(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.danger : AppColors.forest,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final content = RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<dynamic>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: const [ShimmerBox(height: 420)],
            );
          }
          final raw = snapshot.data;
          final garages = raw is List
              ? raw.whereType<Map>().map(Map<String, dynamic>.from).toList()
              : <Map<String, dynamic>>[];
          return _isAdmin ? _adminView(garages) : _userView(garages);
        },
      ),
    );
    if (_isAdmin) return content;
    return Scaffold(
      appBar: AppBar(
        title: const ChalokLogo(size: 40),
        actions: [
          IconButton(
            tooltip: 'Theme',
            onPressed: controller.toggleTheme,
            icon: Icon(
              controller.darkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          TextButton.icon(
            onPressed: controller.signOut,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('লগ আউট'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: content,
    );
  }

  Widget _userView(List<Map<String, dynamic>> garages) {
    final garage = garages.isEmpty ? null : garages.first;
    final approved = garage?['isVerified'] == true;
    final remarks =
        garage == null ? '' : _garageValue(garage, 'approvalRemarks').trim();
    final rejected = !approved && remarks.isNotEmpty;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageHeader(
                  title: 'গ্যারেজ আবেদন',
                  subtitle:
                      'অনুমোদনের পর account স্বয়ংক্রিয়ভাবে Garage Owner হবে',
                ),
                const SizedBox(height: 20),
                if (garage != null) ...[
                  _statusCard(garage, approved: approved, rejected: rejected),
                  const SizedBox(height: 18),
                ],
                if (garage == null || rejected)
                  _requestForm(isResubmission: rejected),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusCard(
    Map<String, dynamic> garage, {
    required bool approved,
    required bool rejected,
  }) {
    final color = approved
        ? AppColors.emerald
        : rejected
            ? AppColors.danger
            : const Color(0xFFD9862E);
    final title = approved
        ? 'গ্যারেজ অনুমোদিত'
        : rejected
            ? 'আবেদন বাতিল হয়েছে'
            : 'Review-এর অপেক্ষায়';
    final message = approved
        ? 'Refresh করলে Garage Owner-এর সব feature চালু হবে।'
        : rejected
            ? _garageValue(garage, 'approvalRemarks')
            : 'Admin অথবা Super Admin আবেদনটি review করবেন।';

    return Card(
      color: color.withValues(alpha: .07),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: .14),
              foregroundColor: color,
              child: Icon(
                approved
                    ? Icons.verified_rounded
                    : rejected
                        ? Icons.cancel_rounded
                        : Icons.hourglass_top_rounded,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(message),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Account refresh',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requestForm({required bool isResubmission}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isResubmission ? 'আবার আবেদন করুন' : 'নতুন গ্যারেজ তৈরি করুন',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                isResubmission
                    ? 'তথ্য সংশোধন করে আবার review-এর জন্য পাঠান।'
                    : 'তথ্য পূরণ করলে Admin/Super Admin review করবেন।',
              ),
              const SizedBox(height: 22),
              LayoutBuilder(
                builder: (context, constraints) {
                  final fields = [
                    _field(_nameBn, 'গ্যারেজের বাংলা নাম', required: true),
                    _field(_nameEn, 'Garage name (English)', required: true),
                    _field(_location, 'লোকেশন', required: true),
                    _field(_phone, 'ফোন নম্বর'),
                    _field(_email, 'ইমেইল'),
                    MediaPickerField(
                      label: 'গ্যারেজ logo / ছবি',
                      helperText: 'ক্যামেরা অথবা device থেকে upload করুন',
                      initialValue: _logo,
                      onChanged: (value) => _logo = value,
                    ),
                  ];
                  if (constraints.maxWidth < 680) {
                    return Column(
                      children: fields
                          .map(
                            (field) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: field,
                            ),
                          )
                          .toList(),
                    );
                  }
                  return Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: fields
                        .map(
                          (field) => SizedBox(
                            width: (constraints.maxWidth - 14) / 2,
                            child: field,
                          ),
                        )
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _description,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'বিস্তারিত (ঐচ্ছিক)',
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _submitting ? null : _submitRequest,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  isResubmission ? 'পুনরায় আবেদন পাঠান' : 'আবেদন পাঠান',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      validator: required
          ? (value) => (value?.trim().isEmpty ?? true) ? '$label লিখুন' : null
          : null,
    );
  }

  Widget _adminView(List<Map<String, dynamic>> garages) {
    garages.sort((a, b) => _rank(a).compareTo(_rank(b)));
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageHeader(
                  title: 'গ্যারেজ অনুমোদন',
                  subtitle: 'Pending আবেদন review করুন — মোট ' +
                      garages.length.toString() +
                      'টি',
                ),
                const SizedBox(height: 20),
                if (garages.isEmpty)
                  const EmptyState(
                    icon: Icons.warehouse_outlined,
                    title: 'কোনো আবেদন নেই',
                    message: 'নতুন গ্যারেজ আবেদন এখানে দেখা যাবে।',
                  )
                else
                  ...garages.map(_adminGarageCard),
              ],
            ),
          ),
        ),
      ],
    );
  }

  int _rank(Map<String, dynamic> garage) {
    if (garage['isVerified'] == true) return 2;
    if (_garageValue(garage, 'approvalRemarks').trim().isNotEmpty) return 1;
    return 0;
  }

  Widget _adminGarageCard(Map<String, dynamic> garage) {
    final id = _garageValue(garage, 'id');
    final approved = garage['isVerified'] == true;
    final isActive = garage['isActive'] == true;
    final remarks = _garageValue(garage, 'approvalRemarks').trim();
    final pending = !approved && remarks.isEmpty;
    final busy = _reviewingId == id;
    final statusColor = approved
        ? AppColors.emerald
        : pending
            ? const Color(0xFFD9862E)
            : AppColors.danger;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Wrap(
            spacing: 18,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const CircleAvatar(
                radius: 25,
                backgroundColor: AppColors.mint,
                child: Icon(
                  Icons.warehouse_rounded,
                  color: AppColors.forest,
                ),
              ),
              SizedBox(
                width: 420,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _garageValue(garage, 'nameBn').isNotEmpty
                          ? _garageValue(garage, 'nameBn')
                          : _garageValue(garage, 'nameEn'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(_garageValue(garage, 'location')),
                    if (remarks.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(remarks),
                    ],
                  ],
                ),
              ),
              StatusPill(
                approved ? 'APPROVED' : pending ? 'PENDING' : 'REJECTED',
                color: statusColor,
              ),
              if (!approved)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: busy ? null : () => _review(id, false),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Reject'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: busy ? null : () => _review(id, true),
                      icon: busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded),
                      label: const Text('Accept'),
                    ),
                  ],
                ),
              if (approved)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => _setStatus(id, !isActive),
                      icon: Icon(
                        isActive
                            ? Icons.pause_circle_outline_rounded
                            : Icons.play_circle_outline_rounded,
                      ),
                      label: Text(isActive ? 'Disable' : 'Enable'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: busy
                          ? null
                          : () => context
                              .read<AppController>()
                              .selectGarage(id, openDashboard: true),
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Open'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

