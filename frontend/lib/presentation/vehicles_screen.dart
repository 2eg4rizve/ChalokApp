import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../core/media_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/media_picker_field.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  late Future<dynamic> _future;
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
      'vehicles_' + (garageId ?? 'all'),
      ApiPaths.vehicles,
      query: garageId == null ? null : {'garageId': garageId},
    );
  }

  Future<void> _addVehicle() async {
    final controller = context.read<AppController>();
    final garage = TextEditingController(
      text: controller.selectedGarageId ?? controller.user?.garageId ?? '',
    );
    final nameBn = TextEditingController();
    final nameEn = TextEditingController();
    PickedMedia? vehiclePhoto;
    var status = 'IDLE';
    final formKey = GlobalKey<FormState>();

    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('নতুন গাড়ি যোগ করুন'),
          content: SizedBox(
            width: 500,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(garage, 'Garage ID', required: true),
                  _field(nameBn, 'গাড়ির বাংলা নাম', required: true),
                  _field(nameEn, 'Vehicle name (English)', required: true),
                  MediaPickerField(
                    label: 'গাড়ির ছবি',
                    helperText: 'ক্যামেরা অথবা device থেকে ছবি দিন',
                    required: true,
                    onChanged: (value) => vehiclePhoto = value,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: 'IDLE', child: Text('IDLE')),
                      DropdownMenuItem(
                        value: 'RUNNING',
                        child: Text('RUNNING'),
                      ),
                      DropdownMenuItem(
                        value: 'MAINTENANCE',
                        child: Text('MAINTENANCE'),
                      ),
                      DropdownMenuItem(
                        value: 'OUT_OF_SERVICE',
                        child: Text('OUT OF SERVICE'),
                      ),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => status = value ?? 'IDLE'),
                  ),
                ],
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
              child: const Text('যোগ করুন'),
            ),
          ],
        ),
      ),
    );

    if (save == true && mounted) {
      final fields = <String, dynamic>{
          'garageId': garage.text.trim(),
          'nameBn': nameBn.text.trim(),
          'nameEn': nameEn.text.trim(),
          'status': status,
        };
      final synced = await controller.submitMultipart(
            method: 'POST',
            path: ApiPaths.addVehicle,
            filePath: vehiclePhoto!.path,
            fileName: vehiclePhoto!.name,
            fields: fields,
          ) !=
          null;
      if (mounted) {
        setState(_load);
        _message(synced ? 'গাড়ি যোগ হয়েছে।' : 'Offline-এ save হয়েছে।');
      }
    }

    garage.dispose();
    nameBn.dispose();
    nameEn.dispose();
  }

  Widget _field(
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

  Future<void> _uploadFitness(Map<String, dynamic> vehicle) async {
    var kind = 'REGISTRATION';
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Vehicle document type'),
          content: DropdownButtonFormField<String>(
            initialValue: kind,
            items: const [
              DropdownMenuItem(
                value: 'REGISTRATION',
                child: Text('Registration / Fitness'),
              ),
              DropdownMenuItem(
                value: 'INSURANCE',
                child: Text('Insurance'),
              ),
              DropdownMenuItem(
                value: 'TAX_TOKEN',
                child: Text('Tax token'),
              ),
            ],
            onChanged: (value) =>
                setDialogState(() => kind = value ?? 'REGISTRATION'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('বাতিল'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('File বাছাই করুন'),
            ),
          ],
        ),
      ),
    );
    if (proceed != true || !mounted) return;

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.path == null) return;

    final error = await context.read<AppController>().uploadAttachment(
          filePath: file.path!,
          fileName: file.name,
          entityType: 'VEHICLE',
          entityId: (vehicle['id'] ?? '').toString(),
          kind: kind,
        );
    if (mounted) {
      _message(
        error ?? 'Vehicle fitness/document upload হয়েছে।',
        error: error != null,
      );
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
                title: 'যানবাহন',
                subtitle:
                    'Fleet status, fitness, insurance ও tax document',
                action: FilledButton.icon(
                  onPressed: _addVehicle,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('গাড়ি যোগ করুন'),
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: FutureBuilder<dynamic>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const ShimmerBox(height: 400);
                    }
                    final raw = snapshot.data;
                    final items = raw is List ? raw : const [];
                    if (items.isEmpty) {
                      return const EmptyState(
                        icon: Icons.directions_car_outlined,
                        title: 'কোনো যানবাহন পাওয়া যায়নি',
                        message: 'নতুন গাড়ি যোগ করলে এখানে দেখা যাবে।',
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: () async {
                        setState(_load);
                        await _future;
                      },
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 360,
                          mainAxisExtent: 270,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemCount: items.length,
                        itemBuilder: (_, index) {
                          final vehicle = Map<String, dynamic>.from(
                            items[index] as Map,
                          );
                          return _VehicleCard(
                            item: vehicle,
                            onUpload: () => _uploadFitness(vehicle),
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

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.item, required this.onUpload});

  final Map<String, dynamic> item;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final status =
        (item['status'] ?? (item['isActive'] == true ? 'RUNNING' : 'IDLE'))
            .toString();
    final color = switch (status) {
      'RUNNING' => AppColors.emerald,
      'MAINTENANCE' => AppColors.danger,
      'OUT_OF_SERVICE' => Colors.grey,
      _ => const Color(0xFFD9862E),
    };
    final imageUrl = AppConfig.assetUrl(item['image'] as String?);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFE6F3EE), Color(0xFFF8FBF9)],
                ),
              ),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.directions_car_filled_rounded,
                        size: 64,
                        color: AppColors.forest,
                      ),
                    )
                  : const Icon(
                      Icons.directions_car_filled_rounded,
                      size: 64,
                      color: AppColors.forest,
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (item['nameBn'] ?? item['nameEn'] ?? 'যানবাহন')
                            .toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        (item['nameEn'] ?? '').toString(),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                StatusPill(status.replaceAll('_', ' '), color: color),
                IconButton(
                  tooltip: 'Fitness/document upload',
                  onPressed: onUpload,
                  icon: const Icon(Icons.upload_file_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

