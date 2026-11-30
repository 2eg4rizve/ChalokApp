import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class DriversScreen extends StatefulWidget {
  const DriversScreen({super.key});

  @override
  State<DriversScreen> createState() => _DriversScreenState();
}

class _DriversScreenState extends State<DriversScreen> {
  late Future<dynamic> _future;
  String _query = '';
  String? _loadedScope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context.watch<AppController>().selectedGarageId ?? '';
    if (_loadedScope != scope) {
      _loadedScope = scope;
      _load();
    }
  }

  void _load() {
    final controller = context.read<AppController>();
    final garageId = controller.selectedGarageId;
    _future = controller.cachedGet(
      'drivers_' + (garageId ?? 'all'),
      ApiPaths.drivers,
      query: garageId == null ? null : {'garageId': garageId},
    );
  }

  Future<void> _addDriver() async {
    final controller = context.read<AppController>();
    final garage = TextEditingController(
      text: controller.selectedGarageId ?? controller.user?.garageId ?? '',
    );
    final nameBn = TextEditingController();
    final nameEn = TextEditingController();
    final phone = TextEditingController();
    final email = TextEditingController();
    final license = TextEditingController();
    final nomineeBn = TextEditingController();
    final nomineeEn = TextEditingController();
    final nomineeRelation = TextEditingController();
    final nomineePhone = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('নতুন চালক ও nominee'),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                children: [
                  _dialogField(garage, 'Garage ID', required: true),
                  _dialogField(nameBn, 'চালকের বাংলা নাম', required: true),
                  _dialogField(nameEn, 'Driver name (English)', required: true),
                  _dialogField(phone, 'ফোন', required: true),
                  _dialogField(email, 'ইমেইল'),
                  _dialogField(license, 'লাইসেন্স নম্বর'),
                  const Divider(height: 28),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Nominee information (ঐচ্ছিক)',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _dialogField(nomineeBn, 'Nominee বাংলা নাম'),
                  _dialogField(nomineeEn, 'Nominee English name'),
                  _dialogField(nomineeRelation, 'সম্পর্ক'),
                  _dialogField(nomineePhone, 'Nominee ফোন'),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('চালক যোগ করুন'),
          ),
        ],
      ),
    );

    if (save == true && mounted) {
      final hasNominee = nomineeBn.text.trim().isNotEmpty ||
          nomineeEn.text.trim().isNotEmpty ||
          nomineeRelation.text.trim().isNotEmpty;
      final synced = await controller.mutate(
        'POST',
        ApiPaths.addDriver,
        {
          'garageId': garage.text.trim(),
          'nameBn': nameBn.text.trim(),
          'nameEn': nameEn.text.trim(),
          'phone': phone.text.trim(),
          if (email.text.trim().isNotEmpty) 'email': email.text.trim(),
          if (license.text.trim().isNotEmpty)
            'licenseNo': license.text.trim(),
          if (hasNominee)
            'nominee': {
              'nameBn': nomineeBn.text.trim(),
              'nameEn': nomineeEn.text.trim(),
              'relation': nomineeRelation.text.trim(),
              if (nomineePhone.text.trim().isNotEmpty)
                'phone': nomineePhone.text.trim(),
            },
        },
      );
      if (mounted) {
        setState(_load);
        _message(
          synced ? 'চালক যোগ হয়েছে।' : 'Offline-এ save হয়েছে।',
        );
      }
    }

    for (final item in [
      garage,
      nameBn,
      nameEn,
      phone,
      email,
      license,
      nomineeBn,
      nomineeEn,
      nomineeRelation,
      nomineePhone,
    ]) {
      item.dispose();
    }
  }

  Widget _dialogField(
    TextEditingController controller,
    String label, {
    bool required = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        validator: required
            ? (value) =>
                (value?.trim().isEmpty ?? true) ? label + ' লিখুন' : null
            : null,
      ),
    );
  }

  Future<void> _rateDriver(Map<String, dynamic> driver) async {
    var rating = ((driver['rating'] as num?)?.toDouble() ?? 0)
        .clamp(0.0, 5.0)
        .toDouble();
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Driver review / rating'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  rating.toStringAsFixed(1) + ' / 5',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Slider(
                  value: rating,
                  min: 0,
                  max: 5,
                  divisions: 10,
                  onChanged: (value) =>
                      setDialogState(() => rating = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('বাতিল'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('সংরক্ষণ'),
            ),
          ],
        ),
      ),
    );
    if (save != true || !mounted) return;
    await context.read<AppController>().mutate(
      'PATCH',
      ApiPaths.updateDriver((driver['id'] ?? '').toString()),
      {'rating': rating},
    );
    if (mounted) {
      setState(_load);
      _message('Driver rating update হয়েছে।');
    }
  }

  Future<void> _uploadLicense(Map<String, dynamic> driver) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.path == null) return;
    final error = await context.read<AppController>().uploadAttachment(
          filePath: file.path!,
          fileName: file.name,
          entityType: 'DRIVER',
          entityId: (driver['id'] ?? '').toString(),
          kind: 'LICENSE_FRONT',
        );
    if (mounted) {
      _message(error ?? 'লাইসেন্স document upload হয়েছে।', error: error != null);
    }
  }

  void _message(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? AppColors.danger : AppColors.forest,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Column(
            children: [
              PageHeader(
                title: 'চালক',
                subtitle: 'Driver, nominee, license ও rating management',
                action: FilledButton.icon(
                  onPressed: _addDriver,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('চালক যোগ করুন'),
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                onChanged: (value) =>
                    setState(() => _query = value.toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'নাম, ফোন বা লাইসেন্স দিয়ে খুঁজুন',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: FutureBuilder<dynamic>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const ShimmerBox(height: 400);
                    }
                    final raw = snapshot.data;
                    final source = raw is List ? raw : const [];
                    final items = source.where((entry) {
                      final value = entry as Map;
                      final text = [
                        value['nameBn'],
                        value['nameEn'],
                        value['phone'],
                        value['licenseNo'],
                      ].join(' ').toLowerCase();
                      return text.contains(_query);
                    }).toList();
                    if (items.isEmpty) {
                      return const EmptyState(
                        icon: Icons.badge_outlined,
                        title: 'কোনো চালক পাওয়া যায়নি',
                        message: 'চালক যোগ করলে এখানে দেখা যাবে।',
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: () async {
                        setState(_load);
                        await _future;
                      },
                      child: ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final driver = Map<String, dynamic>.from(
                            items[index] as Map,
                          );
                          return _DriverCard(
                            item: driver,
                            onRate: () => _rateDriver(driver),
                            onLicense: () => _uploadLicense(driver),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({
    required this.item,
    required this.onRate,
    required this.onLicense,
  });

  final Map<String, dynamic> item;
  final VoidCallback onRate;
  final VoidCallback onLicense;

  @override
  Widget build(BuildContext context) {
    final available = item['isAvailable'] == true;
    final rating = (item['rating'] as num?)?.toDouble() ?? 0;
    final nominee = item['nominee'] is Map ? item['nominee'] as Map : null;
    final imageUrl = AppConfig.assetUrl(item['photoUrl'] as String?);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.mint,
              backgroundImage:
                  imageUrl.isEmpty ? null : NetworkImage(imageUrl),
              child: imageUrl.isEmpty
                  ? const Icon(Icons.person_rounded, color: AppColors.forest)
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (item['nameBn'] ?? item['nameEn'] ?? 'নাম নেই').toString(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text((item['phone'] ?? '').toString()),
                  if (nominee != null)
                    Text(
                      'Nominee: ' +
                          (nominee['nameBn'] ?? nominee['nameEn'] ?? '')
                              .toString() +
                          ' (' +
                          (nominee['relation'] ?? '').toString() +
                          ')',
                    ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [
                      StatusPill(
                        available ? 'উপলভ্য' : 'যাত্রায়',
                        color: available
                            ? AppColors.emerald
                            : const Color(0xFFD9862E),
                      ),
                      StatusPill(
                        '★ ' + rating.toStringAsFixed(1),
                        color: AppColors.blue,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'লাইসেন্স upload',
              onPressed: onLicense,
              icon: const Icon(Icons.upload_file_rounded),
            ),
            IconButton(
              tooltip: 'Review',
              onPressed: onRate,
              icon: const Icon(Icons.rate_review_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

