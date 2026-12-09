import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class _ParcelRegistrationStepper extends StatelessWidget {
  const _ParcelRegistrationStepper({required this.currentStep});
  final int currentStep; // 1..4

  @override
  Widget build(BuildContext context) {
    const labels = ['Details', 'Charges', 'Collector', 'Place Order'];
    return Row(
      children: List.generate(4, (i) {
        final step = i + 1;
        final done = step < currentStep;
        final current = step == currentStep;
        return Expanded(
          child: Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: done
                      ? AppColors.successContainer
                      : current
                          ? AppColors.primary
                          : AppColors.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: done
                    ? const Icon(Icons.check,
                        size: 16, color: AppColors.onSuccessContainer)
                    : Text(
                        '$step',
                        style: AppTypography.labelMd(
                          color: current
                              ? Colors.white
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                labels[i],
                style: AppTypography.labelSm(
                  color: done
                      ? AppColors.onSuccessContainer
                      : current
                          ? AppColors.primary
                          : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class ManagerRegisterParcelScreen extends StatefulWidget {
  const ManagerRegisterParcelScreen({super.key, this.initialMode});
  final String? initialMode;

  @override
  State<ManagerRegisterParcelScreen> createState() =>
      _ManagerRegisterParcelScreenState();
}

class _ManagerRegisterParcelScreenState
    extends State<ManagerRegisterParcelScreen> {
  final _formKey = GlobalKey<FormState>();
  late bool _isCollection;
  late TextEditingController _senderCtrl;
  late TextEditingController _senderMobileCtrl;
  late TextEditingController _senderAddrCtrl;
  late TextEditingController _chennaiAddrCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _qtyCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _lenCtrl;
  late TextEditingController _widCtrl;
  late TextEditingController _heiCtrl;
  late TextEditingController _colDateCtrl;
  late TextEditingController _colTimeCtrl;
  late TextEditingController _colPersonCtrl;

  String _receiverId = 'r1';
  String _destType = 'outside';
  String _hubId = 'h1';
  String _shopId = 's1';
  late String _productType;
  String _category = 'Medium';

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _isCollection = widget.initialMode == 'collection' ||
        state.parcelDraft.entryType == 'Collection Entry';
    final d = state.parcelDraft;
    _senderCtrl = TextEditingController(text: d.senderName);
    _senderMobileCtrl = TextEditingController(text: d.senderMobile);
    _senderAddrCtrl = TextEditingController(text: d.senderAddress);
    _chennaiAddrCtrl = TextEditingController();
    _descCtrl = TextEditingController(text: d.description);
    _qtyCtrl = TextEditingController(text: d.quantity.toString());
    _weightCtrl = TextEditingController(text: d.weightKg.toString());
    _lenCtrl = TextEditingController(text: '20');
    _widCtrl = TextEditingController(text: '20');
    _heiCtrl = TextEditingController(text: '15');
    _colDateCtrl = TextEditingController(text: d.collectionDate ?? '2026-11-01');
    _colTimeCtrl = TextEditingController(text: d.collectionTime ?? '14:30');
    _colPersonCtrl = TextEditingController(text: d.responsiblePerson ?? 'Suresh M.');
    _productType = state.pricing.productTypeList.first;
    _hubId = state.activeHubs.isNotEmpty
        ? state.activeHubs.first.id
        : state.hubs.first.id;
    _shopId = state.shops.first.id;
    _receiverId = state.receivers.first.id;
  }

  @override
  void dispose() {
    _senderCtrl.dispose();
    _senderMobileCtrl.dispose();
    _senderAddrCtrl.dispose();
    _chennaiAddrCtrl.dispose();
    _descCtrl.dispose();
    _qtyCtrl.dispose();
    _weightCtrl.dispose();
    _lenCtrl.dispose();
    _widCtrl.dispose();
    _heiCtrl.dispose();
    _colDateCtrl.dispose();
    _colTimeCtrl.dispose();
    _colPersonCtrl.dispose();
    super.dispose();
  }

  double _computedCharge(AppState state) {
    final w = double.tryParse(_weightCtrl.text) ?? 1.0;
    final base = state.calculateBaseCharge(w, _category);
    final add = _isCollection ? state.pricing.collectionCharge : 0.0;
    return base + add;
  }

  void _proceed() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<AppState>();
    final weight = double.tryParse(_weightCtrl.text) ?? 1.0;
    if (weight > state.pricing.maxWeightKg) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Weight exceeds Admin max limit (${state.pricing.maxWeightKg} kg).'),
        ),
      );
      return;
    }

    final receiver = state.receivers.firstWhere((r) => r.id == _receiverId);
    final shop = state.shops.firstWhere((s) => s.id == _shopId);
    final hub = state.hubs.firstWhere((h) => h.id == _hubId);
    final branch = state.branches.firstWhere(
      (b) => b.id == (state.currentUser?.branchId ?? 'b2'),
      orElse: () => state.branches.first,
    );
    final rate = state.pricing.rateForCategory(_category);
    final base = state.calculateBaseCharge(weight, _category);
    final add = _isCollection ? state.pricing.collectionCharge : 0.0;

    state.parcelDraft = ParcelDraft(
      entryType: _isCollection ? 'Collection Entry' : 'Office Entry',
      branchId: branch.id,
      sourceName: _isCollection ? shop.name : '${branch.name} (${branch.code})',
      senderName: _isCollection ? shop.name : _senderCtrl.text.trim(),
      senderMobile: _isCollection ? shop.phone : _senderMobileCtrl.text.trim(),
      senderAddress: _isCollection ? shop.address : _senderAddrCtrl.text.trim(),
      receiverName: receiver.name,
      receiverMobile: receiver.phone,
      destinationType: _destType,
      destinationName: _destType == 'outside' ? hub.name : 'Chennai Direct',
      destinationAddress: _destType == 'outside'
          ? '${hub.address} • ${hub.phone}'
          : (_chennaiAddrCtrl.text.trim().isNotEmpty
              ? _chennaiAddrCtrl.text.trim()
              : 'Chennai Local Delivery'),
      productType: _productType,
      description: _descCtrl.text.trim(),
      quantity: int.tryParse(_qtyCtrl.text) ?? 1,
      weightKg: weight,
      dimensionsCm: '${_lenCtrl.text} × ${_widCtrl.text} × ${_heiCtrl.text} cm',
      category: '$_category (₹${rate.toInt()}/kg)',
      baseCharge: base,
      additionalCharge: add,
      totalCharge: base + add,
      collectorId: state.parcelDraft.collectorId,
      collectorName: state.parcelDraft.collectorName,
      collectorPhone: state.parcelDraft.collectorPhone,
      collectionDate: _colDateCtrl.text,
      collectionTime: _colTimeCtrl.text,
      responsiblePerson: _colPersonCtrl.text,
    );

    Navigator.of(context).pushNamed(AppRoutes.managerRegisterCharges);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final receiver = state.receivers.firstWhere((r) => r.id == _receiverId);
    final shop = state.shops.firstWhere((s) => s.id == _shopId);
    final hubs = state.activeHubs.isNotEmpty ? state.activeHubs : state.hubs;
    if (!hubs.any((h) => h.id == _hubId)) {
      _hubId = hubs.first.id;
    }
    final selectedHub = hubs.firstWhere((h) => h.id == _hubId);
    final branch = state.branches.firstWhere(
      (b) => b.id == (state.currentUser?.branchId ?? 'b2'),
      orElse: () => state.branches.first,
    );

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            const WhiteAppHeader(title: 'Register Parcel'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      const _ParcelRegistrationStepper(currentStep: 1),
                      const SizedBox(height: 16),

                      // Entry Type Tabs (Office Entry / Collection Entry)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _isCollection = false),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    color: !_isCollection
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'OFFICE ENTRY',
                                    style: AppTypography.labelMd(
                                      color: !_isCollection
                                          ? Colors.white
                                          : AppColors.brandNavy,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _isCollection = true),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    color: _isCollection
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'COLLECTION ENTRY',
                                    style: AppTypography.labelMd(
                                      color: _isCollection
                                          ? Colors.white
                                          : AppColors.brandNavy,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Office & Sender OR Collection Details
                      if (!_isCollection)
                        StitchCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Office & Sender',
                                  style: AppTypography.titleMd(
                                      color: AppColors.brandNavy)),
                              const SizedBox(height: 10),
                              Text('Parcel Office (Assigned)',
                                  style: AppTypography.labelMd()),
                              const SizedBox(height: 6),
                              TextFormField(
                                initialValue: '${branch.name} (${branch.code})',
                                readOnly: true,
                                decoration: const InputDecoration(
                                    fillColor: AppColors.surfaceContainerLow),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Sender Name',
                                            style: AppTypography.labelMd()),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                          controller: _senderCtrl,
                                          validator: (v) =>
                                              (v == null || v.trim().isEmpty)
                                                  ? 'Required'
                                                  : null,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Sender Mobile',
                                            style: AppTypography.labelMd()),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                            controller: _senderMobileCtrl),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text('Sender Address',
                                  style: AppTypography.labelMd()),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _senderAddrCtrl,
                                readOnly: true,
                                decoration: const InputDecoration(
                                    fillColor: AppColors.surfaceContainerLow),
                              ),
                            ],
                          ),
                        )
                      else
                        StitchCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Collection Details',
                                  style: AppTypography.titleMd(
                                      color: AppColors.brandNavy)),
                              const SizedBox(height: 10),
                              Text('Shop / Collection Point (Assigned)',
                                  style: AppTypography.labelMd()),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                value: _shopId,
                                isExpanded: true,
                                items: state.shops
                                    .map((s) => DropdownMenuItem(
                                          value: s.id,
                                          child: Text(s.name),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _shopId = v ?? _shopId),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Collection Date',
                                            style: AppTypography.labelMd()),
                                        const SizedBox(height: 6),
                                        TextFormField(controller: _colDateCtrl),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Collection Time',
                                            style: AppTypography.labelMd()),
                                        const SizedBox(height: 6),
                                        TextFormField(controller: _colTimeCtrl),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text('Responsible Person',
                                  style: AppTypography.labelMd()),
                              const SizedBox(height: 6),
                              TextFormField(controller: _colPersonCtrl),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Shop Mobile',
                                            style: AppTypography.labelMd()),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                          key: ValueKey('sm_${shop.id}'),
                                          initialValue: shop.phone,
                                          readOnly: true,
                                          decoration: const InputDecoration(
                                              fillColor: AppColors
                                                  .surfaceContainerLow),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Shop Address',
                                            style: AppTypography.labelMd()),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                          key: ValueKey('sa_${shop.id}'),
                                          initialValue: shop.address,
                                          readOnly: true,
                                          decoration: const InputDecoration(
                                              fillColor: AppColors
                                                  .surfaceContainerLow),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 14),

                      // Receiver & Destination
                      StitchCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Receiver & Destination',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Receiver (Admin Data)',
                                          style: AppTypography.labelMd()),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<String>(
                                        value: _receiverId,
                                        isExpanded: true,
                                        items: state.receivers
                                            .map((r) => DropdownMenuItem(
                                                  value: r.id,
                                                  child: Text(r.name),
                                                ))
                                            .toList(),
                                        onChanged: (v) => setState(
                                            () => _receiverId = v ?? _receiverId),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Receiver Mobile',
                                          style: AppTypography.labelMd()),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        key: ValueKey('rm_${receiver.id}'),
                                        initialValue: receiver.phone,
                                        readOnly: true,
                                        decoration: const InputDecoration(
                                            fillColor:
                                                AppColors.surfaceContainerLow),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text('Destination Selection',
                                style: AppTypography.labelMd()),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: _destType,
                              items: const [
                                DropdownMenuItem(
                                    value: 'chennai',
                                    child: Text('Chennai (Direct Address)')),
                                DropdownMenuItem(
                                    value: 'outside',
                                    child: Text('Outside Chennai (Select Hub)')),
                              ],
                              onChanged: (v) =>
                                  setState(() => _destType = v ?? 'outside'),
                            ),
                            const SizedBox(height: 10),
                            if (_destType == 'chennai') ...[
                              Text('Full Chennai Address',
                                  style: AppTypography.labelMd()),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _chennaiAddrCtrl,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Enter complete Chennai delivery address',
                                ),
                              ),
                            ] else ...[
                              Text('Destination Hub (Admin-Created)',
                                  style: AppTypography.labelMd()),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                value: _hubId,
                                items: hubs
                                    .map((h) => DropdownMenuItem(
                                          value: h.id,
                                          child: Text(h.name),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _hubId = v ?? _hubId),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${selectedHub.address} • ${selectedHub.phone}',
                                  style: AppTypography.bodySm(
                                      color: AppColors.onSurfaceVariant),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Parcel Information
                      StitchCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Parcel Information',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 10),
                            Text('Product Type',
                                style: AppTypography.labelMd()),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: state.pricing.productTypeList
                                      .contains(_productType)
                                  ? _productType
                                  : state.pricing.productTypeList.first,
                              items: state.pricing.productTypeList
                                  .map((t) => DropdownMenuItem(
                                      value: t, child: Text(t)))
                                  .toList(),
                              onChanged: (v) => setState(
                                  () => _productType = v ?? _productType),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Product Description',
                                          style: AppTypography.labelMd()),
                                      const SizedBox(height: 6),
                                      TextFormField(controller: _descCtrl),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Quantity',
                                          style: AppTypography.labelMd()),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: _qtyCtrl,
                                        keyboardType: TextInputType.number,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Weight (kg)',
                                          style: AppTypography.labelMd()),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: _weightCtrl,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                                decimal: true),
                                        onChanged: (_) => setState(() {}),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Dimensions (cm)',
                                          style: AppTypography.labelMd()),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextFormField(
                                              controller: _lenCtrl,
                                              textAlign: TextAlign.center,
                                              keyboardType:
                                                  TextInputType.number,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: TextFormField(
                                              controller: _widCtrl,
                                              textAlign: TextAlign.center,
                                              keyboardType:
                                                  TextInputType.number,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: TextFormField(
                                              controller: _heiCtrl,
                                              textAlign: TextAlign.center,
                                              keyboardType:
                                                  TextInputType.number,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Parcel Category',
                                          style: AppTypography.labelMd()),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<String>(
                                        value: _category,
                                        isExpanded: true,
                                        items: [
                                          DropdownMenuItem(
                                              value: 'Small',
                                              child: Text(
                                                  'Small (₹${state.pricing.smallRate.toInt()}/kg)')),
                                          DropdownMenuItem(
                                              value: 'Medium',
                                              child: Text(
                                                  'Medium (₹${state.pricing.mediumRate.toInt()}/kg)')),
                                          DropdownMenuItem(
                                              value: 'Large',
                                              child: Text(
                                                  'Large (₹${state.pricing.largeRate.toInt()}/kg)')),
                                        ],
                                        onChanged: (v) => setState(
                                            () => _category = v ?? 'Medium'),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Calculated Charge',
                                          style: AppTypography.labelMd()),
                                      const SizedBox(height: 6),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 13),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                              color: AppColors.outlineVariant),
                                        ),
                                        child: Text(
                                          '₹${_computedCharge(state).toInt()}',
                                          style: AppTypography.labelLg(
                                              color:
                                                  AppColors.onPrimaryContainer),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: 'Next: Review Bill',
                        icon: Icons.arrow_forward,
                        onPressed: _proceed,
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

class ManagerRegisterChargesScreen extends StatelessWidget {
  const ManagerRegisterChargesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = context.watch<AppState>().parcelDraft;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            const WhiteAppHeader(title: 'Charges & Bill'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const _ParcelRegistrationStepper(currentStep: 2),
                  const SizedBox(height: 18),
                  StitchCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Parcel Summary',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            StatusBadge(label: d.entryType),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              SummaryPair(
                                  'Shop / Parcel Office', d.sourceName),
                              SummaryPair('Receiver Name', d.receiverName),
                              SummaryPair('Product',
                                  '${d.productType} • ${d.description}'),
                              SummaryPair('Quantity & Weight',
                                  '${d.quantity} pcs • ${d.weightKg} kg'),
                              SummaryPair('Dimensions', d.dimensionsCm),
                              SummaryPair('Selected Category', d.category),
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Admin-Approved Bill',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            Text('Rate Locked', style: AppTypography.labelSm()),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SummaryPair(
                            'Base Charge', '₹${d.baseCharge.toInt()}'),
                        SummaryPair('Additional Charge',
                            '₹${d.additionalCharge.toInt()}'),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Total Calculated Charge',
                                      style: AppTypography.labelMd(
                                          color: AppColors.onPrimaryContainer)),
                                  Text('Admin-configured pricing',
                                      style: AppTypography.bodySm(
                                          color: AppColors.onPrimaryContainer)),
                                ],
                              ),
                              Text('₹${d.totalCharge.toInt()}',
                                  style: AppTypography.headlineMd(
                                      color: AppColors.onPrimaryContainer)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  PrimaryButton(
                    label: 'Next: Assign Collector',
                    icon: Icons.arrow_forward,
                    onPressed: () => Navigator.of(context)
                        .pushNamed(AppRoutes.managerAssignCollectorStep3),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surfaceContainerLow,
                      side: const BorderSide(color: AppColors.outlineVariant),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('Back to Details',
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

class ManagerAssignCollectorScreen extends StatefulWidget {
  const ManagerAssignCollectorScreen({super.key});

  @override
  State<ManagerAssignCollectorScreen> createState() =>
      _ManagerAssignCollectorScreenState();
}

class _ManagerAssignCollectorScreenState
    extends State<ManagerAssignCollectorScreen> {
  String? _selectedColId;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final cols = state.collectorsForCurrentManager();
    _selectedColId = state.parcelDraft.collectorId ??
        (cols.isNotEmpty ? cols.first.id : state.collectors.first.id);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final d = state.parcelDraft;
    final cols = state.collectorsForCurrentManager().isNotEmpty
        ? state.collectorsForCurrentManager()
        : state.collectors;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            const WhiteAppHeader(title: 'Assign Collector'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const _ParcelRegistrationStepper(currentStep: 3),
                  const SizedBox(height: 16),
                  StitchCard(
                    color: AppColors.surfaceContainerLow,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${d.sourceName} → ${d.destinationName}',
                                  style: AppTypography.titleMd(
                                      color: AppColors.brandNavy)),
                              Text(
                                '${d.entryType} • ${d.quantity} pcs • ${d.weightKg} kg',
                                style: AppTypography.bodySm(
                                    color: AppColors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text('₹${d.totalCharge.toInt()}',
                              style: AppTypography.titleMd(
                                  color: AppColors.onPrimaryContainer)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('Select Branch Collector',
                      style: AppTypography.titleMd(color: AppColors.brandNavy)),
                  const SizedBox(height: 10),
                  ...cols.map((c) {
                    final assigned = state.parcelsForCollector(c.id).length;
                    final pending = state
                        .parcelsForCollector(c.id)
                        .where((p) => !p.status.toLowerCase().contains('deliver'))
                        .length;
                    final selected = c.id == _selectedColId;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StitchCard(
                        color: selected
                            ? AppColors.surfaceContainerLow
                            : AppColors.surfaceContainerLowest,
                        borderColor: selected
                            ? AppColors.primary
                            : AppColors.outlineVariant,
                        onTap: () => setState(() => _selectedColId = c.id),
                        child: Row(
                          children: [
                            Radio<String>(
                              value: c.id,
                              groupValue: _selectedColId,
                              activeColor: AppColors.primary,
                              onChanged: (v) =>
                                  setState(() => _selectedColId = v),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.name,
                                      style: AppTypography.titleMd(
                                          color: AppColors.brandNavy)),
                                  Text(c.phone,
                                      style: AppTypography.monoSm(
                                          color: AppColors.onSurfaceVariant)),
                                  Text(
                                    'Workload: $pending Pending • $assigned Assigned',
                                    style: AppTypography.labelSm(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            const StatusBadge(label: 'Available'),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: 'Continue to Place Order',
                    icon: Icons.arrow_forward,
                    onPressed: () {
                      final col = cols.firstWhere(
                        (c) => c.id == _selectedColId,
                        orElse: () => cols.first,
                      );
                      state.parcelDraft.collectorId = col.id;
                      state.parcelDraft.collectorName = col.name;
                      state.parcelDraft.collectorPhone = col.phone;
                      Navigator.of(context)
                          .pushNamed(AppRoutes.managerConfirmParcel);
                    },
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surfaceContainerLow,
                      side: const BorderSide(color: AppColors.outlineVariant),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('Back to Charges',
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

class ManagerConfirmParcelScreen extends StatefulWidget {
  const ManagerConfirmParcelScreen({super.key});

  @override
  State<ManagerConfirmParcelScreen> createState() =>
      _ManagerConfirmParcelScreenState();
}

class _ManagerConfirmParcelScreenState
    extends State<ManagerConfirmParcelScreen> {
  ParcelModel? _placed;

  void _placeOrder() {
    final p = context.read<AppState>().placeOrderFromDraft();
    setState(() => _placed = p);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final d = state.parcelDraft;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            const WhiteAppHeader(title: 'Bill Preview & Place Order'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const _ParcelRegistrationStepper(currentStep: 4),
                  const SizedBox(height: 16),
                  if (_placed == null) ...[
                    StitchCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Sender Details',
                              style: AppTypography.labelMd(
                                  color: AppColors.primary)),
                          const SizedBox(height: 6),
                          SummaryPair('Entry Type', d.entryType),
                          SummaryPair('Office / Shop', d.sourceName),
                          SummaryPair(
                              'Sender', '${d.senderName} • ${d.senderMobile}'),
                          const Divider(height: 22),
                          Text('Receiver & Destination / Hub',
                              style: AppTypography.labelMd(
                                  color: AppColors.primary)),
                          const SizedBox(height: 6),
                          SummaryPair('Receiver',
                              '${d.receiverName} • ${d.receiverMobile}'),
                          SummaryPair('Destination / Hub', d.destinationName),
                          SummaryPair('Address', d.destinationAddress),
                          const Divider(height: 22),
                          Text('Product, Parcel & Collector',
                              style: AppTypography.labelMd(
                                  color: AppColors.primary)),
                          const SizedBox(height: 6),
                          SummaryPair(
                              'Product', '${d.productType} • ${d.description}'),
                          SummaryPair('Qty, Weight & Dims',
                              '${d.quantity} pcs • ${d.weightKg} kg • ${d.dimensionsCm}'),
                          SummaryPair('Category', d.category),
                          SummaryPair('Assigned Collector',
                              '${d.collectorName} • ${d.collectorPhone}'),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Final Amount',
                                    style: AppTypography.labelLg(
                                        color: AppColors.onPrimaryContainer)),
                                Text('₹${d.totalCharge.toInt()}',
                                    style: AppTypography.headlineMd(
                                        color: AppColors.onPrimaryContainer)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'PLACE ORDER',
                      icon: Icons.qr_code_2,
                      onPressed: _placeOrder,
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).popUntil(
                        (r) =>
                            r.settings.name == AppRoutes.managerRegisterParcel ||
                            r.isFirst,
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surfaceContainerLow,
                        side: const BorderSide(color: AppColors.outlineVariant),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text('Edit Details',
                          style: AppTypography.labelLg(
                              color: AppColors.brandNavy)),
                    ),
                  ] else ...[
                    StitchCard(
                      child: Column(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: const BoxDecoration(
                              color: AppColors.successContainer,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.check_circle,
                                size: 28, color: AppColors.onSuccessContainer),
                          ),
                          const SizedBox(height: 10),
                          Text('Order Placed Successfully',
                              style: AppTypography.titleLg(
                                  color: AppColors.brandNavy)),
                          const SizedBox(height: 6),
                          const StatusBadge(label: 'ORDER PLACED'),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                QrImageView(
                                  data: _placed!.qrPayload,
                                  size: 132,
                                ),
                                const SizedBox(height: 8),
                                Text(_placed!.trackingId,
                                    style: AppTypography.monoMd(
                                        color: AppColors.primary)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.infoContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'SMS & WhatsApp sent to Shopkeeper & Receiver using Manager 01 Template A.',
                              textAlign: TextAlign.center,
                              style: AppTypography.bodySm(
                                  color: AppColors.onInfoContainer),
                            ),
                          ),
                          const SizedBox(height: 14),
                          PrimaryButton(
                            label: 'Back to Dashboard',
                            onPressed: () {
                              final target = state.currentRole == UserRole.admin
                                  ? AppRoutes.adminDashboard
                                  : AppRoutes.managerDashboard;
                              Navigator.of(context)
                                  .pushNamedAndRemoveUntil(target, (_) => false);
                            },
                          ),
                        ],
                      ),
                    ),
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
