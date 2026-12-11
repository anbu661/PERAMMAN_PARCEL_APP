import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class AdminNotificationsScreen extends StatelessWidget {
  const AdminNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.notificationsForRole(UserRole.admin);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Notifications',
              trailing: IconButton(
                onPressed: () => state.clearNotifications(UserRole.admin),
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.brandNavy),
                tooltip: 'Clear all notifications',
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        'All notifications cleared.',
                        style: AppTypography.bodyMd(
                            color: AppColors.onSurfaceVariant),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final n = items[i];
                        final (bg, fg, icon) = switch (n.category) {
                          'success' => (
                              AppColors.successContainer,
                              AppColors.onSuccessContainer,
                              Icons.check_circle
                            ),
                          'warning' => (
                              AppColors.warningContainer,
                              AppColors.onWarningContainer,
                              Icons.warning_amber_rounded
                            ),
                          _ => (
                              AppColors.surfaceContainerLow,
                              AppColors.primary,
                              Icons.notifications
                            ),
                        };
                        return StitchCard(
                          padding: const EdgeInsets.all(14),
                          onTap: n.trackingId == null
                              ? null
                              : () {
                                  final p = state.findParcelByCodeOrTracking(
                                      n.trackingId!);
                                  if (p != null) {
                                    state.selectParcel(p.id);
                                    Navigator.of(context).pushNamed(
                                        AppRoutes.adminParcelDetails);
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
                                    Text(
                                      n.subtitle,
                                      style: n.subtitle.startsWith('#')
                                          ? AppTypography.monoSm(
                                              color: AppColors.onSurfaceVariant)
                                          : AppTypography.bodySm(
                                              color:
                                                  AppColors.onSurfaceVariant),
                                    ),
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
