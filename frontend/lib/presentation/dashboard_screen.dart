import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<dynamic> _future;
  String? _loadedScope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = context.watch<AppController>();
    final user = controller.user;
    final scope = '${user?.role}|${controller.selectedGarageId ?? user?.garageId ?? ''}';
    if (_loadedScope != scope) {
      _loadedScope = scope;
      _load();
    }
  }

  void _load() {
    final controller = context.read<AppController>();
    final user = controller.user;
    final isAdmin = user?.role == 'ADMIN' || user?.role == 'SUPER_ADMIN';
    final selectedGarageId = isAdmin ? controller.selectedGarageId : null;
    if (!isAdmin && (user?.garageId == null || user!.garageId!.isEmpty)) {
      _future = Future.value(<String, dynamic>{});
      return;
    }
    final path = isAdmin && selectedGarageId == null
        ? ApiPaths.adminDashboard
        : ApiPaths.garageDashboard(selectedGarageId ?? user!.garageId!);
    _future = controller.cachedGet(
      'dashboard_${selectedGarageId ?? user?.garageId ?? 'admin'}',
      path,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppController>().user;
    final isAdmin = user?.role == 'ADMIN' || user?.role == 'SUPER_ADMIN';
    final notificationIndex = isAdmin ? 5 : 4;
    final profileIndex = isAdmin ? 6 : 5;
    return RefreshIndicator(
      onRefresh: () async { setState(_load); await _future; },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              PageHeader(
                title: 'সুপ্রভাত, ${user?.name.split(' ').first ?? 'চালক'}',
                subtitle: 'আজকের fleet operation এক নজরে দেখুন',
                action: Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'নোটিফিকেশন',
                      onPressed: () => context.read<AppController>().navigate(notificationIndex),
                      icon: const Icon(Icons.notifications_none_rounded),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(99),
                      onTap: () => context.read<AppController>().navigate(profileIndex),
                      child: CircleAvatar(backgroundColor: AppColors.mint, child: Text((user?.name ?? 'চ').characters.first, style: const TextStyle(color: AppColors.forest, fontWeight: FontWeight.w900))),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              FutureBuilder<dynamic>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const _DashboardLoading();
                  final data = snapshot.data is Map ? Map<String, dynamic>.from(snapshot.data as Map) : <String, dynamic>{};
                  return _DashboardContent(data: data);
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.data});
  final Map<String, dynamic> data;
  Map<String, dynamic> section(String name) => data[name] is Map ? Map<String, dynamic>.from(data[name] as Map) : {};

  @override
  Widget build(BuildContext context) {
    final fleet = section('fleet'); final drivers = section('drivers'); final movements = section('movements'); final garages = section('garages');
    final cards = [
      ('মোট যানবাহন', '${fleet['totalVehicles'] ?? 0}', Icons.directions_car_filled_rounded, AppColors.forest, '${fleet['runningVehicles'] ?? 0} চলমান'),
      ('উপলভ্য চালক', '${drivers['availableDrivers'] ?? 0}', Icons.badge_rounded, AppColors.blue, '${drivers['totalDrivers'] ?? 0} জন মোট'),
      ('আজকের Gate Out', '${movements['todayTripsOut'] ?? 0}', Icons.north_east_rounded, const Color(0xFFE48B36), '${movements['todayTripsIn'] ?? 0}টি ফিরেছে'),
      ('সক্রিয় গ্যারেজ', '${garages['active'] ?? 0}', Icons.warehouse_rounded, const Color(0xFF8C63D8), '${garages['pendingVerification'] ?? 0} pending'),
    ];
    final recent = data['recentMovements'] is List ? data['recentMovements'] as List : const [];
    return Column(children: [
      LayoutBuilder(builder: (context, constraints) {
        final count = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 580 ? 2 : 1;
        return GridView.count(
          crossAxisCount: count,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: count == 1 ? 2.35 : 1.55,
          children: cards.map((item) => MetricCard(label: item.$1, value: item.$2, icon: item.$3, color: item.$4, caption: item.$5)).toList(),
        );
      }),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final summary = _FleetSummary(fleet: fleet, movements: movements);
        final activity = _RecentActivity(items: recent);
        return wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 4, child: summary), const SizedBox(width: 18), Expanded(flex: 6, child: activity)])
            : Column(children: [summary, const SizedBox(height: 18), activity]);
      }),
    ]);
  }
}

