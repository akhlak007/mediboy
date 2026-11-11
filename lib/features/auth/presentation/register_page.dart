import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/buttons/app_button.dart';
import 'providers/auth_provider.dart';

enum _RegisterStep { details, otp }

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _referralController = TextEditingController();
  final _otpController = TextEditingController();

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _returnPolicyRecognizer;
  late final TapGestureRecognizer _privacyPolicyRecognizer;

  _RegisterStep _step = _RegisterStep.details;
  bool _obscurePassword = true;
  bool _agreeToTerms = false;
  String? _validationError;
  String? _otpStatusMessage;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _showPolicySheet(
        'Terms and Conditions',
        'By creating a Mediboy account, you confirm that your personal and prescription details are accurate and agree to comply with applicable pharmacy guidelines.',
      );
    _returnPolicyRecognizer = TapGestureRecognizer()
      ..onTap = () => _showPolicySheet(
        'Return Policy',
        'Eligible sealed medicines and healthcare items in original condition may be returned upon delivery inspection or by contacting Mediboy support.',
      );
    _privacyPolicyRecognizer = TapGestureRecognizer()
      ..onTap = () => _showPolicySheet(
        'Privacy Policy',
        'Mediboy securely stores your contact details, delivery addresses, and prescription images solely to process and deliver your pharmacy orders.',
      );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(authStateProvider).errorMessage != null) {
        ref.read(authStateProvider.notifier).clearError();
      }
    });
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _referralController.dispose();
    _otpController.dispose();
    _termsRecognizer.dispose();
    _returnPolicyRecognizer.dispose();
    _privacyPolicyRecognizer.dispose();
    super.dispose();
  }

  void _closePage() {
    if (Navigator.canPop(context)) {
      context.pop();
    } else {
      context.goNamed(RouteNames.home);
    }
  }

  void _returnToDetailsStep() {
    ref.read(authStateProvider.notifier).clearError();
    setState(() {
      _validationError = null;
      _otpStatusMessage = null;
      _step = _RegisterStep.details;
    });
  }

  void _clearInlineError([String _ = '']) {
    if (_validationError != null || _otpStatusMessage != null) {
      setState(() {
        _validationError = null;
        _otpStatusMessage = null;
      });
    }
  }

  Future<void> _showPolicySheet(String title, String summary) async {
    await AppModalSheet.show<void>(
      context: context,
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            summary,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.spaceLg),
          AppButton(
            label: 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isOtpStep = _step == _RegisterStep.otp;

    return PopScope(
      canPop: !isOtpStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isOtpStep) {
          _returnToDetailsStep();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.surface,
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _RegisterHeroHeader(
                  isOtpStep: isOtpStep,
                  phone: _phoneController.text.trim(),
                  onClose: _closePage,
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.spaceLg),
                  child: isOtpStep
                      ? _buildOtpStep(authState)
                      : _buildDetailsStep(authState),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsStep(AuthState authState) {
    final errorText = _validationError ?? authState.errorMessage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          key: const Key('register-first-name'),
          label: 'First Name',
          hintText: 'Enter first name',
          controller: _firstNameController,
          onChanged: _clearInlineError,
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        AppTextField(
          key: const Key('register-last-name'),
          label: 'Last Name',
          hintText: 'Enter last name',
          controller: _lastNameController,
          onChanged: _clearInlineError,
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        AppTextField(
          key: const Key('register-phone'),
          label: 'Phone Number',
          hintText: '01xxxxxxxxx',
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          onChanged: _clearInlineError,
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        AppTextField(
          key: const Key('register-password'),
          label: 'Password',
          hintText: 'Create a password',
          controller: _passwordController,
          obscureText: _obscurePassword,
          onChanged: _clearInlineError,
          suffixIcon: IconButton(
            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppColors.textMuted,
            ),
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        AppTextField(
          key: const Key('register-referral-id'),
          label: 'Referral ID (Optional)',
          hintText: 'Enter referral ID',
          controller: _referralController,
          onChanged: _clearInlineError,
        ),
        const SizedBox(height: AppSpacing.spaceLg),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                key: const Key('register-terms-checkbox'),
                value: _agreeToTerms,
                activeColor: AppColors.primary,
                side: const BorderSide(color: AppColors.borderStrong, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                onChanged: authState.isLoading
                    ? null
                    : (value) => setState(() {
                        _agreeToTerms = value ?? false;
                        _validationError = null;
                      }),
              ),
            ),
            const SizedBox(width: AppSpacing.spaceSm),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text.rich(
                  TextSpan(
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                    children: [
                      const TextSpan(text: 'I agree to the '),
                      TextSpan(
                        text: 'Terms and Conditions',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        recognizer: _termsRecognizer,
                      ),
                      const TextSpan(text: ', '),
                      TextSpan(
                        text: 'Return Policy',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        recognizer: _returnPolicyRecognizer,
                      ),
                      const TextSpan(text: ' and '),
                      TextSpan(
                        text: 'Privacy Policy',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        recognizer: _privacyPolicyRecognizer,
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.spaceMd),
          Text(
            errorText,
            key: const Key('register-error-text'),
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              color: AppColors.statusCancelledForeground,
              fontSize: 12.5,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.spaceLg),
        ElevatedButton(
          key: const Key('register-next-button'),
          onPressed: authState.isLoading ? null : _sendOtpAndAdvance,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.surfaceSecondary,
            elevation: 0,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.spaceLg,
              vertical: AppSpacing.spaceMd,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadius.borderMd,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (authState.isLoading) ...[
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(width: AppSpacing.spaceSm),
              ],
              Text(
                'Next',
                style: AppTypography.button.copyWith(color: Colors.white),
              ),
              if (!authState.isLoading) ...[
                const SizedBox(width: AppSpacing.spaceSm),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ],
            ],
          ),
        ),
        _SignInFooter(
          onSignIn: () => context.goNamed(RouteNames.login),
        ),
      ],
    );
  }

  Widget _buildOtpStep(AuthState authState) {
    final phone = _phoneController.text.trim();
    final errorText = _validationError ?? authState.errorMessage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.spaceLg,
            vertical: AppSpacing.spaceMd,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceSecondary,
            borderRadius: AppRadius.borderMd,
            border: Border.all(color: AppColors.border),
          ),
          child: Text.rich(
            TextSpan(
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
              children: [
                const TextSpan(text: 'Enter the one-time code sent to '),
                TextSpan(
                  text: phone,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.spaceLg),
        Text(
          'Verification code',
          style: AppTypography.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.spaceXs + 2),
        TextFormField(
          key: const Key('register-otp-field'),
          controller: _otpController,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          onChanged: _clearInlineError,
          style: AppTypography.h3.copyWith(
            color: AppColors.textPrimary,
            letterSpacing: 4,
          ),
          decoration: InputDecoration(
            hintText: 'Enter OTP',
            hintStyle: AppTypography.h3.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w400,
              letterSpacing: 4,
            ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.spaceLg,
              vertical: AppSpacing.spaceMd,
            ),
            enabledBorder: const OutlineInputBorder(
              borderRadius: AppRadius.borderMd,
              borderSide: BorderSide(color: AppColors.borderStrong, width: 1.5),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: AppRadius.borderMd,
              borderSide: BorderSide(color: AppColors.borderFocus, width: 2),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.spaceSm,
          runSpacing: AppSpacing.spaceXs,
          children: [
            TextButton.icon(
              key: const Key('register-change-details-button'),
              onPressed: authState.isLoading ? null : _returnToDetailsStep,
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text('Change details'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            TextButton(
              key: const Key('register-resend-otp-button'),
              onPressed: authState.isLoading ? null : _resendOtp,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Resend OTP',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.spaceMd),
          Text(
            errorText,
            key: const Key('register-error-text'),
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              color: AppColors.statusCancelledForeground,
              fontSize: 12.5,
            ),
          ),
        ] else if (_otpStatusMessage != null) ...[
          const SizedBox(height: AppSpacing.spaceMd),
          Text(
            _otpStatusMessage!,
            key: const Key('register-otp-status'),
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              color: AppColors.statusDeliveredForeground,
              fontSize: 12.5,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.spaceLg),
        AppButton(
          key: const Key('register-verify-button'),
          label: 'Verify & Register',
          isLoading: authState.isLoading,
          onPressed: _verifyAndRegister,
        ),
        _SignInFooter(
          onSignIn: () => context.goNamed(RouteNames.login),
        ),
      ],
    );
  }

  Future<void> _sendOtpAndAdvance() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    if (firstName.isEmpty) {
      setState(() => _validationError = 'First name is required.');
      return;
    }
    if (lastName.isEmpty) {
      setState(() => _validationError = 'Last name is required.');
      return;
    }
    if (phone.isEmpty || phone.length < 10) {
      setState(() => _validationError = 'Enter a valid phone number.');
      return;
    }
    if (password.length < 6) {
      setState(
        () => _validationError = 'Password must be at least 6 characters.',
      );
      return;
    }
    if (!_agreeToTerms) {
      setState(
        () => _validationError =
            'Please agree to the Terms and Conditions, Return Policy and Privacy Policy.',
      );
      return;
    }

    setState(() {
      _validationError = null;
      _otpStatusMessage = null;
    });

    final sent = await ref
        .read(authStateProvider.notifier)
        .sendRegistrationOtp(phone);
    if (!mounted || !sent) return;

    setState(() {
      _otpController.clear();
      _step = _RegisterStep.otp;
    });
  }

  Future<void> _resendOtp() async {
    setState(() {
      _validationError = null;
      _otpStatusMessage = null;
    });

    final sent = await ref
        .read(authStateProvider.notifier)
        .sendRegistrationOtp(_phoneController.text.trim());
    if (!mounted || !sent) return;

    setState(
      () => _otpStatusMessage = 'A new verification code has been sent.',
    );
  }

  Future<void> _verifyAndRegister() async {
    final otp = _otpController.text.trim();
    if (otp.isEmpty) {
      setState(
        () =>
            _validationError = 'Enter the verification code sent to your phone.',
      );
      return;
    }

    setState(() {
      _validationError = null;
      _otpStatusMessage = null;
    });

    final referral = _referralController.text.trim();
    final success = await ref
        .read(authStateProvider.notifier)
        .register(
          _firstNameController.text.trim(),
          _lastNameController.text.trim(),
          _phoneController.text.trim(),
          _passwordController.text,
          otp,
          referralId: referral.isEmpty ? null : referral,
        );
    if (success && mounted) {
      context.goNamed(RouteNames.home);
    }
  }
}

class _RegisterHeroHeader extends StatelessWidget {
  final bool isOtpStep;
  final String phone;
  final VoidCallback onClose;

  const _RegisterHeroHeader({
    required this.isOtpStep,
    required this.phone,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.primary,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.spaceLg,
            AppSpacing.spaceXs,
            AppSpacing.spaceLg,
            AppSpacing.spaceXl,
          ),
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  key: const Key('register-close-button'),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: onClose,
                ),
              ),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isOtpStep
                      ? Icons.verified_user_outlined
                      : Icons.person_add_outlined,
                  size: 28,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: AppSpacing.spaceMd),
              Text(
                isOtpStep ? 'Verify your phone' : 'Create your account',
                style: AppTypography.h2.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.spaceXs),
              Text(
                isOtpStep
                    ? 'We sent a verification code to $phone.'
                    : 'Join Mediboy to order medicines with ease.',
                style: AppTypography.bodySmall.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.spaceLg),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const _StepProgressPill(active: true),
                  const SizedBox(width: AppSpacing.spaceSm),
                  _StepProgressPill(active: isOtpStep),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepProgressPill extends StatelessWidget {
  final bool active;

  const _StepProgressPill({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 5,
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.white.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

class _SignInFooter extends StatelessWidget {
  final VoidCallback onSignIn;

  const _SignInFooter({required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: AppSpacing.spaceXl),
        const Divider(color: AppColors.border, height: 1),
        const SizedBox(height: AppSpacing.spaceLg),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Already have an account? ',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            GestureDetector(
              key: const Key('register-sign-in-link'),
              onTap: onSignIn,
              child: Text(
                'Sign in',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
