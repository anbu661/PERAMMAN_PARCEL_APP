import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class AdminUserManagementScreen extends StatefulWidget {
  const AdminUserManagementScreen({super.key});

  @override
  State<AdminUserManagementScreen> createState() =>
      _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState extends State<AdminUserManagementScreen> {
  bool _showCreateForm = false;
  bool _showToast = false;
  String _search = '';
  final _nameCtrl = TextEditingController();
  String? _selectedBranchId;
  String _selectedShop = 'Sri Murugan Crackers';

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _addManager() {
    if (_nameCtrl.text.trim().isEmpty) return;
    final state = context.read<AppState>();
    final branchId = _selectedBranchId ?? state.branches.first.id;
    final cleanName = _nameCtrl.text.trim();
    final loginSlug =
        cleanName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    state.saveManager(
      name: cleanName,
      phone: '+91 98422 55199',
      loginId: 'M0${state.managers.length + 1}_$loginSlug',
      password: 'Peramman@123',
      branchId: branchId,
      assignedShopName: _selectedShop,
    );
    _nameCtrl.clear();
    setState(() {
      _showCreateForm = false;
      _showToast = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final mgrs = state.managers.where((m) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return m.name.toLowerCase().contains(q) ||
          (m.branchName ?? '').toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'User Management',
              trailing: IconButton(
                onPressed: () =>
                    setState(() => _showCreateForm = !_showCreateForm),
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
                  if (_showCreateForm) ...[
                    StitchCard(
                      borderColor: AppColors.primary,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Create Manager Account',
                              style: AppTypography.titleMd(
                                  color: AppColors.brandNavy)),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                                hintText: 'Full Name (e.g. Prakash V.)'),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedBranchId ??
                                      state.branches.first.id,
                                  isExpanded: true,
                                  items: state.branches
                                      .map((b) => DropdownMenuItem(
                                            value: b.id,
                                            child: Text(b.name,
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          ))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _selectedBranchId = v),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedShop,
                                  isExpanded: true,
                                  items: state.shops
                                      .map((s) => DropdownMenuItem(
                                            value: s.name,
                                            child: Text(s.name,
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          ))
                                      .toList(),
                                  onChanged: (v) => setState(() =>
                                      _selectedShop =
                                          v ?? 'Sri Murugan Crackers'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: 'Save Manager & Assign Shop',
                            onPressed: _addManager,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: const InputDecoration(
                      hintText: 'Search manager or branch...',
                      prefixIcon: Icon(Icons.search, color: AppColors.outline),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...mgrs.map((m) {
                    final colCount = state.collectorsForManager(m.id).length;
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
                                color: AppColors.surfaceContainerLow,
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
                                  Text(
                                    'Manager • ${m.branchName ?? 'MPT OFFICE'}${colCount > 0 ? ' • $colCount Collectors' : ''}',
                                    style: AppTypography.bodySm(
                                        color: AppColors.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                state.toggleUserStatus(m.id);
                                setState(() => _showToast = true);
                              },
                              child: StatusBadge(label: m.status),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  if (_showToast) ...[
                    const SizedBox(height: 8),
                    const InlineBanner(
                        message: 'User status updated in database.'),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminManagerDetailsScreen extends StatelessWidget {
  const AdminManagerDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final mgr = state.selectedManager;
    final cols = state.collectorsForManager(mgr.id);
    final shops = state.shopsForManager(mgr.id);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Manager Details',
              trailing: IconButton(
                onPressed: () => Navigator.of(context).pushNamed(
                  AppRoutes.adminAddEditCollector,
                  arguments: {'managerId': mgr.id, 'branchId': mgr.branchId},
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
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.person,
                                      size: 26, color: AppColors.primary),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(mgr.name,
                                        style: AppTypography.titleMd(
                                            color: AppColors.brandNavy)),
                                    Text(mgr.phone,
                                        style: AppTypography.monoSm(
                                            color: AppColors.onSurfaceVariant)),
                                  ],
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                ActionChip(
                                  label: Text('Edit',
                                      style: AppTypography.labelSm(
                                          color: AppColors.primary)),
                                  backgroundColor:
                                      AppColors.surfaceContainerLow,
                                  side: BorderSide.none,
                                  onPressed: () =>
                                      Navigator.of(context).pushNamed(
                                    AppRoutes.adminAddEditManager,
                                    arguments: {'userId': mgr.id},
                                  ),
                                ),
                                const SizedBox(width: 6),
                                StatusBadge(label: mgr.status),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Row(
                          children: [
                            Expanded(
                              child: KpiTile(
                                icon: Icons.inventory_2_outlined,
                                value: '48',
                                label: 'Total Orders',
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: KpiTile(
                                icon: Icons.check_circle_outline,
                                value: '39',
                                label: 'Completed',
                                backgroundColor: AppColors.successContainer,
                                contentColor: AppColors.onSuccessContainer,
                                iconColor: AppColors.onSuccessContainer,
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: KpiTile(
                                icon: Icons.schedule,
                                value: '9',
                                label: 'Pending',
                                backgroundColor: AppColors.warningContainer,
                                contentColor: AppColors.onWarningContainer,
                                iconColor: AppColors.onWarningContainer,
                              ),
                            ),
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
                        Text('Assigned Shops (1-to-1)',
                            style: AppTypography.titleMd(
                                color: AppColors.brandNavy)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: shops
                              .map((s) => Chip(
                                    label: Text(s.name,
                                        style: AppTypography.labelSm(
                                            color: AppColors.brandNavy)),
                                    backgroundColor:
                                        AppColors.surfaceContainerLow,
                                    side: BorderSide.none,
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Collectors Under ${mgr.name}',
                          style: AppTypography.titleMd(
                              color: AppColors.brandNavy)),
                      TextButton(
                        onPressed: () => Navigator.of(context).pushNamed(
                          AppRoutes.adminAddEditCollector,
                          arguments: {
                            'managerId': mgr.id,
                            'branchId': mgr.branchId,
                          },
                        ),
                        child: Text('+ Add Collector',
                            style: AppTypography.labelMd(
                                color: AppColors.primary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...cols.map((c) {
                    final orderCount = state.parcelsForCollector(c.id).length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StitchCard(
                        onTap: () {
                          state.selectCollector(c.id);
                          Navigator.of(context)
                              .pushNamed(AppRoutes.adminCollectorDetails);
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: AppColors.surfaceContainerLow,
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
                                  Text(c.name,
                                      style: AppTypography.titleMd(
                                          color: AppColors.brandNavy)),
                                  Text('$orderCount Orders',
                                      style: AppTypography.bodySm(
                                          color: AppColors.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            StatusBadge(label: c.status),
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

class AdminAddEditManagerScreen extends StatefulWidget {
  const AdminAddEditManagerScreen({super.key, this.args});
  final Map<String, dynamic>? args;

  @override
  State<AdminAddEditManagerScreen> createState() =>
      _AdminAddEditManagerScreenState();
}

class _AdminAddEditManagerScreenState extends State<AdminAddEditManagerScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _loginCtrl;
  late TextEditingController _pwdCtrl;
  late String _branchId;
  late String _shopName;
  late String _status;
  String? _editingUserId;
  String? _toast;
  bool _isErrorToast = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _editingUserId = widget.args?['userId'] as String?;
    final existing = _editingUserId != null
        ? state.managers
            .cast<AppUser?>()
            .firstWhere((m) => m?.id == _editingUserId, orElse: () => null)
        : null;

    _nameCtrl = TextEditingController(text: existing?.name ?? 'Karthik R.');
    _phoneCtrl =
        TextEditingController(text: existing?.phone ?? '+91 98422 55102');
    _loginCtrl =
        TextEditingController(text: existing?.loginId ?? 'M01_karthik');
    _pwdCtrl = TextEditingController(text: '••••••••');
    _branchId = existing?.branchId ??
        (widget.args?['branchId'] as String?) ??
        state.branches.first.id;
    _shopName = existing?.assignedShopName ?? state.shops.first.name;
    _status = existing?.status ?? 'Active';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _loginCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<AppState>();
    final saved = state.saveManager(
      id: _editingUserId,
      name: _nameCtrl.text,
      phone: _phoneCtrl.text,
      loginId: _loginCtrl.text,
      password: _pwdCtrl.text,
      branchId: _branchId,
      assignedShopName: _shopName,
      status: _status,
    );
    setState(() {
      _toast = 'Manager saved and assigned to ${saved.branchName}.';
      _isErrorToast = false;
    });
  }

  void _delete() {
    if (_editingUserId != null) {
      context.read<AppState>().deleteUser(_editingUserId!);
    }
    setState(() {
      _toast = 'Manager removed from branch.';
      _isErrorToast = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isEdit = _editingUserId != null;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(title: isEdit ? 'Edit Manager' : 'Add Manager'),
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
                            Text('Manager Details',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 12),
                            Text('Full Name',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _nameCtrl,
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Text('Mobile Number',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(controller: _phoneCtrl),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Login ID / Email',
                                          style: AppTypography.labelMd(
                                              color: AppColors.brandNavy)),
                                      const SizedBox(height: 6),
                                      TextFormField(controller: _loginCtrl),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Password',
                                          style: AppTypography.labelMd(
                                              color: AppColors.brandNavy)),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                          controller: _pwdCtrl,
                                          obscureText: true),
                                    ],
                                  ),
                                ),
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
                            Text('Branch & Shop Assignment',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 12),
                            Text('Assign Branch',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _branchId,
                              items: state.branches
                                  .map((b) => DropdownMenuItem(
                                        value: b.id,
                                        child: Text('${b.name} (${b.code})'),
                                      ))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _branchId = v ?? _branchId),
                            ),
                            const SizedBox(height: 12),
                            Text('Assign Shop (1-to-1)',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue:
                                  state.shops.any((s) => s.name == _shopName)
                                      ? _shopName
                                      : state.shops.first.name,
                              items: state.shops
                                  .map((s) => DropdownMenuItem(
                                        value: s.name,
                                        child: Text(s.name),
                                      ))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _shopName = v ?? _shopName),
                            ),
                            const SizedBox(height: 12),
                            Text('Account Status',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _status,
                              items: const ['Active', 'Inactive']
                                  .map((s) => DropdownMenuItem(
                                      value: s, child: Text(s)))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _status = v ?? 'Active'),
                            ),
                          ],
                        ),
                      ),
                      if (_toast != null) ...[
                        const SizedBox(height: 12),
                        InlineBanner(message: _toast!, isError: _isErrorToast),
                      ],
                      const SizedBox(height: 16),
                      PrimaryButton(label: 'Save Manager', onPressed: _save),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: _delete,
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.errorContainer,
                            foregroundColor: AppColors.onErrorContainer,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text('Delete Manager',
                              style: AppTypography.labelLg(
                                  color: AppColors.onErrorContainer)),
                        ),
                      ),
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

class AdminCollectorDetailsScreen extends StatelessWidget {
  const AdminCollectorDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final col = state.selectedCollector;
    final orders = state.parcelsForCollector(col.id);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Collector Profile',
              trailing: GestureDetector(
                onTap: () => state.toggleUserStatus(col.id),
                child: StatusBadge(label: col.status),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.delivery_dining,
                                      size: 26, color: AppColors.primary),
                                ),
                                const SizedBox(width: 12),
                                Text(col.name,
                                    style: AppTypography.titleMd(
                                        color: AppColors.brandNavy)),
                              ],
                            ),
                            ActionChip(
                              label: Text('Edit / Remove',
                                  style: AppTypography.labelSm(
                                      color: AppColors.primary)),
                              backgroundColor: AppColors.surfaceContainerLow,
                              side: BorderSide.none,
                              onPressed: () => Navigator.of(context).pushNamed(
                                AppRoutes.adminAddEditCollector,
                                arguments: {'userId': col.id},
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _DetailCell(
                                  label: 'Mobile', value: col.phone),
                            ),
                            Expanded(
                              child: _DetailCell(
                                  label: 'Assigned Branch',
                                  value: col.branchName ?? 'MPT OFFICE'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _DetailCell(
                                  label: 'Parent Manager',
                                  value: col.parentManagerName ?? 'Karthik R.'),
                            ),
                            Expanded(
                              child: _DetailCell(
                                  label: 'Login ID',
                                  value: col.loginId,
                                  mono: true),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('Assigned Orders (${orders.length})',
                      style: AppTypography.titleMd(color: AppColors.brandNavy)),
                  const SizedBox(height: 10),
                  ...orders.map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: StitchCard(
                          onTap: () {
                            state.selectParcel(p.id);
                            Navigator.of(context)
                                .pushNamed(AppRoutes.adminParcelDetails);
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.trackingId,
                                        style: AppTypography.monoMd(
                                            color: AppColors.brandNavy)),
                                    Text(
                                        '${p.senderName} → ${p.destinationName}',
                                        style: AppTypography.bodySm(
                                            color: AppColors.onSurfaceVariant)),
                                  ],
                                ),
                              ),
                              StatusBadge(label: p.status),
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

class _DetailCell extends StatelessWidget {
  const _DetailCell(
      {required this.label, required this.value, this.mono = false});
  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTypography.bodySm(color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 2),
        Text(
          value,
          style: mono
              ? AppTypography.monoMd(color: AppColors.brandNavy)
              : AppTypography.labelMd(color: AppColors.brandNavy),
        ),
      ],
    );
  }
}

class AdminAddEditCollectorScreen extends StatefulWidget {
  const AdminAddEditCollectorScreen({super.key, this.args});
  final Map<String, dynamic>? args;

  @override
  State<AdminAddEditCollectorScreen> createState() =>
      _AdminAddEditCollectorScreenState();
}

class _AdminAddEditCollectorScreenState
    extends State<AdminAddEditCollectorScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _loginCtrl;
  late TextEditingController _pwdCtrl;
  late String _branchId;
  late String _managerId;
  late String _status;
  String? _editingId;
  String? _toast;
  bool _isErrorToast = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _editingId = widget.args?['userId'] as String?;
    final existing = _editingId != null
        ? state.collectors
            .cast<AppUser?>()
            .firstWhere((c) => c?.id == _editingId, orElse: () => null)
        : null;

    _nameCtrl = TextEditingController(text: existing?.name ?? 'Aravind S.');
    _phoneCtrl =
        TextEditingController(text: existing?.phone ?? '+91 98421 77650');
    _loginCtrl = TextEditingController(text: existing?.loginId ?? 'COL-M01-04');
    _pwdCtrl = TextEditingController(text: '••••••••');
    _branchId = existing?.branchId ??
        (widget.args?['branchId'] as String?) ??
        state.branches.first.id;
    final branchMgrs = state.managersForBranch(_branchId);
    _managerId = existing?.parentManagerId ??
        (widget.args?['managerId'] as String?) ??
        (branchMgrs.isNotEmpty ? branchMgrs.first.id : state.managers.first.id);
    _status = existing?.status ?? 'Active';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _loginCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<AppState>();
    final saved = state.saveCollector(
      id: _editingId,
      name: _nameCtrl.text,
      phone: _phoneCtrl.text,
      loginId: _loginCtrl.text,
      password: _pwdCtrl.text,
      branchId: _branchId,
      parentManagerId: _managerId,
      status: _status,
    );
    setState(() {
      _toast = 'Collector assigned to ${saved.parentManagerName}.';
      _isErrorToast = false;
    });
  }

  void _delete() {
    if (_editingId != null) {
      context.read<AppState>().deleteUser(_editingId!);
    }
    setState(() {
      _toast = 'Collector removed from branch.';
      _isErrorToast = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final branchMgrs = state.managersForBranch(_branchId);
    final availableMgrs = branchMgrs.isNotEmpty ? branchMgrs : state.managers;
    if (!availableMgrs.any((m) => m.id == _managerId)) {
      _managerId = availableMgrs.first.id;
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
                title: _editingId != null ? 'Edit Collector' : 'Add Collector'),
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
                            Text('Collector Details',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 12),
                            Text('Collector Name',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _nameCtrl,
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Text('Mobile Number',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(controller: _phoneCtrl),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Login ID',
                                          style: AppTypography.labelMd(
                                              color: AppColors.brandNavy)),
                                      const SizedBox(height: 6),
                                      TextFormField(controller: _loginCtrl),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Password',
                                          style: AppTypography.labelMd(
                                              color: AppColors.brandNavy)),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                          controller: _pwdCtrl,
                                          obscureText: true),
                                    ],
                                  ),
                                ),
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
                            Text('Assign Branch & Branch Manager',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 12),
                            Text('Assigned Branch',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _branchId,
                              items: state.branches
                                  .map((b) => DropdownMenuItem(
                                        value: b.id,
                                        child: Text('${b.name} (${b.code})'),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v == null) return;
                                final mgrs = state.managersForBranch(v);
                                setState(() {
                                  _branchId = v;
                                  if (mgrs.isNotEmpty) {
                                    _managerId = mgrs.first.id;
                                  }
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            Text('Assigned Branch Manager',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _managerId,
                              items: availableMgrs
                                  .map((m) => DropdownMenuItem(
                                        value: m.id,
                                        child: Text(
                                            '${m.name} (${m.branchName ?? 'MPT OFFICE'})'),
                                      ))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _managerId = v ?? _managerId),
                            ),
                            const SizedBox(height: 12),
                            Text('Status',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _status,
                              items: const ['Active', 'Inactive']
                                  .map((s) => DropdownMenuItem(
                                      value: s, child: Text(s)))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _status = v ?? 'Active'),
                            ),
                          ],
                        ),
                      ),
                      if (_toast != null) ...[
                        const SizedBox(height: 12),
                        InlineBanner(message: _toast!, isError: _isErrorToast),
                      ],
                      const SizedBox(height: 16),
                      PrimaryButton(label: 'Save Collector', onPressed: _save),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: _delete,
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.errorContainer,
                            foregroundColor: AppColors.onErrorContainer,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text('Delete Collector',
                              style: AppTypography.labelLg(
                                  color: AppColors.onErrorContainer)),
                        ),
                      ),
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
