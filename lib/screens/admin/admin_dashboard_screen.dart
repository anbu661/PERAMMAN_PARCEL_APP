import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final parcels = state.allParcels;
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
    final notifs = state.notificationsForRole(UserRole.admin);

    return Scaffold(
      backgroundColor: AppColors.surface,
      drawer: _AdminDrawer(onLogout: () async {
        await state.logout();
        if (context.mounted) {
          Navigator.of(context)
              .pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
        }
      }),
      bottomNavigationBar: const RoleBottomNav(role: UserRole.admin, activeIndex: 0),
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
                      .pushNamed(AppRoutes.adminNotifications),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, Admin 👋',
                              style: AppTypography.headlineMd(
                                  color: AppColors.brandNavy),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Here’s what’s happening today',
                              style: AppTypography.bodyMd(
                                  color: AppColors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 9-Metric System Overview
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.05,
                        children: [
                          KpiTile(
                            icon: Icons.apartment,
                            value: '${state.branches.length}',
                            label: 'Branches',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.adminBranches),
                          ),
                          KpiTile(
                            icon: Icons.manage_accounts,
                            value: '${state.managers.length}',
                            label: 'Managers',
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.adminUserManagement),
                          ),
                          KpiTile(
                            icon: Icons.delivery_dining,
                            value: '${state.collectors.length}',
                            label: 'Collectors',
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.adminManagerDetails),
                          ),
                          KpiTile(
                            icon: Icons.storefront,
                            value: '${state.shops.length}',
                            label: 'Shops',
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.adminShopManagement),
                          ),
                          KpiTile(
                            icon: Icons.hub,
                            value: '${state.hubs.length}',
                            label: 'Hubs',
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.adminHubManagement),
                          ),
                          KpiTile(
                            icon: Icons.inventory_2,
                            value: '${parcels.length}',
                            label: 'Total Orders',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.adminParcels),
                          ),
                          KpiTile(
                            icon: Icons.check_circle,
                            value: '$completed',
                            label: 'Completed',
                            backgroundColor: AppColors.successContainer,
                            contentColor: AppColors.onSuccessContainer,
                            iconColor: AppColors.onSuccessContainer,
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.adminParcels),
                          ),
                          KpiTile(
                            icon: Icons.schedule,
                            value: '$pending',
                            label: 'Pending',
                            backgroundColor: AppColors.warningContainer,
                            contentColor: AppColors.onWarningContainer,
                            iconColor: AppColors.onWarningContainer,
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.adminParcels),
                          ),
                          KpiTile(
                            icon: Icons.local_shipping,
                            value: '$inTransit',
                            label: 'In-Transit',
                            backgroundColor: AppColors.infoContainer,
                            contentColor: AppColors.onInfoContainer,
                            iconColor: AppColors.onInfoContainer,
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.adminTrackParcel),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Quick Actions
                      Text(
                        'Quick Actions',
                        style: AppTypography.titleMd(color: AppColors.brandNavy),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _QuickActionBtn(
                            icon: Icons.apartment,
                            label: 'Branches',
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.adminBranches),
                          ),
                          const SizedBox(width: 8),
                          _QuickActionBtn(
                            icon: Icons.hub,
                            label: 'Hubs',
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.adminHubManagement),
                          ),
                          const SizedBox(width: 8),
                          _QuickActionBtn(
                            icon: Icons.sell_outlined,
                            label: 'Pricing',
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.adminPricingConfig),
                          ),
                          const SizedBox(width: 8),
                          _QuickActionBtn(
                            icon: Icons.mail_outline,
                            label: 'Templates',
                            onTap: () => Navigator.of(context)
                                .pushNamed(AppRoutes.adminMessageConfig),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // Recent Activities
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Recent Activities',
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleMd(
                                  color: AppColors.brandNavy),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.adminParcels),
                            child: Row(
                              children: [
                                Text(
                                  'View All',
                                  style: AppTypography.labelMd(
                                      color: AppColors.primary),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.arrow_forward,
                                    size: 16, color: AppColors.primary),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...parcels.take(3).map((p) {
                        final isDone = p.status.toLowerCase().contains('deliver');
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: StitchCard(
                            radius: 12,
                            padding: const EdgeInsets.all(12),
                            onTap: () {
                              state.selectParcel(p.id);
                              Navigator.of(context)
                                  .pushNamed(AppRoutes.adminParcelDetails);
                            },
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: isDone
                                        ? AppColors.successContainer
                                        : AppColors.surfaceContainerLow,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isDone
                                        ? Icons.check_circle
                                        : Icons.inventory_2_outlined,
                                    size: 20,
                                    color: isDone
                                        ? AppColors.onSuccessContainer
                                        : AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isDone
                                            ? 'Delivered by Collector'
                                            : 'New Parcel Placed',
                                        style: AppTypography.titleMd(
                                            color: AppColors.brandNavy),
                                      ),
                                      Text(
                                        '${p.trackingId} • ${isDone ? p.collectorName : 'Mgr: ${p.managerName}'}',
                                        style: AppTypography.monoSm(
                                            color: AppColors.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  p.updatedAt.split('•').last.trim(),
                                  style: AppTypography.bodySm(
                                      color: AppColors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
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

class _QuickActionBtn extends StatelessWidget {
  const _QuickActionBtn({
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
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSm(color: AppColors.brandNavy),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminDrawer extends StatelessWidget {
  const _AdminDrawer({required this.onLogout});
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
                      Text('Admin Menu',
                          style: AppTypography.titleMd(
                              color: AppColors.brandNavy)),
                      Text('Peramman Parcel Service',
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
                    _DrawerTile(
                      icon: Icons.home_outlined,
                      label: 'Dashboard',
                      active: true,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    _DrawerTile(
                      icon: Icons.hub_outlined,
                      label: 'Hub Management',
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushNamed(AppRoutes.adminHubManagement);
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.add_box_outlined,
                      label: 'Register Parcel',
                      onTap: () {
                        Navigator.of(context).pop();
                        context.read<AppState>().prepareNewParcelDraft();
                        Navigator.of(context)
                            .pushNamed(AppRoutes.managerRegisterParcel);
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.inventory_2_outlined,
                      label: 'Monitor Parcels',
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushReplacementNamed(AppRoutes.adminParcels);
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.local_shipping_outlined,
                      label: 'Track Dispatch',
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushNamed(AppRoutes.adminTrackParcel);
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.bar_chart_outlined,
                      label: 'View Reports',
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushReplacementNamed(AppRoutes.adminReports);
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.settings_outlined,
                      label: 'Manage & Settings',
                      onTap: () {
                        Navigator.of(context).pop();
                        Navigator.of(context)
                            .pushReplacementNamed(AppRoutes.adminSettings);
                      },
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
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      tileColor: active ? AppColors.surfaceContainerLow : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, color: AppColors.primary, size: 22),
      title: Text(
        label,
        style: AppTypography.labelLg(
          color: active ? AppColors.primary : AppColors.brandNavy,
        ),
      ),
    );
  }
}
