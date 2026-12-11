import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class AdminShopManagementScreen extends StatefulWidget {
  const AdminShopManagementScreen({super.key});

  @override
  State<AdminShopManagementScreen> createState() =>
      _AdminShopManagementScreenState();
}

class _AdminShopManagementScreenState extends State<AdminShopManagementScreen> {
  bool _removedToast = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Shop Management',
              trailing: IconButton(
                onPressed: () {
                  state.selectShop(null);
                  Navigator.of(context).pushNamed(AppRoutes.adminAddEditShop);
                },
                icon: const Icon(Icons.add_business, color: AppColors.primary),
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
                  ...state.shops.map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: StitchCard(
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color:
                                                AppColors.surfaceContainerLow,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: const Icon(Icons.storefront,
                                              color: AppColors.primary),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(s.name,
                                                  style: AppTypography.titleMd(
                                                      color:
                                                          AppColors.brandNavy)),
                                              Text(
                                                'Mapped: ${s.branchName} • ${s.phone}',
                                                style: AppTypography.bodySm(
                                                    color: AppColors
                                                        .onSurfaceVariant),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const StatusBadge(label: 'Verified'),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Divider(),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () {
                                      state.selectShop(s.id);
                                      Navigator.of(context).pushNamed(
                                        AppRoutes.adminAddEditShop,
                                        arguments: {'edit': true},
                                      );
                                    },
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
                                    onPressed: () {
                                      state.deleteShop(s.id);
                                      setState(() => _removedToast = true);
                                    },
                                    icon: const Icon(Icons.delete, size: 16),
                                    label: const Text('Delete'),
                                    style: TextButton.styleFrom(
                                      backgroundColor: AppColors.errorContainer,
                                      foregroundColor:
                                          AppColors.onErrorContainer,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )),
                  if (_removedToast)
                    const InlineBanner(
                        message: 'Shop removed from directory.', isError: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminAddEditShopScreen extends StatefulWidget {
  const AdminAddEditShopScreen({super.key, this.isEdit = false});
  final bool isEdit;

  @override
  State<AdminAddEditShopScreen> createState() => _AdminAddEditShopScreenState();
}

class _AdminAddEditShopScreenState extends State<AdminAddEditShopScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _addrCtrl;
  late String _branchId;
  late String _managerId;
  String? _editingId;
  String? _toast;
  bool _isErr = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final shop = widget.isEdit ? state.selectedShop : null;
    _editingId = shop?.id;
    _nameCtrl =
        TextEditingController(text: shop?.name ?? 'Sri Murugan Crackers');
    _phoneCtrl = TextEditingController(text: shop?.phone ?? '+91 98421 44510');
    _addrCtrl = TextEditingController(
        text: shop?.address ?? '14 Bypass Road, Sivakasi, TN 626123');
    _branchId = shop?.branchId ?? state.branches.first.id;
    _managerId = shop?.managerId ?? state.managers.first.id;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final saved = context.read<AppState>().saveShop(
          id: _editingId,
          name: _nameCtrl.text,
          phone: _phoneCtrl.text,
          address: _addrCtrl.text,
          branchId: _branchId,
          managerId: _managerId,
        );
    setState(() {
      _toast = '${saved.name} saved & mapped to ${saved.branchName}.';
      _isErr = false;
    });
  }

  void _delete() {
    if (_editingId != null) {
      context.read<AppState>().deleteShop(_editingId!);
    }
    setState(() {
      _toast = 'Shop removed from system.';
      _isErr = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(title: widget.isEdit ? 'Edit Shop' : 'Add Shop'),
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
                            Text('Shop Information',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 12),
                            Text('Shop Name',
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
                            Text('Shop Mobile Number',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(controller: _phoneCtrl),
                            const SizedBox(height: 12),
                            Text('Complete Shop Address',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            TextFormField(controller: _addrCtrl, maxLines: 2),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      StitchCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Branch & Manager Mapping',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 12),
                            Text('Mapped Branch',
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
                            Text('Assigned Manager (1-to-1)',
                                style: AppTypography.labelMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue:
                                  state.managers.any((m) => m.id == _managerId)
                                      ? _managerId
                                      : state.managers.first.id,
                              items: state.managers
                                  .map((m) => DropdownMenuItem(
                                        value: m.id,
                                        child: Text(m.name),
                                      ))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _managerId = v ?? _managerId),
                            ),
                          ],
                        ),
                      ),
                      if (_toast != null) ...[
                        const SizedBox(height: 12),
                        InlineBanner(message: _toast!, isError: _isErr),
                      ],
                      const SizedBox(height: 16),
                      PrimaryButton(label: 'Save Shop', onPressed: _save),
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
                          child: Text('Delete Shop',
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

class AdminHubManagementScreen extends StatefulWidget {
  const AdminHubManagementScreen({super.key});

  @override
  State<AdminHubManagementScreen> createState() =>
      _AdminHubManagementScreenState();
}

class _AdminHubManagementScreenState extends State<AdminHubManagementScreen> {
  bool _showAdd = false;
  bool _showToast = false;
  final _nameCtrl = TextEditingController();
  final _locCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locCtrl.dispose();
    _phoneCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  void _addHub() {
    if (_nameCtrl.text.trim().isEmpty || _locCtrl.text.trim().isEmpty) return;
    context.read<AppState>().addHub(
          name: _nameCtrl.text,
          location: _locCtrl.text,
          phone: _phoneCtrl.text,
          address: _addrCtrl.text,
        );
    _nameCtrl.clear();
    _locCtrl.clear();
    _phoneCtrl.clear();
    _addrCtrl.clear();
    setState(() {
      _showAdd = false;
      _showToast = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            WhiteAppHeader(
              title: 'Hub Management',
              trailing: IconButton(
                onPressed: () => setState(() => _showAdd = !_showAdd),
                icon: const Icon(Icons.add_location_alt_outlined,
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
                  if (_showAdd) ...[
                    StitchCard(
                      borderColor: AppColors.primary,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Add Delivery Hub',
                              style: AppTypography.titleMd(
                                  color: AppColors.brandNavy)),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                                hintText: 'Hub Name (e.g. Salem Central Hub)'),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _locCtrl,
                                  decoration: const InputDecoration(
                                      hintText: 'Location (e.g. Salem)'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _phoneCtrl,
                                  decoration: const InputDecoration(
                                      hintText: '+91 98427 55100'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _addrCtrl,
                            decoration: const InputDecoration(
                                hintText: 'Complete Hub Address'),
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton(
                              label: 'Save Delivery Hub', onPressed: _addHub),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  ...state.hubs.map((h) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: StitchCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(h.name,
                                            style: AppTypography.titleMd(
                                                color: AppColors.brandNavy)),
                                        Text('${h.location} • ${h.phone}',
                                            style: AppTypography.bodySm(
                                                color: AppColors
                                                    .onSurfaceVariant)),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      state.toggleHubStatus(h.id);
                                      setState(() => _showToast = true);
                                    },
                                    child: StatusBadge(label: h.status),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(h.address,
                                  style: AppTypography.bodySm(
                                      color: AppColors.onSurfaceVariant)),
                            ],
                          ),
                        ),
                      )),
                  if (_showToast)
                    const InlineBanner(
                        message:
                            'Hub status updated for Manager destination dropdowns.'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
