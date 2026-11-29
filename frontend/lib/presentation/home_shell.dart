import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/chalok_logo.dart';
import 'dashboard_screen.dart';
import 'drivers_screen.dart';
import 'movements_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'vehicles_screen.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _items = [
    (Icons.space_dashboard_rounded, 'ড্যাশবোর্ড'),
    (Icons.route_rounded, 'যাত্রা'),
    (Icons.badge_rounded, 'চালক'),
    (Icons.directions_car_filled_rounded, 'যানবাহন'),
    (Icons.notifications_rounded, 'নোটিফিকেশন'),
    (Icons.person_rounded, 'প্রোফাইল'),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final pages = const [DashboardScreen(), MovementsScreen(), DriversScreen(), VehiclesScreen(), NotificationsScreen(), ProfileScreen()];
    return LayoutBuilder(builder: (context, constraints) {
      final desktop = constraints.maxWidth >= 1050;
      final index = controller.navigationIndex.clamp(0, pages.length - 1);
      final body = Column(
        children: [
          if (!controller.isOnline || controller.pendingCount > 0)
            _SyncBanner(controller: controller),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: SlideTransition(position: Tween(begin: const Offset(.02, 0), end: Offset.zero).animate(animation), child: child)),
              child: KeyedSubtree(key: ValueKey(index), child: pages[index]),
            ),
          ),
        ],
      );
      if (desktop) {
        return Scaffold(body: Row(children: [
          _SideNavigation(index: index, onSelect: controller.navigate),
          Expanded(child: body),
        ]));
      }
      return Scaffold(
        body: SafeArea(bottom: false, child: body),
        bottomNavigationBar: NavigationBar(
          selectedIndex: switch (index) { 0 => 0, 1 => 1, 2 => 2, 3 => 3, _ => 4 },
          onDestinationSelected: (value) => controller.navigate([0, 1, 2, 3, 5][value]),
          destinations: [0, 1, 2, 3, 5]
              .map((value) => NavigationDestination(
                    icon: Icon(_items[value].$1),
                    label: _items[value].$2,
                  ))
              .toList(),
        ),
      );
    });
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({required this.index, required this.onSelect});
  final int index; final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => Container(
        width: 250,
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.fromLTRB(14, 24, 14, 16),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(28)),
        child: Column(children: [
          const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: ChalokLogo(size: 45))),
          const SizedBox(height: 34),
          ...HomeShell._items.indexed.map((entry) {
            final selected = entry.$1 == index;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                selected: selected,
                selectedTileColor: Theme.of(context).colorScheme.primary.withValues(alpha: .1),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                leading: Icon(entry.$2.$1),
                title: Text(entry.$2.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => onSelect(entry.$1),
              ),
            );
          }),
          const Spacer(),
          const Divider(),
          const SizedBox(height: 8),
          Text('Chalok v1.0', style: Theme.of(context).textTheme.bodySmall),
        ]),
      );
}

class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.controller});
  final AppController controller;
  @override
  Widget build(BuildContext context) => Material(
        color: controller.isOnline ? AppColors.blue : AppColors.ink,
        child: InkWell(
          onTap: controller.isOnline ? controller.syncPending : null,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(controller.isOnline ? Icons.sync_rounded : Icons.cloud_off_rounded, color: Colors.white, size: 17),
                const SizedBox(width: 8),
                Text(
                  controller.isOnline ? '${controller.pendingCount}টি পরিবর্তন sync হবে' : 'Offline mode — পরিবর্তনগুলো নিরাপদে সংরক্ষিত হবে',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                if (controller.isSyncing) ...[const SizedBox(width: 12), const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))],
              ]),
            ),
          ),
        ),
      );
}
