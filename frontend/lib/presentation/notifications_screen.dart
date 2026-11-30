import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<dynamic> future;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() => future = context.read<AppController>().cachedGet(
        'notifications',
        ApiPaths.notifications,
      );

  Future<void> markAll() async {
    try {
      await context.read<AppController>().mutate(
            'PATCH',
            ApiPaths.markAllRead,
            {},
          );
      setState(load);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              PageHeader(
                title: 'নোটিফিকেশন',
                subtitle: 'গুরুত্বপূর্ণ আপডেট এবং অ্যালার্ট',
                action: TextButton.icon(
                  onPressed: markAll,
                  icon: const Icon(Icons.done_all_rounded),
                  label: const Text('সব পড়েছি'),
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: FutureBuilder<dynamic>(
                  future: future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const ShimmerBox(height: 380);
                    }

                    final raw = snapshot.data;
                    final items = raw is List
                        ? raw
                        : raw is Map && raw['notifications'] is List
                            ? raw['notifications'] as List
                            : const [];

                    if (items.isEmpty) {
                      return const EmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: 'সব পরিষ্কার',
                        message: 'নতুন নোটিফিকেশন এলে এখানে দেখা যাবে।',
                      );
                    }

                    return ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 9),
                      itemBuilder: (_, index) {
                        final item = Map<String, dynamic>.from(
                          items[index] as Map,
                        );
                        final unread = item['isRead'] != true;
                        final color = switch (item['type']) {
                          'ERROR' => AppColors.danger,
                          'WARNING' => const Color(0xFFD9862E),
                          'SUCCESS' => AppColors.emerald,
                          _ => AppColors.blue,
                        };
                        final date = DateTime.tryParse('${item['createdAt']}');

                        return Card(
                          color: unread ? color.withValues(alpha: .055) : null,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.notifications_rounded,
                                color: color,
                              ),
                            ),
                            title: Text(
                              '${item['titleBn'] ?? item['title'] ?? 'নোটিফিকেশন'}',
                              style: TextStyle(
                                fontWeight: unread
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Text(
                                '${item['messageBn'] ?? item['message'] ?? ''}',
                              ),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (unread)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                if (date != null) ...[
                                  const SizedBox(height: 7),
                                  Text(
                                    DateFormat('dd MMM').format(date.toLocal()),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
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

