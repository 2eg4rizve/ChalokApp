import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../core/media_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'driver_form_dialog.dart';

class DriversScreen extends StatefulWidget {
  const DriversScreen({super.key});
  @override
  State<DriversScreen> createState() => _DriversScreenState();
}

class _DriversScreenState extends State<DriversScreen> {
  late Future<dynamic> _future;
  String _query = '';
  String _availability = 'ALL';
  String _verification = 'ALL';
  String _activity = 'ALL';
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
      'drivers_${garageId ?? 'all'}',
      ApiPaths.drivers,
      query: garageId == null ? null : {'garageId': garageId},
    );
  }

  Future<void> _addDriver() async {
    final saved = await showAddDriverDialog(context);
    if (!mounted || !saved) return;
    setState(_load);
    _message('চালক ও Nominee সফলভাবে যোগ হয়েছে।');
  }

  Future<void> _editDriver(Map<String, dynamic> driver) async {
    final saved = await showEditDriverDialog(context, driver);
    if (!mounted || !saved) return;
    setState(_load);
    _message('চালক ও Nominee তথ্য update হয়েছে।');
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
                  '${rating.toStringAsFixed(1)} / 5',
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
    if (!mounted) return;
    setState(_load);
    _message('Driver rating update হয়েছে।');
  }

  Future<void> _replaceLicense(Map<String, dynamic> driver) async {
    final file = await MediaPicker.pickImage(
      context,
      title: 'Licence front update',
    );
    if (file == null || !mounted) return;
    final error = await context.read<AppController>().uploadAttachment(
          filePath: file.path,
          fileName: file.name,
          entityType: 'DRIVER',
          entityId: (driver['id'] ?? '').toString(),
          kind: 'LICENSE_FRONT',
        );
    if (!mounted) return;
    _message(error ?? 'Licence document upload হয়েছে।', error: error != null);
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

  bool _matches(Map<String, dynamic> driver) {
    final nominee = driver['nominee'];
    final text = [
      driver['nameBn'],
      driver['nameEn'],
      driver['phone'],
      driver['email'],
      driver['nidNumber'],
      driver['licenseNo'],
      if (nominee is Map) ...nominee.values,
    ].join(' ').toLowerCase();
    if (!text.contains(_query)) return false;
    if (_availability == 'AVAILABLE' && driver['isAvailable'] != true) {
      return false;
    }
    if (_availability == 'BUSY' && driver['isAvailable'] == true) return false;
    if (_verification == 'VERIFIED' && driver['isVerified'] != true) {
      return false;
    }
    if (_verification == 'PENDING' && driver['isVerified'] == true) {
      return false;
    }
    if (_activity == 'ACTIVE' && driver['isActive'] != true) return false;
    if (_activity == 'INACTIVE' && driver['isActive'] == true) return false;
    return true;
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
                subtitle:
                    'Driver, বাধ্যতামূলক Nominee, NID, licence ও rating management',
                action: FilledButton.icon(
                  onPressed: _addDriver,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('চালক যোগ করুন'),
                ),
              ),
              const SizedBox(height: 18),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final search = TextField(
                        onChanged: (value) => setState(
                          () => _query = value.trim().toLowerCase(),
                        ),
                        decoration: const InputDecoration(
                          hintText:
                              'নাম, NID, ফোন, licence বা Nominee দিয়ে খুঁজুন',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      );
                      final chips = Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          ...['ALL', 'AVAILABLE', 'BUSY'].map(
                            (value) => ChoiceChip(
                              label: Text(value),
                              selected: _availability == value,
                              onSelected: (_) =>
                                  setState(() => _availability = value),
                            ),
                          ),
                          ...['ALL', 'VERIFIED', 'PENDING'].map(
                            (value) => ChoiceChip(
                              avatar: const Icon(Icons.verified_outlined, size: 16),
                              label: Text(value),
                              selected: _verification == value,
                              onSelected: (_) =>
                                  setState(() => _verification = value),
                            ),
                          ),
                          ...['ALL', 'ACTIVE', 'INACTIVE'].map(
                            (value) => ChoiceChip(
                              avatar: const Icon(Icons.toggle_on_outlined, size: 16),
                              label: Text(value),
                              selected: _activity == value,
                              onSelected: (_) =>
                                  setState(() => _activity = value),
                            ),
                          ),
                        ],
                      );
                      if (constraints.maxWidth < 720) {
                        return Column(
                          children: [
                            search,
                            const SizedBox(height: 10),
                            chips,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: search),
                          const SizedBox(width: 12),
                          chips,
                        ],
                      );
                    },
                  ),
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
                    final source = snapshot.data is List
                        ? snapshot.data as List
                        : const [];
                    final items = source
                        .whereType<Map>()
                        .map(Map<String, dynamic>.from)
                        .where(_matches)
                        .toList();
                    if (items.isEmpty) {
                      return const EmptyState(
                        icon: Icons.badge_outlined,
                        title: 'কোনো চালক পাওয়া যায়নি',
                        message:
                            'নতুন চালক যোগ করুন অথবা search/filter পরিবর্তন করুন।',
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
                          final driver = items[index];
                          return _DriverCard(
                            item: driver,
                            onEdit: () => _editDriver(driver),
                            onRate: () => _rateDriver(driver),
                            onLicense: () => _replaceLicense(driver),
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
    required this.onEdit,
    required this.onRate,
    required this.onLicense,
  });

  final Map<String, dynamic> item;
  final VoidCallback onEdit;
  final VoidCallback onRate;
  final VoidCallback onLicense;

  @override
  Widget build(BuildContext context) {
    final available = item['isAvailable'] == true;
    final verified = item['isVerified'] == true;
    final active = item['isActive'] == true;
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
                  Text(
                    '${item['phone'] ?? ''} • NID ${item['nidNumber'] ?? ''}',
                  ),
                  if (nominee != null)
                    Text(
                      'Nominee: ${nominee['nameBn'] ?? nominee['nameEn'] ?? ''} '
                      '(${nominee['relation'] ?? ''}) • ${nominee['phone'] ?? ''}',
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
                        verified ? 'Verified' : 'Pending verification',
                        color: verified ? AppColors.blue : AppColors.amber,
                      ),
                      StatusPill(
                        active ? 'Active' : 'Inactive',
                        color: active ? AppColors.emerald : AppColors.danger,
                      ),
                      StatusPill(
                        '★ ${rating.toStringAsFixed(1)}',
                        color: AppColors.blue,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'license') onLicense();
                if (value == 'rating') onRate();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit_rounded),
                    title: Text('Driver ও Nominee edit'),
                  ),
                ),
                PopupMenuItem(
                  value: 'license',
                  child: ListTile(
                    leading: Icon(Icons.upload_file_rounded),
                    title: Text('Licence update'),
                  ),
                ),
                PopupMenuItem(
                  value: 'rating',
                  child: ListTile(
                    leading: Icon(Icons.rate_review_rounded),
                    title: Text('Review / rating'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

