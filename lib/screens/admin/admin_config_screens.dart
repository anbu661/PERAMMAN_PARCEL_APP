import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common_widgets.dart';

class AdminPricingConfigScreen extends StatefulWidget {
  const AdminPricingConfigScreen({super.key});

  @override
  State<AdminPricingConfigScreen> createState() =>
      _AdminPricingConfigScreenState();
}

class _AdminPricingConfigScreenState extends State<AdminPricingConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _typesCtrl;
  late TextEditingController _smallCtrl;
  late TextEditingController _medCtrl;
  late TextEditingController _largeCtrl;
  late TextEditingController _colCtrl;
  late TextEditingController _maxWCtrl;
  late TextEditingController _minChargeCtrl;
  late TextEditingController _maxDimsCtrl;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppState>().pricing;
    _typesCtrl = TextEditingController(text: p.productTypes);
    _smallCtrl = TextEditingController(text: p.smallRate.toInt().toString());
    _medCtrl = TextEditingController(text: p.mediumRate.toInt().toString());
    _largeCtrl = TextEditingController(text: p.largeRate.toInt().toString());
    _colCtrl =
        TextEditingController(text: p.collectionCharge.toInt().toString());
    _maxWCtrl = TextEditingController(text: p.maxWeightKg.toInt().toString());
    _minChargeCtrl =
        TextEditingController(text: p.minCharge.toInt().toString());
    _maxDimsCtrl = TextEditingController(text: p.maxDimensionsCm);
  }

  @override
  void dispose() {
    _typesCtrl.dispose();
    _smallCtrl.dispose();
    _medCtrl.dispose();
    _largeCtrl.dispose();
    _colCtrl.dispose();
    _maxWCtrl.dispose();
    _minChargeCtrl.dispose();
    _maxDimsCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AppState>().updatePricingConfig(
          PricingConfigModel(
            productTypes: _typesCtrl.text.trim(),
            smallRate: double.tryParse(_smallCtrl.text) ?? 40,
            mediumRate: double.tryParse(_medCtrl.text) ?? 55,
            largeRate: double.tryParse(_largeCtrl.text) ?? 75,
            collectionCharge: double.tryParse(_colCtrl.text) ?? 30,
            maxWeightKg: double.tryParse(_maxWCtrl.text) ?? 50,
            minCharge: double.tryParse(_minChargeCtrl.text) ?? 50,
            maxDimensionsCm: _maxDimsCtrl.text.trim(),
          ),
        );
    setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            const WhiteAppHeader(title: 'Pricing & Config'),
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
                            Text('Product Types & Categories (₹/kg)',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 12),
                            Text('Configured Product Types',
                                style: AppTypography.labelMd()),
                            const SizedBox(height: 6),
                            TextFormField(controller: _typesCtrl),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Small',
                                          style: AppTypography.labelSm()),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: _smallCtrl,
                                        keyboardType: TextInputType.number,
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
                                      Text('Medium',
                                          style: AppTypography.labelSm()),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: _medCtrl,
                                        keyboardType: TextInputType.number,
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
                                      Text('Large',
                                          style: AppTypography.labelSm()),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: _largeCtrl,
                                        keyboardType: TextInputType.number,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text('Collection Handling Charge (₹)',
                                style: AppTypography.labelMd()),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _colCtrl,
                              keyboardType: TextInputType.number,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      StitchCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Weight & Dimension Limits',
                                style: AppTypography.titleMd(
                                    color: AppColors.brandNavy)),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Max Weight (kg)',
                                          style: AppTypography.labelMd()),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: _maxWCtrl,
                                        keyboardType: TextInputType.number,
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
                                      Text('Min Charge (₹)',
                                          style: AppTypography.labelMd()),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        controller: _minChargeCtrl,
                                        keyboardType: TextInputType.number,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text('Max Parcel Dimensions (cm)',
                                style: AppTypography.labelMd()),
                            const SizedBox(height: 6),
                            TextFormField(controller: _maxDimsCtrl),
                          ],
                        ),
                      ),
                      if (_saved) ...[
                        const SizedBox(height: 12),
                        const InlineBanner(
                            message: 'Configuration saved for system use.'),
                      ],
                      const SizedBox(height: 18),
                      PrimaryButton(
                          label: 'Save Configuration', onPressed: _save),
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

