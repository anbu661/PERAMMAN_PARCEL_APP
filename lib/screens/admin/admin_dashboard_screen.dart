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
    final completed =
        parcels.where((p) => p.status.toLowerCase().contains('deliver')).length;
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
      bottomNavigationBar:
          const RoleBottomNav(role: UserRole.admin, activeIndex: 0),
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              curved: true,
              bottomPadding: 28,
              leading: const SizedBox.shrink(),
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
                        QuickActionTile(
                          icon: Icons.apartment,
                          label: 'Branches',
                          onTap: () => Navigator.of(context)
                              .pushReplacementNamed(AppRoutes.adminBranches),
                        ),
                        const SizedBox(width: 8),
                        QuickActionTile(
                          icon: Icons.hub,
                          label: 'Hubs',
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.adminHubManagement),
                        ),
                        const SizedBox(width: 8),
                        QuickActionTile(
                          icon: Icons.sell_outlined,
                          label: 'Pricing',
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.adminPricingConfig),
                        ),
                        const SizedBox(width: 8),
                        QuickActionTile(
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
    );
  }
}
