import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/chalok_logo.dart';
import 'dashboard_screen.dart';
import 'drivers_screen.dart';
import 'garage_access_screen.dart';
import 'movements_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'vehicles_screen.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final role = controller.user?.role ?? 'USER';

    // A newly registered user has one responsibility: submit and track a
    // garage request. Operational modules remain unavailable until approval.
    if (role == 'USER') return const GarageAccessScreen();

    final entries = _entriesFor(role);
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 1050;
        final rawIndex =
            controller.navigationIndex.clamp(0, entries.length - 1);
        final mobileIndexes = entries.length <= 5
            ? List<int>.generate(entries.length, (index) => index)
            : <int>[0, 1, 2, 3, entries.length - 1];
        final index = desktop || mobileIndexes.contains(rawIndex)
            ? rawIndex
            : mobileIndexes.last;

        final body = Column(
          children: [
            if (!controller.isOnline || controller.pendingCount > 0)
              _SyncBanner(controller: controller),
            if ((role == 'ADMIN' || role == 'SUPER_ADMIN') &&
                controller.selectedGarageId != null)
              _GarageScopeBanner(controller: controller),
            Expanded(child: entries[index].page),
          ],
        );

        if (desktop) {
          return Scaffold(
            body: Row(
              children: [
                _SideNavigation(
                  entries: entries,
                  index: index,
                  onSelect: controller.navigate,
                ),
                Expanded(child: body),
              ],
            ),
          );
        }

        final selectedMobileIndex = mobileIndexes.indexOf(index);
        return Scaffold(
          body: SafeArea(bottom: false, child: body),
          bottomNavigationBar: NavigationBar(
            selectedIndex:
                selectedMobileIndex < 0 ? 0 : selectedMobileIndex,
            onDestinationSelected: (value) =>
                controller.navigate(mobileIndexes[value]),
            destinations: mobileIndexes
                .map(
                  (value) => NavigationDestination(
                    icon: Icon(entries[value].icon),
                    label: entries[value].label,
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }

  List<_NavEntry> _entriesFor(String role) {
    if (role == 'ADMIN' || role == 'SUPER_ADMIN') {
      return const [
        _NavEntry(
          Icons.space_dashboard_rounded,
          'ড্যাশবোর্ড',
          DashboardScreen(),
        ),
        _NavEntry(
          Icons.fact_check_rounded,
          'গ্যারেজ অনুমোদন',
          GarageAccessScreen(),
        ),
        _NavEntry(Icons.route_rounded, 'যাত্রা', MovementsScreen()),
        _NavEntry(Icons.badge_rounded, 'চালক', DriversScreen()),
        _NavEntry(
          Icons.directions_car_filled_rounded,
          'যানবাহন',
          VehiclesScreen(),
        ),
        _NavEntry(
          Icons.notifications_rounded,
          'নোটিফিকেশন',
          NotificationsScreen(),
        ),
        _NavEntry(Icons.person_rounded, 'প্রোফাইল', ProfileScreen()),
      ];
    }

    if (role == 'GARAGE_WONER' || role == 'MANAGER') {
      return const [
        _NavEntry(
          Icons.space_dashboard_rounded,
          'ড্যাশবোর্ড',
          DashboardScreen(),
        ),
        _NavEntry(Icons.route_rounded, 'যাত্রা', MovementsScreen()),
        _NavEntry(Icons.badge_rounded, 'চালক', DriversScreen()),
        _NavEntry(
          Icons.directions_car_filled_rounded,
          'যানবাহন',
          VehiclesScreen(),
        ),
        _NavEntry(
          Icons.notifications_rounded,
          'নোটিফিকেশন',
          NotificationsScreen(),
        ),
        _NavEntry(Icons.person_rounded, 'প্রোফাইল', ProfileScreen()),
      ];
    }

    // DRIVER and any future restricted role cannot access garage operations.
    // Their own account and notifications stay available.
    return const [
      _NavEntry(
        Icons.notifications_rounded,
        'নোটিফিকেশন',
        NotificationsScreen(),
      ),
      _NavEntry(Icons.person_rounded, 'প্রোফাইল', ProfileScreen()),
    ];
  }
}

class _GarageScopeBanner extends StatelessWidget {
  const _GarageScopeBanner({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.forest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.warehouse_rounded, color: Colors.white, size: 17),
            const SizedBox(width: 8),
            Text(
              'Garage scope: ' + (controller.selectedGarageId ?? ''),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => controller.selectGarage(null),
              style: TextButton.styleFrom(foregroundColor: AppColors.amber),
              child: const Text('সব garage'),
            ),
          ],
        ),
      ),
    );
  }
}
class _NavEntry {
  const _NavEntry(this.icon, this.label, this.page);

  final IconData icon;
  final String label;
  final Widget page;
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.entries,
    required this.index,
    required this.onSelect,
  });

  final List<_NavEntry> entries;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.fromLTRB(14, 24, 14, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: ChalokLogo(size: 45),
            ),
          ),
          const SizedBox(height: 34),
          ...entries.indexed.map((entry) {
            final selected = entry.$1 == index;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                selected: selected,
                selectedTileColor:
                    Theme.of(context).colorScheme.primary.withValues(alpha: .1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                leading: Icon(entry.$2.icon),
                title: Text(
                  entry.$2.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () => onSelect(entry.$1),
              ),
            );
          }),
          const Spacer(),
          const Divider(),
          const SizedBox(height: 8),
          Text(
            'Chalok v1.0',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final message = controller.isOnline
        ? controller.pendingCount.toString() + 'টি পরিবর্তন sync হবে'
        : 'Offline mode — পরিবর্তনগুলো নিরাপদে সংরক্ষিত হবে';
    return Material(
      color: controller.isOnline ? AppColors.blue : AppColors.ink,
      child: InkWell(
        onTap: controller.isOnline ? controller.syncPending : null,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  controller.isOnline
                      ? Icons.sync_rounded
                      : Icons.cloud_off_rounded,
                  color: Colors.white,
                  size: 17,
                ),
                const SizedBox(width: 8),
                Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (controller.isSyncing) ...[
                  const SizedBox(width: 12),
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
