import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

enum MediaPickSource { camera, gallery, file }

class PickedMedia {
  const PickedMedia({
    required this.path,
    required this.name,
    this.mimeType,
    required this.source,
  });

  final String path;
  final String name;
  final String? mimeType;
  final MediaPickSource source;
}

abstract final class MediaPicker {
  static final ImagePicker _imagePicker = ImagePicker();

  static bool get supportsCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<PickedMedia?> pickImage(
    BuildContext context, {
    String title = 'ছবি যোগ করুন',
  }) async {
    final source = await showModalBottomSheet<MediaPickSource>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => _SourceSheet(
        title: title,
        showCamera: supportsCamera,
      ),
    );
    if (source == null) return null;

    if (source == MediaPickSource.file) {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (result == null || result.files.isEmpty) return null;
      final file = result.files.single;
      if (file.path == null || file.path!.isEmpty) return null;
      return PickedMedia(
        path: file.path!,
        name: file.name,
        source: source,
      );
    }

    final image = await _imagePicker.pickImage(
      source: source == MediaPickSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 88,
      maxWidth: 2200,
      maxHeight: 2200,
      requestFullMetadata: false,
    );
    if (image == null) return null;
    return PickedMedia(
      path: image.path,
      name: image.name,
      mimeType: image.mimeType,
      source: source,
    );
  }

  static Future<PickedMedia?> pickDocument({
    List<String> allowedExtensions = const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
  }) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.single;
    if (file.path == null || file.path!.isEmpty) return null;
    return PickedMedia(
      path: file.path!,
      name: file.name,
      source: MediaPickSource.file,
    );
  }
}

class _SourceSheet extends StatelessWidget {
  const _SourceSheet({
    required this.title,
    required this.showCamera,
  });

  final String title;
  final bool showCamera;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'ছবি সরাসরি server-এ upload হবে—কোনো external URL নয়।',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (showCamera)
                  _SourceTile(
                    icon: Icons.photo_camera_rounded,
                    title: 'ক্যামেরা',
                    subtitle: 'এখনই ছবি তুলুন',
                    color: const Color(0xFF0D7A68),
                    onTap: () =>
                        Navigator.pop(context, MediaPickSource.camera),
                  ),
                _SourceTile(
                  icon: Icons.photo_library_rounded,
                  title: 'গ্যালারি',
                  subtitle: 'ডিভাইসের ছবি নিন',
                  color: const Color(0xFF4E68D8),
                  onTap: () =>
                      Navigator.pop(context, MediaPickSource.gallery),
                ),
                _SourceTile(
                  icon: Icons.folder_open_rounded,
                  title: 'ফাইল',
                  subtitle: 'JPG, PNG বা WebP',
                  color: const Color(0xFFE08A2E),
                  onTap: () => Navigator.pop(context, MediaPickSource.file),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 174,
      child: Material(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  child: Icon(icon),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

