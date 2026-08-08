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
  final _firstNameController = TextEditingController(text: 'Fazle');
  final _lastNameController = TextEditingController(text: 'Rabbi');
  final _phoneController = TextEditingController(text: '01616815056');
  final _passwordController = TextEditingController(text: 'password123');

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Join Mediboy', style: AppTypography.h2),
            Text(
              'Order medicines & healthcare supplies in 45 minutes.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'First Name',
                    hintText: 'Fazle',
                    controller: _firstNameController,
                  ),
                ),
                const SizedBox(width: AppSpacing.spaceMd),
                Expanded(
                  child: AppTextField(
                    label: 'Last Name',
                    hintText: 'Rabbi',
                    controller: _lastNameController,
                  ),
                ),
              ],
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
              obscureText: true,
              prefixIcon: const Icon(Icons.lock_outline_rounded),
            ),
            const SizedBox(height: AppSpacing.spaceXl),

            AppButton(
              label: 'Create Account',
              isLoading: authState.isLoading,
              onPressed: () async {
                final success = await ref
                    .read(authStateProvider.notifier)
                    .register(
                      _firstNameController.text.trim(),
                      _lastNameController.text.trim(),
                      _phoneController.text.trim(),
                      _passwordController.text.trim(),
                    );
                if (success && context.mounted) {
                  context.goNamed(RouteNames.home);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
