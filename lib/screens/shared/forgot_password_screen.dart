import 'package:flutter/material.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/models.dart';
import '../../widgets/common_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialRole = UserRole.admin});

  final UserRole initialRole;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late UserRole _role;
  late TextEditingController _contactCtrl;

  static const Map<UserRole, String> _defaults = {
    UserRole.admin: 'admin@peramman.com',
    UserRole.manager: 'manager@peramman.com',
    UserRole.collector: 'collector@peramman.com',
  };

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole;
    _contactCtrl = TextEditingController(text: _defaults[_role]);
  }

  @override
  void dispose() {
    _contactCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: MobileFrame(
        child: Column(
          children: [
            CobaltHeader(
              title: 'Forgot Password',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              StitchCard(
                                child: Column(
                                  children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primaryContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.lock_reset,
                                          size: 28, color: AppColors.primary),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Reset Your Password',
                                      style: AppTypography.titleLg(
                                          color: AppColors.brandNavy),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Enter your Admin-created email or mobile number to receive a 6-digit verification code.',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.bodySm(
                                          color: AppColors.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              RoleSegmentedSwitch(
                                selected: _role,
                                onChanged: (r) {
                                  setState(() {
                                    _role = r;
                                    _contactCtrl.text = _defaults[r]!;
                                  });
                                },
                              ),
                              const SizedBox(height: 16),
                              StitchCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Registered Email or Mobile',
                                      style: AppTypography.labelMd(
                                          color: AppColors.brandNavy),
                                    ),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _contactCtrl,
                                      validator: (v) =>
                                          (v == null || v.trim().isEmpty)
                                              ? 'Please enter email or mobile'
                                              : null,
                                      decoration: const InputDecoration(
                                        hintText: 'Email or +91 mobile number',
                                        prefixIcon: Icon(Icons.mail_outline,
                                            color: AppColors.primary),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              PrimaryButton(
                                label: 'Send Verification Code',
                                icon: Icons.arrow_forward,
                                pill: true,
                                onPressed: () {
                                  if (!(_formKey.currentState?.validate() ??
                                      false)) {
                                    return;
                                  }
                                  Navigator.of(context).pushNamed(
                                    AppRoutes.resetPassword,
                                    arguments: _contactCtrl.text.trim(),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Remembered your password? ',
                          style: AppTypography.bodySm(
                              color: AppColors.onSurfaceVariant),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Text(
                            'Back to Login',
                            style:
                                AppTypography.labelMd(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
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
