import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}
class _ProfileScreenState extends State<ProfileScreen> {
  bool _uploading = false;

  Future<void> _editProfile() async {
    final controller = context.read<AppController>();
    final name = TextEditingController(text: controller.user?.name ?? '');
    final phone = TextEditingController(text: controller.user?.phone ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('প্রোফাইল আপডেট'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'নাম'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'ফোন'),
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
    );
    if (saved == true && mounted) {
      final error = await controller.updateProfile({
        'name': name.text.trim(),
        'phone': phone.text.trim(),
      });
      if (mounted) _message(error ?? 'প্রোফাইল আপডেট হয়েছে।', error: error != null);
    }
    name.dispose();
    phone.dispose();
  }

  Future<void> _pickProfilePicture() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.path == null) {
      _message('এই platform-এ file path পাওয়া যায়নি।', error: true);
      return;
    }
    setState(() => _uploading = true);
    final error = await context
        .read<AppController>()
        .uploadProfilePicture(file.path!, file.name);
    if (!mounted) return;
    setState(() => _uploading = false);
    _message(error ?? 'Profile picture update হয়েছে।', error: error != null);
  }

  Future<void> _uploadDocument() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    final user = context.read<AppController>().user;
    if (file.path == null || user == null) {
      _message('Document upload করা যায়নি।', error: true);
      return;
    }
    setState(() => _uploading = true);
    final error = await context.read<AppController>().uploadAttachment(
          filePath: file.path!,
          fileName: file.name,
          entityType: 'USER',
          entityId: user.id,
          kind: 'OTHER',
        );
    if (!mounted) return;
    setState(() => _uploading = false);
    _message(error ?? 'Document upload হয়েছে।', error: error != null);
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
    final controller = context.watch<AppController>();
    final user = controller.user;
    final imageUrl = AppConfig.assetUrl(user?.image);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              PageHeader(
                title: 'প্রোফাইল',
                subtitle: 'অ্যাকাউন্ট, ছবি, document ও app preference',
                action: FilledButton.tonalIcon(
                  onPressed: _editProfile,
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: AppColors.mint,
                            backgroundImage:
                                imageUrl.isEmpty ? null : NetworkImage(imageUrl),
                            child: imageUrl.isEmpty
                                ? Text(
                                    (user?.name ?? 'চ').characters.first,
                                    style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.forest,
                                    ),
                                  )
                                : null,
                          ),
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: IconButton.filled(
                              tooltip: 'ছবি পরিবর্তন',
                              onPressed:
                                  _uploading ? null : _pickProfilePicture,
                              icon: const Icon(Icons.camera_alt_rounded),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        user?.name ?? 'ব্যবহারকারী',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      Text(user?.email ?? ''),
                      if ((user?.phone ?? '').isNotEmpty) Text(user!.phone),
                      const SizedBox(height: 10),
                      StatusPill(
                        (user?.role ?? 'USER').replaceAll('_', ' '),
                        color: AppColors.blue,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      value: controller.darkMode,
                      onChanged: (_) => controller.toggleTheme(),
                      secondary: const Icon(Icons.dark_mode_outlined),
                      title: const Text(
                        'Dark mode',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle:
                          const Text('কম আলোতে আরামদায়ক অভিজ্ঞতা'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.upload_file_rounded),
                      title: const Text(
                        'Asset / document upload',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: const Text('JPG, PNG অথবা PDF'),
                      trailing: _uploading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : IconButton(
                              onPressed: _uploadDocument,
                              icon: const Icon(Icons.add_rounded),
                            ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.sync_rounded),
                      title: const Text(
                        'Offline sync',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        controller.pendingCount.toString() +
                            'টি pending পরিবর্তন',
                      ),
                      trailing: controller.isSyncing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : IconButton(
                              onPressed: controller.isOnline
                                  ? controller.syncPending
                                  : null,
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: controller.signOut,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('লগ আউট'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