class AdminMessageConfigScreen extends StatefulWidget {
  const AdminMessageConfigScreen({super.key});

  @override
  State<AdminMessageConfigScreen> createState() =>
      _AdminMessageConfigScreenState();
}

class _AdminMessageConfigScreenState extends State<AdminMessageConfigScreen> {
  static const List<String> _allEvents = [
    'Order Placed',
    'Parcel Packed',
    'Dispatched',
    'In Transit',
    'Reached Destination',
    'Delivered',
  ];

  late String _selectedId;
  late bool _enabled;
  late Set<String> _events;
  late TextEditingController _bodyCtrl;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final t = context.read<AppState>().messageTemplates.first;
    _selectedId = t.id;
    _enabled = t.smsWhatsappEnabled;
    _events = Set<String>.from(t.triggerEvents);
    _bodyCtrl = TextEditingController(text: t.templateBody);
  }

  @override
  void dispose() {
    _bodyCtrl.dispose();
    super.dispose();
  }

  void _switchTemplate(String id) {
    final t =
        context.read<AppState>().messageTemplates.firstWhere((e) => e.id == id);
    setState(() {
      _selectedId = t.id;
      _enabled = t.smsWhatsappEnabled;
      _events = Set<String>.from(t.triggerEvents);
      _bodyCtrl.text = t.templateBody;
      _saved = false;
    });
  }

  void _save() {
    final state = context.read<AppState>();
    final cur = state.messageTemplates.firstWhere((e) => e.id == _selectedId);
    state.updateMessageTemplate(
      cur.copyWith(
        smsWhatsappEnabled: _enabled,
        triggerEvents: _events.toList(),
        templateBody: _bodyCtrl.text.trim(),
      ),
    );
    setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final templates = context.watch<AppState>().messageTemplates;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            const WhiteAppHeader(title: 'Message Config'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  StitchCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Manager Template Assignment',
                            style: AppTypography.titleMd(
                                color: AppColors.brandNavy)),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          value: _selectedId,
                          isExpanded: true,
                          items: templates
                              .map((t) => DropdownMenuItem(
                                    value: t.id,
                                    child: Text(t.managerLabel,
                                        overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) _switchTemplate(v);
                          },
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'SMS & WhatsApp to Shopkeeper + Receiver',
                                style: AppTypography.bodyMd(
                                    color: AppColors.brandNavy),
                              ),
                            ),
                            Checkbox(
                              value: _enabled,
                              activeColor: AppColors.primary,
                              onChanged: (v) =>
                                  setState(() => _enabled = v ?? true),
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
                        Text('Trigger Events (SMS / WhatsApp)',
                            style: AppTypography.titleMd(
                                color: AppColors.brandNavy)),
                        const SizedBox(height: 10),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: 4.0,
                          children: _allEvents.map((ev) {
                            final checked = _events.contains(ev);
                            return InkWell(
                              onTap: () {
                                setState(() {
                                  if (checked) {
                                    _events.remove(ev);
                                  } else {
                                    _events.add(ev);
                                  }
                                });
                              },
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: checked,
                                    activeColor: AppColors.primary,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    onChanged: (v) {
                                      setState(() {
                                        if (v == true) {
                                          _events.add(ev);
                                        } else {
                                          _events.remove(ev);
                                        }
                                      });
                                    },
                                  ),
                                  Expanded(
                                    child: Text(ev,
                                        style: AppTypography.bodySm(
                                            color: AppColors.brandNavy),
                                        overflow: TextOverflow.ellipsis),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  StitchCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Message Template',
                            style: AppTypography.titleMd(
                                color: AppColors.brandNavy)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _bodyCtrl,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '{TRACKING_ID} {SHOP_NAME} {SENDER_NAME} {RECEIVER_NAME} {DESTINATION} {PARCEL_STATUS}',
                          style: AppTypography.monoSm(
                              color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (_saved) ...[
                    const SizedBox(height: 12),
                    const InlineBanner(
                        message: 'Manager SMS / WhatsApp template saved.'),
                  ],
                  const SizedBox(height: 16),
                  PrimaryButton(
                      label: 'Save Message Config', onPressed: _save),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
