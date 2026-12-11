import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class ManagerCollectorsScreen extends StatelessWidget {
  const ManagerCollectorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final mgrName = state.currentUser?.name ?? 'Karthik R.';
    final cols = state.collectorsForCurrentManager().isNotEmpty
        ? state.collectorsForCurrentManager()
        : state.collectors;

    return Scaffold(
      backgroundColor: AppColors.surface,
      bottomNavigationBar:
          const RoleBottomNav(role: UserRole.manager, activeIndex: 2),
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              title: 'My Collectors',
              leading: const SizedBox.shrink(),
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text('Mgr: $mgrName',
                    style: AppTypography.labelSm(color: Colors.white)),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: cols.map((c) {
                  final orders = state.parcelsForCollector(c.id);
                  final completed = orders
                      .where((p) => p.status.toLowerCase().contains('deliver'))
                      .length;
                  final pending = orders.length - completed;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: StitchCard(
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.delivery_dining,
                                        color: AppColors.primary),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(c.name,
                                          style: AppTypography.titleMd(
                                              color: AppColors.brandNavy)),
                                      Text(c.phone,
                                          style: AppTypography.monoSm(
                                              color:
                                                  AppColors.onSurfaceVariant)),
                                    ],
                                  ),
                                ],
                              ),
                              StatusBadge(label: c.status),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: KpiTile(
                                  icon: Icons.assignment_outlined,
                                  value: '${orders.length}',
                                  label: 'Assigned',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: KpiTile(
                                  icon: Icons.check_circle_outline,
                                  value: '$completed',
                                  label: 'Completed',
                                  backgroundColor: AppColors.successContainer,
                                  contentColor: AppColors.onSuccessContainer,
                                  iconColor: AppColors.onSuccessContainer,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: KpiTile(
                                  icon: Icons.schedule,
                                  value: '$pending',
                                  label: 'Pending',
                                  backgroundColor: AppColors.warningContainer,
                                  contentColor: AppColors.onWarningContainer,
                                  iconColor: AppColors.onWarningContainer,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: 'Assign Order Details',
                            onPressed: () {
                              state.selectCollector(c.id);
                              Navigator.of(context).pushNamed(
                                  AppRoutes.managerAssignOrderDetails);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ManagerAssignOrderDetailsScreen extends StatelessWidget {
  const ManagerAssignOrderDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final col = state.selectedCollector;
    final orders = state.parcelsForCollector(col.id);
    final pending =
        orders.where((p) => !p.status.toLowerCase().contains('deliver')).length;

    return Scaffold(
      backgroundColor: AppColors.surface,
      bottomNavigationBar:
          const RoleBottomNav(role: UserRole.manager, activeIndex: 2),
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              title: 'Assign Order Details',
              onBack: () => Navigator.of(context).pop(),
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(col.name,
                    style: AppTypography.labelSm(color: Colors.white)),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    color: AppColors.surfaceContainerLow,
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.delivery_dining,
                              color: AppColors.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(col.name,
                                  style: AppTypography.titleMd(
                                      color: AppColors.brandNavy)),
                              Text(
                                '${col.phone} • ${orders.length} Assigned • $pending Pending',
                                style: AppTypography.monoSm(
                                    color: AppColors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(label: col.status),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Assigned Order Details',
                          style: AppTypography.titleMd(
                              color: AppColors.brandNavy)),
                      Text('${orders.length} Orders',
                          style: AppTypography.labelSm(
                              color: AppColors.onSurfaceVariant)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...orders.map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: StitchCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(p.trackingId,
                                            style: AppTypography.monoSm(
                                                color: AppColors.primary)),
                                        const SizedBox(height: 2),
                                        Text(
                                            '${p.senderName} → ${p.destinationName}',
                                            style: AppTypography.titleMd(
                                                color: AppColors.brandNavy)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge(label: p.status),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('Parcel Load',
                                              style: AppTypography.labelSm()),
                                          Text(
                                            '${p.quantity} Boxes • ${p.weightKg} kg',
                                            style: AppTypography.bodySm(
                                                color: AppColors.brandNavy),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('Pickup Location',
                                              style: AppTypography.labelSm()),
                                          Text(
                                            p.senderAddress,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.bodySm(
                                                color: AppColors.brandNavy),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: () {
                                    state.selectParcel(p.id);
                                    Navigator.of(context).pushNamed(
                                        AppRoutes.managerParcelDetails);
                                  },
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                        color: AppColors.outlineVariant),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text('View Details',
                                      style: AppTypography.labelMd(
                                          color: AppColors.brandNavy)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ManagerReportsScreen extends StatefulWidget {
  const ManagerReportsScreen({super.key});

  @override
  State<ManagerReportsScreen> createState() => _ManagerReportsScreenState();
}

class _ManagerReportsScreenState extends State<ManagerReportsScreen> {
  String _rangeLabel = '01 Nov 2026 – 01 Nov 2026';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final parcels = state.visibleParcels;
    final delivered =
        parcels.where((p) => p.status.toLowerCase().contains('deliver')).length;
    final dispatched = parcels
        .where((p) => p.status == 'Dispatched' || p.status == 'In Transit')
        .length;
    final pending = parcels.length - delivered - dispatched;
    final shops = state.shopsForManager(state.currentUser?.id ?? 'u2');

    return Scaffold(
      backgroundColor: AppColors.surface,
      bottomNavigationBar:
          const RoleBottomNav(role: UserRole.manager, activeIndex: 3),
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              title: 'Shop History',
              onBack: () => Navigator.of(context)
                  .pushReplacementNamed(AppRoutes.managerDashboard),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    radius: 12,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    onTap: () async {
                      final r = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2025),
                        lastDate: DateTime(2028),
                      );
                      if (r != null && mounted) {
                        setState(() => _rangeLabel =
                            '${r.start.day.toString().padLeft(2, '0')} Nov 2026 – ${r.end.day.toString().padLeft(2, '0')} Nov 2026');
                      }
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 18, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Text(_rangeLabel,
                                style: AppTypography.bodyMd(
                                    color: AppColors.brandNavy)),
                          ],
                        ),
                        const Icon(Icons.expand_more,
                            color: AppColors.onSurfaceVariant),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Overall Record',
                      style: AppTypography.titleMd(color: AppColors.brandNavy)),
                  const SizedBox(height: 8),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.5,
                    children: [
                      KpiTile(
                          icon: Icons.inventory_2_outlined,
                          value: '${parcels.length}',
                          label: 'Total Parcels'),
                      KpiTile(
                          icon: Icons.check_circle,
                          value: '$delivered',
                          label: 'Delivered'),
                      KpiTile(
                          icon: Icons.local_shipping_outlined,
                          value: '$dispatched',
                          label: 'Dispatched'),
                      KpiTile(
                          icon: Icons.schedule,
                          value: '${pending < 0 ? 0 : pending}',
                          label: 'Pending'),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('By Shop History',
                          style: AppTypography.titleMd(
                              color: AppColors.brandNavy)),
                      Text('${shops.length} Shops',
                          style: AppTypography.labelSm(
                              color: AppColors.onSurfaceVariant)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...shops.map((s) {
                    final shopParcels = parcels
                        .where((p) =>
                            p.sourceName.toLowerCase() == s.name.toLowerCase())
                        .toList();
                    final del = shopParcels
                        .where(
                            (p) => p.status.toLowerCase().contains('deliver'))
                        .length;
                    final disp = shopParcels
                        .where((p) =>
                            p.status == 'Dispatched' ||
                            p.status == 'In Transit')
                        .length;
                    final pend = shopParcels.length - del - disp;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: StitchCard(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.storefront,
                                      size: 18, color: AppColors.primary),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.name,
                                        style: AppTypography.titleMd(
                                            color: AppColors.brandNavy)),
                                    Text(
                                        '${s.branchName} • ${shopParcels.length} Total',
                                        style: AppTypography.bodySm(
                                            color: AppColors.onSurfaceVariant)),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Divider(),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniStat(
                                    bg: AppColors.successContainer,
                                    fg: AppColors.onSuccessContainer,
                                    val: '$del',
                                    label: 'Delivered',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _MiniStat(
                                    bg: AppColors.primaryContainer,
                                    fg: AppColors.primary,
                                    val: '$disp',
                                    label: 'Dispatched',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _MiniStat(
                                    bg: AppColors.surfaceContainerLow,
                                    fg: AppColors.brandNavy,
                                    val: '${pend < 0 ? 0 : pend}',
                                    label: 'Pending',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Shop history report downloaded (CSV).'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.download, color: AppColors.primary),
                    label: Text('Download Shop History',
                        style: AppTypography.labelLg(color: AppColors.primary)),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surfaceContainerLow,
                      side: const BorderSide(color: AppColors.outlineVariant),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9999),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.bg,
    required this.fg,
    required this.val,
    required this.label,
  });
  final Color bg;
  final Color fg;
  final String val;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(val, style: AppTypography.titleMd(color: fg)),
          Text(label, style: AppTypography.labelSm(color: fg)),
        ],
      ),
    );
  }
}

class ManagerSettingsScreen extends StatelessWidget {
  const ManagerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final u = state.currentUser;

    return Scaffold(
      backgroundColor: AppColors.surface,
      bottomNavigationBar:
          const RoleBottomNav(role: UserRole.manager, activeIndex: 4),
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              title: 'Profile & Settings',
              onBack: () => Navigator.of(context)
                  .pushReplacementNamed(AppRoutes.managerDashboard),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    onTap: () => Navigator.of(context)
                        .pushNamed(AppRoutes.managerProfile),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.person,
                              size: 28, color: AppColors.primary),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${u?.name ?? 'Karthik R.'} (M01)',
                                  style: AppTypography.titleMd(
                                      color: AppColors.brandNavy)),
                              Text(
                                '${u?.branchName ?? 'MPT OFFICE'} • ${u?.email ?? 'manager@peramman.com'}',
                                style: AppTypography.bodySm(
                                    color: AppColors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right,
                            color: AppColors.onSurfaceVariant),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  StitchCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          onTap: () => Navigator.of(context)
                              .pushReplacementNamed(
                                  AppRoutes.managerCollectors),
                          leading: const Icon(Icons.delivery_dining,
                              color: AppColors.primary),
                          title: Text('Collector Details',
                              style: AppTypography.titleMd(
                                  color: AppColors.brandNavy)),
                          subtitle: Text('View your assigned Collectors',
                              style: AppTypography.bodySm()),
                          trailing: const Icon(Icons.chevron_right,
                              color: AppColors.onSurfaceVariant),
                        ),
                        const Divider(),
                        ListTile(
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.managerBranchDetails),
                          leading: const Icon(Icons.apartment,
                              color: AppColors.primary),
                          title: Text('My Branch & Assigned Shops',
                              style: AppTypography.titleMd(
                                  color: AppColors.brandNavy)),
                          subtitle: Text('View your assigned branch & shops',
                              style: AppTypography.bodySm()),
                          trailing: const Icon(Icons.chevron_right,
                              color: AppColors.onSurfaceVariant),
                        ),
                        const Divider(),
                        ListTile(
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.managerChangePassword),
                          leading: const Icon(Icons.lock_outline,
                              color: AppColors.primary),
                          title: Text('Change Password',
                              style: AppTypography.titleMd(
                                  color: AppColors.brandNavy)),
                          subtitle: Text('Update your password',
                              style: AppTypography.bodySm()),
                          trailing: const Icon(Icons.chevron_right,
                              color: AppColors.onSurfaceVariant),
                        ),
                        const Divider(),
                        ListTile(
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.rulesRegulations),
                          leading:
                              const Icon(Icons.gavel, color: AppColors.primary),
                          title: Text('Rules & Regulations',
                              style: AppTypography.titleMd(
                                  color: AppColors.brandNavy)),
                          subtitle: Text('Operational & scanning guidelines',
                              style: AppTypography.bodySm()),
                          trailing: const Icon(Icons.chevron_right,
                              color: AppColors.onSurfaceVariant),
                        ),
                        const Divider(),
                        ListTile(
                          onTap: () async {
                            await state.logout();
                            if (context.mounted) {
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                  AppRoutes.login, (_) => false);
                            }
                          },
                          leading:
                              const Icon(Icons.logout, color: AppColors.danger),
                          title: Text('Logout',
                              style: AppTypography.titleMd(
                                  color: AppColors.danger)),
                          subtitle: Text('End your session',
                              style: AppTypography.bodySm()),
                          trailing: const Icon(Icons.chevron_right,
                              color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ManagerProfileScreen extends StatelessWidget {
  const ManagerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final u = context.watch<AppState>().currentUser;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              title: 'Manager Profile',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.person,
                              size: 34, color: AppColors.primary),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(u?.name ?? 'Karthik R.',
                                style: AppTypography.titleLg(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 4),
                            const StatusBadge(
                                label: 'Branch Manager / Collector'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  StitchCard(
                    child: Column(
                      children: [
                        SummaryPair(
                            'Email', u?.email ?? 'manager@peramman.com'),
                        const Divider(height: 20),
                        SummaryPair('Phone', u?.phone ?? '+91 98422 55102'),
                        const Divider(height: 20),
                        SummaryPair('Assigned Branch',
                            '${u?.branchName ?? 'MPT OFFICE'} (${u?.branchCode ?? 'SVK_MPT'})'),
                        const Divider(height: 20),
                        const SummaryPair(
                            'Access Scope', 'Assigned Branch Only'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: 'View My Branch Details',
                    onPressed: () => Navigator.of(context)
                        .pushNamed(AppRoutes.managerBranchDetails),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ManagerBranchDetailsScreen extends StatelessWidget {
  const ManagerBranchDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final u = state.currentUser;
    final branch = state.branches.firstWhere(
      (b) => b.id == u?.branchId,
      orElse: () => state.branches.first,
    );
    final shops = state.shopsForManager(u?.id ?? 'u2');

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              title: 'My Branch Details',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.apartment,
                                  color: AppColors.primary),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(branch.name,
                                    style: AppTypography.titleLg(
                                        color: AppColors.brandNavy)),
                                Text('CODE: ${branch.code}',
                                    style: AppTypography.monoSm(
                                        color: AppColors.onSurfaceVariant)),
                              ],
                            ),
                          ],
                        ),
                        StatusBadge(label: branch.status),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  StitchCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Office & Contact Info',
                            style: AppTypography.titleMd(
                                color: AppColors.brandNavy)),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.location_on_outlined,
                                color: AppColors.primary, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(branch.address,
                                    style: AppTypography.bodyMd())),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.call_outlined,
                                color: AppColors.primary, size: 20),
                            const SizedBox(width: 10),
                            Text(branch.phone, style: AppTypography.bodyMd()),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.schedule,
                                color: AppColors.primary, size: 20),
                            const SizedBox(width: 10),
                            Text(branch.operatingHours,
                                style: AppTypography.bodyMd()),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  StitchCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Mapped Crackers Shops (${shops.length})',
                            style: AppTypography.titleMd(
                                color: AppColors.brandNavy)),
                        const SizedBox(height: 10),
                        ...shops.map((s) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(s.name,
                                      style: AppTypography.bodyMd(
                                          color: AppColors.brandNavy)),
                                  Text(s.shopCode,
                                      style: AppTypography.monoSm(
                                          color: AppColors.onSurfaceVariant)),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'My Assigned Shop Details',
                    onPressed: () => Navigator.of(context)
                        .pushNamed(AppRoutes.managerAssignedShops),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MyAssignedShopDetailsScreen extends StatelessWidget {
  const MyAssignedShopDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final u = state.currentUser;
    final shops = state.shopsForManager(u?.id ?? 'u2');

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              title: 'My Assigned Shop Details',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    color: AppColors.surfaceContainerLow,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.storefront,
                                  color: AppColors.primary),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    '${u?.branchName ?? 'MPT OFFICE'} (${u?.branchCode ?? 'SVK_MPT'})',
                                    style: AppTypography.titleMd(
                                        color: AppColors.brandNavy)),
                                Text('${shops.length} Assigned Crackers Shops',
                                    style: AppTypography.bodySm(
                                        color: AppColors.onSurfaceVariant)),
                              ],
                            ),
                          ],
                        ),
                        const StatusBadge(label: 'Active'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...shops.map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: StitchCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(s.shopCode,
                                          style: AppTypography.monoSm(
                                              color: AppColors.primary)),
                                      Text(s.name,
                                          style: AppTypography.titleMd(
                                              color: AppColors.brandNavy)),
                                    ],
                                  ),
                                  StatusBadge(label: s.status),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _IconLine(Icons.location_on_outlined, s.address),
                              const SizedBox(height: 6),
                              _IconLine(Icons.person_outline,
                                  'Owner: ${s.ownerName}'),
                              const SizedBox(height: 6),
                              _IconLine(Icons.call_outlined, s.phone,
                                  color: AppColors.primary),
                              const SizedBox(height: 6),
                              _IconLine(
                                  Icons.schedule, 'Pickup: ${s.pickupHours}',
                                  color: AppColors.onSurfaceVariant),
                            ],
                          ),
                        ),
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine(this.icon, this.text, {this.color = AppColors.onSurface});
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: AppTypography.bodySm(color: color))),
      ],
    );
  }
}

