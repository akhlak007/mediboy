import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import 'providers/auth_provider.dart';
import '../../../app/router/route_names.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _fullNameController = TextEditingController(text: 'Fazle Rabbi');
  final _phoneController = TextEditingController(text: '01616815056');
  final _passwordController = TextEditingController(text: 'password123');
  bool _obscurePassword = true;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);

    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.spaceXl),
            Center(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.spaceLg),
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_add_outlined,
                  size: 56,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.spaceLg),
            Text(
              'Create Account',
              style: AppTypography.h2,
              textAlign: TextAlign.center,
            ),
            Text(
              'Order medicines & healthcare supplies in 45 minutes.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.spaceXxl),

            AppTextField(
              label: 'Full Name',
              hintText: 'Fazle Rabbi',
              controller: _fullNameController,
            ),
            const SizedBox(height: AppSpacing.spaceMd),

            AppTextField(
              label: 'Phone Number',
              hintText: '01616815056',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
            const SizedBox(height: AppSpacing.spaceMd),

            AppTextField(
              label: 'Password',
              hintText: '••••••••',
              controller: _passwordController,
              obscureText: _obscurePassword,
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            if (authState.errorMessage != null) ...[
              Text(
                authState.errorMessage!,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  color: AppColors.statusCancelledForeground,
                ),
              ),
              const SizedBox(height: AppSpacing.spaceMd),
            ],

            AppButton(
              label: 'Create Account',
              isLoading: authState.isLoading,
              onPressed: _register,
            ),
          ],
        ),
      ),
    );
  }

  bool _validateBaseFields() {
    if (_fullNameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _passwordController.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Complete all fields and use at least 6 password characters.',
          ),
        ),
      );
      return false;
    }
    return true;
  }

  Future<void> _register() async {
    if (!_validateBaseFields()) return;
    final names = _fullNameController.text.trim().split(RegExp(r'\s+'));
    final firstName = names.first;
    final lastName = names.length > 1 ? names.sublist(1).join(' ') : '';
    final success = await ref
        .read(authStateProvider.notifier)
        .register(
          firstName,
          lastName,
          _phoneController.text.trim(),
          _passwordController.text,
          '',
        );
    if (success && mounted) context.goNamed(RouteNames.home);
  }
}
