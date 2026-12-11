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
  bool _showQuickForm = false;
  bool _savedToast = false;
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  String _selectedMgr = 'Karthik R.';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _saveQuickBranch() {
    if (_nameCtrl.text.trim().isEmpty || _codeCtrl.text.trim().isEmpty) return;
    context.read<AppState>().addBranch(
          name: _nameCtrl.text.trim(),
          code: _codeCtrl.text.trim(),
        );
    _nameCtrl.clear();
    _codeCtrl.clear();
    setState(() {
      _showQuickForm = false;
      _savedToast = true;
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
              trailing: IconButton(
                onPressed: () =>
                    setState(() => _showQuickForm = !_showQuickForm),
                icon: const Icon(Icons.add, color: AppColors.primary),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  minimumSize: const Size(36, 36),
                ),
              ),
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

                  if (_showQuickForm) ...[
                    StitchCard(
                      borderColor: AppColors.primary,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Add New Branch / Office',
                              style: AppTypography.titleMd(
                                  color: AppColors.brandNavy)),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Branch Name (e.g. Coimbatore Point)',
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _codeCtrl,
                                  decoration: const InputDecoration(
                                    hintText: 'Code (e.g. CBE)',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: _selectedMgr,
                                  items: state.managers
                                      .map((m) => DropdownMenuItem(
                                            value: m.name,
                                            child: Text(m.name,
                                                style: AppTypography.bodyMd()),
                                          ))
                                      .toList(),
                                  onChanged: (v) => setState(
                                      () => _selectedMgr = v ?? 'Karthik R.'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: 'Save Branch',
                            onPressed: _saveQuickBranch,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (_savedToast) ...[
                    const InlineBanner(message: 'Branch saved to database.'),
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
                                Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryContainer,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(Icons.apartment,
                                          size: 20, color: AppColors.primary),
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(b.name,
                                            style: AppTypography.titleMd(
                                                color: AppColors.brandNavy)),
                                        Text('CODE: ${b.code}',
                                            style: AppTypography.monoSm(
                                                color: AppColors
                                                    .onSurfaceVariant)),
                                      ],
                                    ),
                                  ],
                                ),
                                StatusBadge(label: b.status),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$mgrCount Managers • $colCount Collectors • $shopCount Shops • Tap for details',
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
