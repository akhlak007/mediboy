import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_names.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/buttons/app_button.dart';

enum _ResetStep { phone, otp, password }

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  _ResetStep _step = _ResetStep.phone;
  bool _busy = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.spaceXl),
            const Icon(
              Icons.lock_reset_rounded,
              size: 64,
              color: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.spaceLg),
            Text(
              'Forgot Password?',
              style: AppTypography.h2,
              textAlign: TextAlign.center,
            ),
            Text(
              _instruction,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.spaceXxl),
            AppTextField(
              label: 'Phone Number',
              hintText: '01XXXXXXXXX',
              controller: _phone,
              keyboardType: TextInputType.phone,
              prefixIcon: const Icon(Icons.phone_outlined),
              enabled: _step == _ResetStep.phone,
            ),
            if (_step == _ResetStep.otp) ...[
              const SizedBox(height: AppSpacing.spaceMd),
              AppTextField(
                label: 'OTP Code',
                hintText: 'Enter SMS OTP',
                controller: _otp,
                keyboardType: TextInputType.number,
                prefixIcon: const Icon(Icons.password_rounded),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : _sendOtp,
                  child: const Text('Resend OTP'),
                ),
              ),
            ],
            if (_step == _ResetStep.password) ...[
              const SizedBox(height: AppSpacing.spaceMd),
              AppTextField(
                label: 'New Password',
                hintText: 'At least 6 characters',
                controller: _password,
                obscureText: _obscurePassword,
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? 'Show new password'
                      : 'Hide new password',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              const SizedBox(height: AppSpacing.spaceMd),
              AppTextField(
                label: 'Confirm Password',
                hintText: 'Repeat new password',
                controller: _confirmPassword,
                obscureText: _obscureConfirmPassword,
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscureConfirmPassword
                      ? 'Show confirm password'
                      : 'Hide confirm password',
                  icon: Icon(
                    _obscureConfirmPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(
                    () => _obscureConfirmPassword = !_obscureConfirmPassword,
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.spaceMd),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  color: AppColors.statusCancelledForeground,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.spaceXl),
            AppButton(
              label: _buttonLabel,
              isLoading: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  String get _instruction => switch (_step) {
    _ResetStep.phone => 'Enter your registered phone number to receive an OTP.',
    _ResetStep.otp => 'Verify the OTP sent to ${_phone.text.trim()}.',
    _ResetStep.password => 'Choose a new password for your account.',
  };

  String get _buttonLabel => switch (_step) {
    _ResetStep.phone => 'Send OTP',
    _ResetStep.otp => 'Verify OTP',
    _ResetStep.password => 'Reset Password',
  };

  Future<void> _submit() async {
    switch (_step) {
      case _ResetStep.phone:
        await _sendOtp();
      case _ResetStep.otp:
        await _verifyOtp();
      case _ResetStep.password:
        await _resetPassword();
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _error = error is ApiException ? error.message : error.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendOtp() async {
    if (_phone.text.trim().isEmpty) {
      setState(() => _error = 'Enter your registered phone number.');
      return;
    }
    await _run(() async {
      await ref
          .read(authRepositoryProvider)
          .sendPasswordResetOtp(_phone.text.trim());
      if (mounted) setState(() => _step = _ResetStep.otp);
    });
  }

  Future<void> _verifyOtp() async {
    if (_otp.text.trim().isEmpty) {
      setState(() => _error = 'Enter the OTP sent to your phone.');
      return;
    }
    await _run(() async {
      await ref
          .read(authRepositoryProvider)
          .verifyPasswordResetOtp(_phone.text.trim(), _otp.text.trim());
      if (mounted) setState(() => _step = _ResetStep.password);
    });
  }

  Future<void> _resetPassword() async {
    if (_password.text.length < 6 || _password.text != _confirmPassword.text) {
      setState(
        () =>
            _error = 'Passwords must match and contain at least 6 characters.',
      );
      return;
    }
    await _run(() async {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(_phone.text.trim(), _password.text, _otp.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password reset successfully. Please log in.'),
        ),
      );
      context.goNamed(RouteNames.login);
    });
  }
}
