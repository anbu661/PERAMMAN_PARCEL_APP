import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/common_widgets.dart';

class RulesRegulationsScreen extends StatelessWidget {
  const RulesRegulationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              title: 'Rules & Regulations',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('1. Role & Access Guidelines',
                            style: AppTypography.titleMd(
                                color: AppColors.brandNavy)),
                        const SizedBox(height: 8),
                        Text(
                          'Admin creates all Branches, Managers, Collectors, Shops, Hubs, Pricing, and Message Templates. Managers only access their assigned shops and Collectors. Collectors only access orders assigned to them.',
                          style: AppTypography.bodyMd(
                              color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  StitchCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('2. Parcel Handling & QR Scanning',
                            style: AppTypography.titleMd(
                                color: AppColors.brandNavy)),
                        const SizedBox(height: 8),
                        Text(
                          'Managers place orders directly and scan QR only to start the parcel process. Collectors perform all subsequent operational scans (Collected, Dispatched, In Transit, Reached Destination, Delivered) with location and timestamp logging.',
                          style: AppTypography.bodyMd(
                              color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  StitchCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('3. Safety & Packaging',
                            style: AppTypography.titleMd(
                                color: AppColors.brandNavy)),
                        const SizedBox(height: 8),
                        Text(
                          'All parcels must stay within Admin-configured weight and dimension limits, carry a valid Tracking ID and QR label, and trigger automated SMS/WhatsApp updates to both Shopkeeper and Receiver.',
                          style: AppTypography.bodyMd(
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