class _FleetSummary extends StatelessWidget {
  const _FleetSummary({required this.fleet, required this.movements});
  final Map<String, dynamic> fleet; final Map<String, dynamic> movements;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Fleet health', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
    const SizedBox(height: 20),
    _bar(context, 'চলমান', fleet['runningVehicles'] ?? 0, fleet['totalVehicles'] ?? 1, AppColors.emerald),
    _bar(context, 'Idle', fleet['idleVehicles'] ?? 0, fleet['totalVehicles'] ?? 1, AppColors.amber),
    _bar(context, 'Maintenance', fleet['maintenanceVehicles'] ?? 0, fleet['totalVehicles'] ?? 1, AppColors.danger),
    const Divider(height: 32),
    Row(children: [const Icon(Icons.route_rounded, color: AppColors.forest), const SizedBox(width: 10), Text('${movements['totalDistanceCoveredKm'] ?? 0} km', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)), const Spacer(), const Text('মোট দূরত্ব')]),
  ])));
  Widget _bar(BuildContext context, String label, dynamic raw, dynamic totalRaw, Color color) {
    final value = (raw as num?)?.toDouble() ?? 0; final total = ((totalRaw as num?)?.toDouble() ?? 1).clamp(1, double.infinity);
    return Padding(padding: const EdgeInsets.only(bottom: 15), child: Column(children: [Row(children: [Text(label), const Spacer(), Text('${value.toInt()}', style: const TextStyle(fontWeight: FontWeight.w800))]), const SizedBox(height: 7), ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: value / total, minHeight: 7, backgroundColor: color.withValues(alpha: .1), color: color))]));
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.items}); final List items;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('সাম্প্রতিক যাত্রা', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
    const SizedBox(height: 12),
    if (items.isEmpty) const SizedBox(height: 230, child: EmptyState(icon: Icons.route_outlined, title: 'এখনও কোনো যাত্রা নেই', message: 'Gate OUT করলে এখানে সর্বশেষ activity দেখা যাবে।')),
    ...items.take(5).map((raw) { final item = Map<String, dynamic>.from(raw as Map); final vehicle = item['vehicle'] is Map ? item['vehicle'] as Map : {}; final driver = item['driver'] is Map ? item['driver'] as Map : {}; final out = item['status'] == 'OUT'; return ListTile(contentPadding: const EdgeInsets.symmetric(vertical: 4), leading: CircleAvatar(backgroundColor: (out ? AppColors.amber : AppColors.emerald).withValues(alpha: .12), child: Icon(out ? Icons.north_east_rounded : Icons.south_west_rounded, color: out ? const Color(0xFFD9862E) : AppColors.emerald)), title: Text('${vehicle['nameBn'] ?? vehicle['nameEn'] ?? 'যানবাহন'}', style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('${driver['nameBn'] ?? driver['nameEn'] ?? 'চালক'} • ${item['destination'] ?? 'গন্তব্য নেই'}'), trailing: StatusPill(out ? 'বাইরে' : 'ফিরেছে', color: out ? const Color(0xFFD9862E) : AppColors.emerald)); }),
  ])));
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();
  @override
  Widget build(BuildContext context) => Column(children: [GridView.count(crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.5, children: const [ShimmerBox(), ShimmerBox(), ShimmerBox(), ShimmerBox()]), const SizedBox(height: 18), const ShimmerBox(height: 320)]);
}

