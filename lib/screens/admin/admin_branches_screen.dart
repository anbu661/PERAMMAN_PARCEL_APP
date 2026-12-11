import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class AdminBranchesScreen extends StatefulWidget {
  const AdminBranchesScreen({super.key});

  @override
  State<AdminBranchesScreen> createState() => _AdminBranchesScreenState();
}

class _AdminBranchesScreenState extends State<AdminBranchesScreen> {
  String? _bannerMessage;
  bool _bannerIsError = false;

  Future<void> _editBranch(BranchModel branch) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final state = context.read<AppState>();
    state.selectBranch(branch.id);
    final updatedName = await Navigator.of(context).pushNamed(
      AppRoutes.adminEditBranch,
      arguments: branch.id,
    );
    if (!mounted) return;
    if (updatedName is String && updatedName.isNotEmpty) {
      setState(() {
        _bannerMessage = 'Branch "$updatedName" updated.';
        _bannerIsError = false;
      });
    }
  }

  Future<void> _confirmAndDeleteBranch(BranchModel branch) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Branch'),
        content: const Text('Are you sure you want to delete this branch?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.danger,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final err = context.read<AppState>().deleteBranch(branch.id);
    if (err != null) {
      setState(() {
        _bannerMessage = err;
        _bannerIsError = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
      return;
    }

    setState(() {
      _bannerMessage = 'Branch "${branch.name}" deleted.';
      _bannerIsError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppColors.surface,
      bottomNavigationBar:
          const RoleBottomNav(role: UserRole.admin, activeIndex: 1),
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Branches',
              onBack: () => Navigator.of(context)
                  .pushReplacementNamed(AppRoutes.adminDashboard),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  // Guided 4-step Wizard Launch Card
                  StitchCard(
                    color: AppColors.surfaceContainerLow,
                    padding: const EdgeInsets.all(14),
                    onTap: () {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      state.branchWizard = BranchSetupWizardDraft();
                      Navigator.of(context)
                          .pushNamed(AppRoutes.adminCreateBranchStep1);
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.route,
                              color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Guided 4-Step Branch Setup',
                                  style: AppTypography.titleMd(
                                      color: AppColors.brandNavy)),
                              Text(
                                'Branch → Manager → Collector → Assign Shops',
                                style: AppTypography.bodySm(
                                    color: AppColors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios,
                            size: 16, color: AppColors.primary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (_bannerMessage != null) ...[
                    InlineBanner(
                      message: _bannerMessage!,
                      isError: _bannerIsError,
                    ),
                    const SizedBox(height: 12),
                  ],

                  ...state.branches.map((b) {
                    final mgrCount = state.managersForBranch(b.id).length;
                    final colCount = state.countCollectorsForBranch(b.id);
                    final shopCount = state.countShopsForBranch(b.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: StitchCard(
                        onTap: () {
                          state.selectBranch(b.id);
                          Navigator.of(context)
                              .pushNamed(AppRoutes.adminBranchDetails);
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Icon(Icons.apartment,
                                            size: 20, color: AppColors.primary),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              b.name,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.titleMd(
                                                  color: AppColors.brandNavy),
                                            ),
                                            Text(
                                              'CODE: ${b.code}',
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.monoSm(
                                                  color: AppColors
                                                      .onSurfaceVariant),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusBadge(label: b.status),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$mgrCount Managers • $colCount Collectors • $shopCount Shops • Tap for details',
                              style: AppTypography.bodySm(
                                  color: AppColors.onSurfaceVariant),
                            ),
                            const SizedBox(height: 12),
                            const Divider(),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _editBranch(b),
                                  icon: const Icon(Icons.edit, size: 16),
                                  label: const Text('Edit'),
                                  style: TextButton.styleFrom(
                                    backgroundColor:
                                        AppColors.surfaceContainerLow,
                                    foregroundColor: AppColors.primary,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: () => _confirmAndDeleteBranch(b),
                                  icon: const Icon(Icons.delete, size: 16),
                                  label: const Text('Delete'),
                                  style: TextButton.styleFrom(
                                    backgroundColor: AppColors.errorContainer,
                                    foregroundColor: AppColors.onErrorContainer,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminBranchDetailsScreen extends StatelessWidget {
  const AdminBranchDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final branch = state.selectedBranch;
    final mgrs = state.managersForBranch(branch.id);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Branch Details',
              trailing: IconButton(
                onPressed: () => Navigator.of(context).pushNamed(
                  AppRoutes.adminAddEditManager,
                  arguments: {'branchId': branch.id},
                ),
                icon: const Icon(Icons.person_add_alt_1,
                    color: AppColors.primary),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  minimumSize: const Size(36, 36),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(branch.name,
                                    style: AppTypography.titleLg(
                                        color: AppColors.brandNavy)),
                                Text('CODE: ${branch.code} • ${branch.city}',
                                    style: AppTypography.monoSm(
                                        color: AppColors.onSurfaceVariant)),
                              ],
                            ),
                            GestureDetector(
                              onTap: () => state.toggleBranchStatus(branch.id),
                              child: StatusBadge(label: branch.status),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${branch.address} • ${branch.phone}',
                          style: AppTypography.bodySm(
                              color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Managers Under This Branch',
                          style: AppTypography.titleMd(
                              color: AppColors.brandNavy)),
                      TextButton(
                        onPressed: () => Navigator.of(context).pushNamed(
                          AppRoutes.adminAddEditManager,
                          arguments: {'branchId': branch.id},
                        ),
                        child: Text('+ Add Manager',
                            style: AppTypography.labelMd(
                                color: AppColors.primary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (mgrs.isEmpty)
                    StitchCard(
                      child: Text(
                        'No managers assigned to this branch yet.',
                        style: AppTypography.bodyMd(
                            color: AppColors.onSurfaceVariant),
                      ),
                    )
                  else
                    ...mgrs.map((m) {
                      final cols = state.collectorsForManager(m.id).length;
                      final shops = state.shopsForManager(m.id).length;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: StitchCard(
                          onTap: () {
                            state.selectManager(m.id);
                            Navigator.of(context)
                                .pushNamed(AppRoutes.adminManagerDetails);
                          },
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.person,
                                    color: AppColors.primary),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(m.name,
                                        style: AppTypography.titleMd(
                                            color: AppColors.brandNavy)),
                                    Text('$shops Shops • $cols Collectors',
                                        style: AppTypography.bodySm(
                                            color: AppColors.onSurfaceVariant)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right,
                                  color: AppColors.onSurfaceVariant),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
