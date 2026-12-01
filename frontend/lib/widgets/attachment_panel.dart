import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../theme/app_theme.dart';
import 'common.dart';

class AttachmentPanel extends StatefulWidget {
  const AttachmentPanel({
    super.key,
    required this.entityType,
    required this.entityId,
    this.title = 'সংযুক্ত ফাইল',
    this.canDelete = true,
  });

  final String entityType;
  final String entityId;
  final String title;
  final bool canDelete;

  @override
  State<AttachmentPanel> createState() => _AttachmentPanelState();
}

class _AttachmentPanelState extends State<AttachmentPanel> {
  late Future<dynamic> _future;

  String get _cacheKey =>
      'attachments_${widget.entityType}_${widget.entityId}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AttachmentPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entityType != widget.entityType ||
        oldWidget.entityId != widget.entityId) {
      _load();
    }
  }

  void _load() {
    _future = context.read<AppController>().cachedGet(
          _cacheKey,
          ApiPaths.entityAttachments(widget.entityType, widget.entityId),
        );
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final id = (item['id'] ?? '').toString();
    if (id.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ফাইল সরাবেন?'),
        content: Text((item['fileName'] ?? 'এই attachment').toString()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('সরান'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<AppController>().mutate(
        'DELETE',
        ApiPaths.attachment(id),
        const {},
      );
      if (!mounted) return;
      setState(_load);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  void _preview(Map<String, dynamic> item) {
    final mime = (item['mimeType'] ?? '').toString();
    final url = AppConfig.assetUrl(item['fileUrl'] as String?);
    if (!mime.startsWith('image/') || url.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900, maxHeight: 720),
          child: Stack(
            children: [
              InteractiveViewer(
                minScale: .8,
                maxScale: 5,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const EmptyState(
                    icon: Icons.broken_image_outlined,
                    title: 'ছবি দেখানো যায়নি',
                    message: 'Server file পাওয়া যায়নি।',
                  ),
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: IconButton.filledTonal(
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<dynamic>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const ShimmerBox(height: 130);
        }
        final raw = snapshot.data;
        final items = raw is List
            ? raw.whereType<Map>().map(Map<String, dynamic>.from).toList()
            : <Map<String, dynamic>>[];
        if (items.isEmpty) return const SizedBox.shrink();
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: items
                      .map(
                        (item) => _AttachmentTile(
                          item: item,
                          onPreview: () => _preview(item),
                          onDelete:
                              widget.canDelete ? () => _delete(item) : null,
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.item,
    required this.onPreview,
    this.onDelete,
  });

  final Map<String, dynamic> item;
  final VoidCallback onPreview;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final mime = (item['mimeType'] ?? '').toString();
    final isImage = mime.startsWith('image/');
    final url = AppConfig.assetUrl(item['fileUrl'] as String?);
    return SizedBox(
      width: 190,
      child: Material(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: .55),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isImage ? onPreview : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 104,
                child: isImage && url.isNotEmpty
                    ? Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.broken_image_outlined),
                      )
                    : const Icon(
                        Icons.picture_as_pdf_rounded,
                        size: 44,
                        color: AppColors.danger,
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        (item['kind'] ?? item['fileName'] ?? 'FILE')
                            .toString()
                            .replaceAll('_', ' '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (onDelete != null)
                      IconButton(
                        tooltip: 'Delete',
                        visualDensity: VisualDensity.compact,
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

