import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class ManagerDashboardScreen extends StatelessWidget {
  const ManagerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final parcels = state.visibleParcels;
    final completed = parcels.where((p) => p.status.toLowerCase().contains('deliver')).length;
    final pending = parcels
        .where((p) =>
            p.status == 'Pending' ||
            p.status == 'Order Placed' ||
            p.status == 'Assigned' ||
            p.status == 'Packed')
        .length;
    final inTransit = parcels
        .where((p) => p.status == 'In Transit' || p.status == 'Dispatched')
        .length;
    final cols = state.collectorsForCurrentManager();
    final shops = state.shopsForManager(user?.id ?? 'u2');
    final notifs = state.notificationsForRole(UserRole.manager);

    return Scaffold(
      backgroundColor: AppColors.surface,
      drawer: _ManagerDrawer(
        branchName: user?.branchName ?? 'MPT OFFICE',
        onLogout: () async {
          await state.logout();
          if (context.mounted) {
            Navigator.of(context)
                .pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
          }
        },
      ),
      bottomNavigationBar:
          const RoleBottomNav(role: UserRole.manager, activeIndex: 0),
      body: MobileFrame(
        child: Builder(
          builder: (scaffoldCtx) => Column(
            children: [
              CobaltHeader(
                curved: true,
                bottomPadding: 28,
                leading: IconButton(
                  onPressed: () => Scaffold.of(scaffoldCtx).openDrawer(),
                  icon: const Icon(Icons.menu, color: Colors.white, size: 24),
                ),
                trailing: NotificationBellButton(
                  count: notifs.length,
                  onTap: () => Navigator.of(context)
                      .pushNamed(AppRoutes.managerNotifications),
                ),
              ),
              Expanded(
                child: Transform.translate(
                  offset: const Offset(0, -14),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      // Greeting Card
                      StitchCard(
                        onTap: () => Navigator.of(context)
                            .pushReplacementNamed(AppRoutes.managerSettings),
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
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Hi, Manager!',
                                      style: AppTypography.headlineMd(
                                          color: AppColors.brandNavy)),
                                  Text(
                                      'Branch: ${user?.branchName ?? 'MPT OFFICE'}',
                                      style: AppTypography.bodySm(
                                          color: AppColors.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            const Icon(Icons.expand_more,
                                color: AppColors.onSurfaceVariant),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 6-Metric Grid
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.05,
                        children: [
                          KpiTile(
                            icon: Icons.inventory_2_outlined,
                            value: '${parcels.length}',
                            label: 'Total Orders',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.managerParcels),
                          ),
                          KpiTile(
                            icon: Icons.check_circle_outline,
                            value: '$completed',
                            label: 'Completed',
                            backgroundColor: AppColors.successContainer,
                            contentColor: AppColors.onSuccessContainer,
                            iconColor: AppColors.onSuccessContainer,
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.managerParcels),
                          ),
                          KpiTile(
                            icon: Icons.schedule,
                            value: '$pending',
                            label: 'Pending',
                            backgroundColor: AppColors.warningContainer,
                            contentColor: AppColors.onWarningContainer,
                            iconColor: AppColors.onWarningContainer,
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.managerParcels),
                          ),
                          KpiTile(
                            icon: Icons.delivery_dining,
                            value: '${cols.length}',
                            label: 'Collectors',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(
                                    AppRoutes.managerCollectors),
                          ),
                          KpiTile(
                            icon: Icons.storefront,
                            value:
                                '${parcels.where((p) => p.entryType == 'Collection Entry').length}',
                            label: 'Today Collect',
                            onTap: () {
                              state.prepareNewParcelDraft(
                                  entryType: 'Collection Entry');
                              Navigator.of(context).pushNamed(
                                AppRoutes.managerRegisterParcel,
                                arguments: {'mode': 'collection'},
                              );
                            },
                          ),
                          KpiTile(
                            icon: Icons.local_shipping_outlined,
                            value: '$inTransit',
                            label: 'In Transit',
                            backgroundColor: AppColors.infoContainer,
                            contentColor: AppColors.onInfoContainer,
                            iconColor: AppColors.onInfoContainer,
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.managerTrackParcel),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Quick Actions
                      Text('Quick Actions',
                          style: AppTypography.titleMd(
                              color: AppColors.brandNavy)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _MgrQuickBtn(
                            icon: Icons.add_box_outlined,
                            label: 'Register',
                            onTap: () {
                              state.prepareNewParcelDraft();
                              Navigator.of(context)
                                  .pushNamed(AppRoutes.managerRegisterParcel);
                            },
                          ),
                          const SizedBox(width: 8),
                          _MgrQuickBtn(
                            icon: Icons.inventory_2_outlined,
                            label: 'Orders',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.managerParcels),
                          ),
                          const SizedBox(width: 8),
                          _MgrQuickBtn(
                            icon: Icons.assignment_ind_outlined,
                            label: 'Assign',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(
                                    AppRoutes.managerCollectors),
                          ),
                          const SizedBox(width: 8),
                          _MgrQuickBtn(
                            icon: Icons.history,
                            label: 'History',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.managerReports),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // My Assigned Shops
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text('My Assigned Shops',
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => Navigator.of(context)
                                .pushNamed(AppRoutes.managerBranchDetails),
                            child: Text('View All',
                                style: AppTypography.labelMd(
                                    color: AppColors.primary)),
                          ),
                        ],
                      ),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.55,
                        children: shops.take(2).map((s) {
                          return StitchCard(
                            padding: const EdgeInsets.all(12),
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.managerBranchDetails),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(s.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelLg(
                                        color: AppColors.brandNavy)),
                                Text(s.address,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelSm(
                                        color: AppColors.onSurfaceVariant)),
                                Text(s.phone,
                                    style: AppTypography.labelSm(
                                        color: AppColors.primary)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),

                      // My Collectors
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('My Collectors',
                              style: AppTypography.titleMd(
                                  color: AppColors.brandNavy)),
                          TextButton(
                            onPressed: () => Navigator.of(context)
                                .pushReplacementNamed(
                                    AppRoutes.managerCollectors),
                            child: Text('Manage',
                                style: AppTypography.labelMd(
                                    color: AppColors.primary)),
                          ),
                        ],
                      ),
                      if (cols.isNotEmpty)
                        StitchCard(
                          padding: const EdgeInsets.all(12),
                          onTap: () => Navigator.of(context)
                              .pushReplacementNamed(
                                  AppRoutes.managerCollectors),
                          child: Row(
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
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(cols.first.name,
                                        style: AppTypography.titleMd(
                                            color: AppColors.brandNavy)),
                                    Text(
                                      '${state.parcelsForCollector(cols.first.id).length} Assigned • ${state.parcelsForCollector(cols.first.id).where((p) => p.status.toLowerCase().contains('deliver')).length} Done',
                                      style: AppTypography.bodySm(
                                          color: AppColors.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                              StatusBadge(label: cols.first.status),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MgrQuickBtn extends StatelessWidget {
  const _MgrQuickBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: StitchCard(
        radius: 12,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(height: 5),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSm(color: AppColors.brandNavy)),
          ],
        ),
      ),
    );
  }
}

class _ManagerDrawer extends StatelessWidget {
  const _ManagerDrawer({required this.branchName, required this.onLogout});
  final String branchName;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.surfaceContainerLowest,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Manager Menu',
                          style: AppTypography.titleMd(
                              color: AppColors.brandNavy)),
                      Text(branchName,
                          style: AppTypography.bodySm(
                              color: AppColors.onSurfaceVariant)),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppColors.brandNavy),
                  ),
                ],
              ),
              const Divider(height: 24),
              Expanded(
                child: ListView(
                  children: [
                    ListTile(
                      onTap: () => Navigator.of(context).pop(),
                      tileColor: AppColors.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      leading: const Icon(Icons.home_outlined,
                          color: AppColors.primary),
                      title: Text('Dashboard',
                          style:
                              AppTypography.labelLg(color: AppColors.primary)),
                    ),
                    ListTile(
                      onTap: () {
                        Navigator.of(context).pop();
                        context.read<AppState>().prepareNewParcelDraft();
                        Navigator.of(context)
                            .pushNamed(AppRoutes.managerRegisterParcel);
                      },
                      leading: const Icon(Icons.add_box_outlined,
                          color: AppColors.primary),
                      title: Text('Register Parcel',
                          style: AppTypography.labelLg(
                              color: AppColors.brandNavy)),
                    ),
                    ListTile(
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushReplacementNamed(AppRoutes.managerParcels);
                      },
                      leading: const Icon(Icons.inventory_2_outlined,
                          color: AppColors.primary),
                      title: Text('Parcels',
                          style: AppTypography.labelLg(
                              color: AppColors.brandNavy)),
                    ),
                    ListTile(
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushNamed(AppRoutes.managerQrScanner);
                      },
                      leading:
                          const Icon(Icons.sync_alt, color: AppColors.primary),
                      title: Text('Update Status',
                          style: AppTypography.labelLg(
                              color: AppColors.brandNavy)),
                    ),
                    ListTile(
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushNamed(AppRoutes.managerTrackParcel);
                      },
                      leading: const Icon(Icons.local_shipping_outlined,
                          color: AppColors.primary),
                      title: Text('Track Parcel',
                          style: AppTypography.labelLg(
                              color: AppColors.brandNavy)),
                    ),
                    ListTile(
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushReplacementNamed(AppRoutes.managerReports);
                      },
                      leading: const Icon(Icons.bar_chart_outlined,
                          color: AppColors.primary),
                      title: Text('Reports',
                          style: AppTypography.labelLg(
                              color: AppColors.brandNavy)),
                    ),
                    ListTile(
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushReplacementNamed(AppRoutes.managerSettings);
                      },
                      leading: const Icon(Icons.settings_outlined,
                          color: AppColors.primary),
                      title: Text('Settings',
                          style: AppTypography.labelLg(
                              color: AppColors.brandNavy)),
                    ),
                  ],
                ),
              ),
              const Divider(height: 16),
              ListTile(
                onTap: onLogout,
                leading: const Icon(Icons.logout, color: AppColors.danger),
                title: Text('Logout',
                    style: AppTypography.labelLg(color: AppColors.danger)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ManagerNotificationsScreen extends StatelessWidget {
  const ManagerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.notificationsForRole(UserRole.manager);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Manager Notifications',
              trailing: IconButton(
                onPressed: () => state.clearNotifications(UserRole.manager),
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.brandNavy),
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text('All notifications cleared.',
                          style: AppTypography.bodyMd(
                              color: AppColors.onSurfaceVariant)),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final n = items[i];
                        final (bg, fg, icon) = switch (n.category) {
                          'qr' => (
                              AppColors.primaryContainer,
                              AppColors.primary,
                              Icons.qr_code_2
                            ),
                          'success' => (
                              AppColors.successContainer,
                              AppColors.onSuccessContainer,
                              Icons.check_circle
                            ),
                          'warning' => (
                              AppColors.warningContainer,
                              AppColors.onWarningContainer,
                              Icons.storefront
                            ),
                          _ => (
                              AppColors.infoContainer,
                              AppColors.onInfoContainer,
                              Icons.delivery_dining
                            ),
                        };
                        return StitchCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () {
                            if (n.trackingId != null) {
                              final p = state.findParcelByCodeOrTracking(
                                  n.trackingId!);
                              if (p != null) {
                                state.selectParcel(p.id);
                                Navigator.of(context).pushNamed(
                                    AppRoutes.managerParcelDetails);
                              }
                            }
                          },
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                    color: bg, shape: BoxShape.circle),
                                child: Icon(icon, color: fg, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(n.title,
                                        style: AppTypography.titleMd(
                                            color: AppColors.brandNavy)),
                                    const SizedBox(height: 2),
                                    Text(n.subtitle,
                                        style: AppTypography.bodySm(
                                            color: AppColors.onSurfaceVariant)),
                                  ],
                                ),
                              ),
                              Text(n.timestamp,
                                  style: AppTypography.bodySm(
                                      color: AppColors.onSurfaceVariant)),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
