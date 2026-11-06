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

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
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
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_outline,
                  size: 56,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.spaceLg),
            Text(
              'Welcome Back',
              style: AppTypography.h2,
              textAlign: TextAlign.center,
            ),
            Text(
              'Log in to manage orders, wallet & prescriptions',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.spaceXxl),

            AppTextField(
              label: 'Phone Number',
              hintText: 'Enter phone number',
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
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.pushNamed(RouteNames.resetPassword),
                child: const Text('Forgot Password?'),
              ),
            ),
            const SizedBox(height: AppSpacing.spaceSm),

            if (authState.errorMessage != null) ...[
              Text(
                authState.errorMessage!,
                style: AppTypography.caption.copyWith(
                  color: AppColors.statusCancelledForeground,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.spaceMd),
            ],

            AppButton(
              label: 'Log-In',
              isLoading: authState.isLoading,
              onPressed: () async {
                final success = await ref
                    .read(authStateProvider.notifier)
                    .login(
                      _phoneController.text.trim(),
                      _passwordController.text.trim(),
                    );
                if (success && context.mounted) {
                  context.goNamed(RouteNames.home);
                }
              },
            ),
            const SizedBox(height: AppSpacing.spaceMd),

            AppButton(
              label: 'Continue as Guest',
              variant: AppButtonVariant.secondary,
              onPressed: () => context.goNamed(RouteNames.home),
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Don't have an account? ",
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                GestureDetector(
                  onTap: () => context.pushNamed(RouteNames.register),
                  child: Text(
                    'Register',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
