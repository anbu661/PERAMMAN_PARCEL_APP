import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class _WizardProgressBar extends StatelessWidget {
  const _WizardProgressBar({required this.currentStep});
  final int currentStep; // 1..4

  @override
  Widget build(BuildContext context) {
    const labels = ['Branch', 'Manager', 'Collector', 'Shops'];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: AppColors.outlineVariant)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: List.generate(4, (idx) {
          final step = idx + 1;
          final active = step <= currentStep;
          final isCurrent = step == currentStep;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color:
                          active ? AppColors.primary : AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    labels[idx],
                    style: AppTypography.labelSm(
                      color: isCurrent
                          ? AppColors.primary
                          : active
                              ? AppColors.brandNavy
                              : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class AdminCreateBranchStep1Screen extends StatefulWidget {
  const AdminCreateBranchStep1Screen({super.key});

  @override
  State<AdminCreateBranchStep1Screen> createState() =>
      _AdminCreateBranchStep1ScreenState();
}

class _AdminCreateBranchStep1ScreenState
    extends State<AdminCreateBranchStep1Screen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _codeCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _addrCtrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _pinCtrl;
  String _status = 'Active';

  @override
  void initState() {
    super.initState();
    final w = context.read<AppState>().branchWizard;
    _nameCtrl = TextEditingController(text: w.branchName);
    _codeCtrl = TextEditingController(text: w.branchCode);
    _phoneCtrl = TextEditingController(text: w.branchPhone);
    _emailCtrl = TextEditingController(text: w.branchEmail);
    _addrCtrl = TextEditingController(text: w.branchAddress);
    _cityCtrl = TextEditingController(text: w.branchCity);
    _pinCtrl = TextEditingController(text: w.branchPin);
    _status = w.branchStatus;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addrCtrl.dispose();
    _cityCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<AppState>();
    final w = state.branchWizard;
    w.branchName = _nameCtrl.text.trim();
    w.branchCode = _codeCtrl.text.trim().toUpperCase();
    w.branchStatus = _status;
    w.branchPhone = _phoneCtrl.text.trim();
    w.branchEmail = _emailCtrl.text.trim();
    w.branchAddress = _addrCtrl.text.trim();
    w.branchCity = _cityCtrl.text.trim();
    w.branchPin = _pinCtrl.text.trim();

    final created = state.addBranch(
      name: w.branchName,
      code: w.branchCode,
      status: w.branchStatus,
      phone: w.branchPhone,
      email: w.branchEmail,
      address: w.branchAddress,
      city: w.branchCity,
      pincode: w.branchPin,
    );
    w.createdBranchId = created.id;
    Navigator.of(context).pushNamed(AppRoutes.adminCreateBranchManagerStep2);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Create Branch',
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text('1 / 4',
                    style: AppTypography.monoSm(color: AppColors.primary)),
              ),
            ),
            const _WizardProgressBar(currentStep: 1),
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
                            Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.apartment,
                                      size: 18, color: AppColors.primary),
                                ),
                                const SizedBox(width: 8),
                                Text('Branch Details',
                                    style: AppTypography.titleMd(
                                        color: AppColors.brandNavy)),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text('Branch Name',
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
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Branch Code',
                                          style: AppTypography.labelMd(
                                              color: AppColors.brandNavy)),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: _codeCtrl,
                                        style: AppTypography.monoMd(),
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                                ? 'Required'
                                                : null,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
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
                                        onChanged: (v) => setState(
                                            () => _status = v ?? 'Active'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text('Branch Mobile Number',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(controller: _phoneCtrl),
                            const SizedBox(height: 12),
                            Text('Branch Email',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(controller: _emailCtrl),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      StitchCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Branch Location',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 12),
                            Text('Complete Branch Address',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(controller: _addrCtrl, maxLines: 2),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('City / District',
                                          style: AppTypography.labelMd(
                                              color: AppColors.brandNavy)),
                                      const SizedBox(height: 6),
                                      TextFormField(controller: _cityCtrl),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Pincode',
                                          style: AppTypography.labelMd(
                                              color: AppColors.brandNavy)),
                                      const SizedBox(height: 6),
                                      TextFormField(controller: _pinCtrl),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      PrimaryButton(
                        label: 'Save Branch & Create Manager',
                        icon: Icons.arrow_forward,
                        onPressed: _next,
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

class AdminCreateBranchManagerStep2Screen extends StatefulWidget {
  const AdminCreateBranchManagerStep2Screen({super.key});

  @override
  State<AdminCreateBranchManagerStep2Screen> createState() =>
      _AdminCreateBranchManagerStep2ScreenState();
}

class _AdminCreateBranchManagerStep2ScreenState
    extends State<AdminCreateBranchManagerStep2Screen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _loginCtrl;
  late TextEditingController _pwdCtrl;
  String _status = 'Active';

  @override
  void initState() {
    super.initState();
    final w = context.read<AppState>().branchWizard;
    _nameCtrl = TextEditingController(text: w.managerName);
    _phoneCtrl = TextEditingController(text: w.managerPhone);
    _loginCtrl = TextEditingController(text: w.managerLogin);
    _pwdCtrl = TextEditingController(text: w.managerPassword);
    _status = w.managerStatus;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _loginCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<AppState>();
    final w = state.branchWizard;
    w.managerName = _nameCtrl.text.trim();
    w.managerPhone = _phoneCtrl.text.trim();
    w.managerLogin = _loginCtrl.text.trim();
    w.managerPassword = _pwdCtrl.text;
    w.managerStatus = _status;

    final mgr = state.saveManager(
      name: w.managerName,
      phone: w.managerPhone,
      loginId: w.managerLogin,
      password: w.managerPassword,
      branchId: w.createdBranchId ?? state.branches.first.id,
      status: _status,
    );
    w.createdManagerId = mgr.id;
    Navigator.of(context).pushNamed(AppRoutes.adminCreateBranchCollectorStep3);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.read<AppState>().branchWizard;
    final branchLabel = '${w.branchName} (${w.branchCode})';

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Create Manager',
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text('2 / 4',
                    style: AppTypography.monoSm(color: AppColors.primary)),
              ),
            ),
            const _WizardProgressBar(currentStep: 2),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.successContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle,
                                color: AppColors.onSuccessContainer),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Branch Created',
                                      style: AppTypography.labelSm(
                                          color: AppColors.onSuccessContainer)),
                                  Text(branchLabel,
                                      style: AppTypography.titleMd(
                                          color: AppColors.onSuccessContainer)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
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
                            Text('Branch Assignment',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 12),
                            Text('Assigned Branch',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(
                              initialValue: branchLabel,
                              readOnly: true,
                              decoration: const InputDecoration(
                                fillColor: AppColors.surfaceContainerLow,
                              ),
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
                      const SizedBox(height: 18),
                      PrimaryButton(
                        label: 'Save Manager & Create Collector',
                        icon: Icons.arrow_forward,
                        onPressed: _next,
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

class AdminCreateBranchCollectorStep3Screen extends StatefulWidget {
  const AdminCreateBranchCollectorStep3Screen({super.key});

  @override
  State<AdminCreateBranchCollectorStep3Screen> createState() =>
      _AdminCreateBranchCollectorStep3ScreenState();
}

class _AdminCreateBranchCollectorStep3ScreenState
    extends State<AdminCreateBranchCollectorStep3Screen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _loginCtrl;
  late TextEditingController _pwdCtrl;
  String _status = 'Active';

  @override
  void initState() {
    super.initState();
    final w = context.read<AppState>().branchWizard;
    _nameCtrl = TextEditingController(text: w.collectorName);
    _phoneCtrl = TextEditingController(text: w.collectorPhone);
    _loginCtrl = TextEditingController(text: w.collectorLogin);
    _pwdCtrl = TextEditingController(text: w.collectorPassword);
    _status = w.collectorStatus;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _loginCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<AppState>();
    final w = state.branchWizard;
    w.collectorName = _nameCtrl.text.trim();
    w.collectorPhone = _phoneCtrl.text.trim();
    w.collectorLogin = _loginCtrl.text.trim();
    w.collectorPassword = _pwdCtrl.text;
    w.collectorStatus = _status;

    final col = state.saveCollector(
      name: w.collectorName,
      phone: w.collectorPhone,
      loginId: w.collectorLogin,
      password: w.collectorPassword,
      branchId: w.createdBranchId ?? state.branches.first.id,
      parentManagerId: w.createdManagerId ?? state.managers.first.id,
      status: _status,
    );
    w.createdCollectorId = col.id;
    Navigator.of(context).pushNamed(AppRoutes.adminAssignShopsStep4);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.read<AppState>().branchWizard;
    final branchLabel = '${w.branchName} (${w.branchCode})';

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Create Collector',
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text('3 / 4',
                    style: AppTypography.monoSm(color: AppColors.primary)),
              ),
            ),
            const _WizardProgressBar(currentStep: 3),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.successContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle,
                                color: AppColors.onSuccessContainer),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Branch & Manager Ready',
                                      style: AppTypography.labelSm(
                                          color: AppColors.onSuccessContainer)),
                                  Text('$branchLabel • Mgr: ${w.managerName}',
                                      style: AppTypography.bodySm(
                                          color: AppColors.onSuccessContainer)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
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
                            TextFormField(
                              initialValue: branchLabel,
                              readOnly: true,
                              decoration: const InputDecoration(
                                fillColor: AppColors.surfaceContainerLow,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text('Assigned Branch Manager',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(
                              initialValue: w.managerName,
                              readOnly: true,
                              decoration: const InputDecoration(
                                fillColor: AppColors.surfaceContainerLow,
                              ),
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
                      const SizedBox(height: 18),
                      PrimaryButton(
                        label: 'Save Collector & Assign Shops',
                        icon: Icons.arrow_forward,
                        onPressed: _next,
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

class AdminAssignShopsStep4Screen extends StatefulWidget {
  const AdminAssignShopsStep4Screen({super.key});

  @override
  State<AdminAssignShopsStep4Screen> createState() =>
      _AdminAssignShopsStep4ScreenState();
}

class _AdminAssignShopsStep4ScreenState
    extends State<AdminAssignShopsStep4Screen> {
  final Set<String> _selectedIds = {};
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    final shops = context.read<AppState>().shops;
    if (shops.isNotEmpty) _selectedIds.add(shops.first.id);
  }

  void _finish() {
    final state = context.read<AppState>();
    final branchId =
        state.branchWizard.createdBranchId ?? state.branches.first.id;
    state.assignShopsToBranch(branchId, _selectedIds.toList());
    setState(() => _completed = true);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final w = state.branchWizard;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Assign Shops',
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text('4 / 4',
                    style: AppTypography.monoSm(color: AppColors.primary)),
              ),
            ),
            const _WizardProgressBar(currentStep: 4),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.successContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_circle,
                                  size: 16,
                                  color: AppColors.onSuccessContainer),
                              const SizedBox(width: 6),
                              Text('Branch, Manager & Collector Created',
                                  style: AppTypography.labelSm(
                                      color: AppColors.onSuccessContainer)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text('${w.branchName} (${w.branchCode})',
                            style: AppTypography.titleMd(
                                color: AppColors.brandNavy)),
                        Text(
                            'Manager: ${w.managerName} • Collector: ${w.collectorName}',
                            style: AppTypography.bodySm(
                                color: AppColors.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Select Existing Shops',
                          style: AppTypography.titleMd(
                              color: AppColors.brandNavy)),
                      Text('${_selectedIds.length} selected',
                          style:
                              AppTypography.monoSm(color: AppColors.primary)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...state.shops.map((shop) {
                    final checked = _selectedIds.contains(shop.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StitchCard(
                        onTap: () {
                          setState(() {
                            if (checked) {
                              _selectedIds.remove(shop.id);
                            } else {
                              _selectedIds.add(shop.id);
                            }
                          });
                        },
                        child: Row(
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
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(shop.name,
                                      style: AppTypography.titleMd(
                                          color: AppColors.brandNavy)),
                                  Text(
                                      'Current: ${shop.branchName} • ${shop.phone}',
                                      style: AppTypography.bodySm(
                                          color: AppColors.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            Checkbox(
                              value: checked,
                              activeColor: AppColors.primary,
                              onChanged: (v) {
                                setState(() {
                                  if (v == true) {
                                    _selectedIds.add(shop.id);
                                  } else {
                                    _selectedIds.remove(shop.id);
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  if (_completed) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.successContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.verified,
                                  color: AppColors.onSuccessContainer),
                              const SizedBox(width: 8),
                              Text(
                                '${_selectedIds.length} shop(s) assigned to ${w.branchName}.',
                                style: AppTypography.titleMd(
                                    color: AppColors.onSuccessContainer),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => Navigator.of(context)
                                .pushNamedAndRemoveUntil(
                                    AppRoutes.adminBranches, (_) => false),
                            child: Text(
                              'Go to Branch Management',
                              style: AppTypography.labelMd(
                                      color: AppColors.onSuccessContainer)
                                  .copyWith(
                                      decoration: TextDecoration.underline),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'Assign Shops & Complete Setup',
                    onPressed: _finish,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context)
                        .pushNamedAndRemoveUntil(
                            AppRoutes.adminBranches, (_) => false),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surfaceContainerLow,
                      side: const BorderSide(color: AppColors.outlineVariant),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('Skip & Finish Later',
                        style:
                            AppTypography.labelLg(color: AppColors.brandNavy)),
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