class ManagerChangePasswordScreen extends StatefulWidget {
  const ManagerChangePasswordScreen({super.key});

  @override
  State<ManagerChangePasswordScreen> createState() =>
      _ManagerChangePasswordScreenState();
}

class _ManagerChangePasswordScreenState
    extends State<ManagerChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _curCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confCtrl = TextEditingController();
  String? _msg;
  bool _err = false;

  @override
  void dispose() {
    _curCtrl.dispose();
    _newCtrl.dispose();
    _confCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final err = await context.read<AppState>().changePassword(
          currentPassword: _curCtrl.text,
          newPassword: _newCtrl.text,
          confirmPassword: _confCtrl.text,
        );
    if (!mounted) return;
    setState(() {
      _err = err != null;
      _msg = err ?? 'Password updated and saved.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              title: 'Change Password',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      StitchCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Current Password',
                                style: AppTypography.labelMd()),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _curCtrl,
                              obscureText: true,
                              validator: (v) =>
                                  (v == null || v.isEmpty) ? 'Required' : null,
                              decoration: const InputDecoration(
                                  hintText: 'Enter current password'),
                            ),
                            const SizedBox(height: 14),
                            Text('New Password',
                                style: AppTypography.labelMd()),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _newCtrl,
                              obscureText: true,
                              validator: (v) => (v == null || v.length < 8)
                                  ? 'Minimum 8 characters'
                                  : null,
                              decoration: const InputDecoration(
                                  hintText:
                                      'Use strong password (min 8 chars)'),
                            ),
                            const SizedBox(height: 14),
                            Text('Confirm New Password',
                                style: AppTypography.labelMd()),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _confCtrl,
                              obscureText: true,
                              validator: (v) => v != _newCtrl.text
                                  ? 'Passwords do not match'
                                  : null,
                              decoration: const InputDecoration(
                                  hintText: 'Re-enter new password'),
                            ),
                          ],
                        ),
                      ),
                      if (_msg != null) ...[
                        const SizedBox(height: 12),
                        InlineBanner(message: _msg!, isError: _err),
                      ],
                      const SizedBox(height: 16),
                      PrimaryButton(
                          label: 'Update Password', onPressed: _submit),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
