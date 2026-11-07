import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/router/route_names.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bottom_nav/mediboy_bottom_nav.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../address/presentation/providers/address_provider.dart';
import '../../auth/domain/models/user_model.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../orders/domain/models/order_model.dart';
import '../../orders/presentation/my_orders_page.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final user = auth.user;
    final onboardingProfile = ref.watch(activeAddressProvider).valueOrNull;
    final signedIn = auth.status == AuthStatus.authenticated && user != null;
    final cart = ref.watch(cartProvider);

    final profileName = onboardingProfile?.fullName.trim().isNotEmpty == true
        ? onboardingProfile!.fullName.trim()
        : user?.fullName ?? '';
    final profilePhone =
        onboardingProfile?.contactNumber.trim().isNotEmpty == true
        ? onboardingProfile!.contactNumber.trim()
        : user?.phone ?? '';

    if (!signedIn && onboardingProfile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.spaceXl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.primaryLight,
                  child: Icon(
                    Icons.person_outline,
                    size: 44,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Continue as guest', style: AppTypography.h2),
                const SizedBox(height: 8),
                Text(
                  'Log in with your phone number and password to view your profile, cart, notifications and orders.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Log-In / Register',
                  onPressed: () => context.pushNamed(RouteNames.login),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: MediboyBottomNav(
          currentIndex: 4,
          cartBadge: cart.uniqueItemCount,
          showAuthenticatedBadges: false,
          onTap: (index) => _navigate(context, index, false),
        ),
      );
    }

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _ProfileHeader(
              name: profileName,
              phone: profilePhone,
              balance: CurrencyFormatter.format(user?.walletBalance ?? 0),
              actionLabel: signedIn ? 'Log-Out' : 'Log-In',
              onAction: () async {
                if (signedIn) {
                  await ref.read(authStateProvider.notifier).logout();
                  if (context.mounted) context.goNamed(RouteNames.home);
                } else {
                  context.pushNamed(RouteNames.login);
                }
              },
            ),
            Transform.translate(
              offset: const Offset(0, -12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    _PersonalInfoCard(
                      firstName: user?.firstName ?? _firstName(profileName),
                      lastName: user?.lastName ?? _lastName(profileName),
                      bloodGroup: user?.bloodGroup ?? 'O+',
                      willing: user?.willingToDonateBlood ?? false,
                      onEdit: signedIn
                          ? () => AppModalSheet.show<void>(
                              context: context,
                              title: 'Edit Profile',
                              child: _EditProfileForm(user: user),
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    const _OrdersSummary(),
                    const SizedBox(height: 12),
                    _MenuCard(
                      onChangePassword: () => AppModalSheet.show<void>(
                        context: context,
                        title: 'Change Password',
                        child: const _ChangePasswordForm(),
                      ),
                      onSupport: () => _openWhatsAppSupport(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MediboyBottomNav(
        currentIndex: 4,
        cartBadge: cart.uniqueItemCount,
        showAuthenticatedBadges: signedIn,
        onTap: (index) => _navigate(context, index, signedIn),
      ),
    );
  }

  static void _navigate(BuildContext context, int index, bool isAuthenticated) {
    if (index == 4 && !isAuthenticated) {
      context.goNamed(RouteNames.login);
      return;
    }
    const routes = [
      RouteNames.home,
      RouteNames.cart,
      RouteNames.orders,
      RouteNames.offers,
      RouteNames.profile,
    ];
    context.goNamed(routes[index]);
  }

  static String _firstName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? '' : parts.first;
  }

  static String _lastName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.length < 2 ? '' : parts.sublist(1).join(' ');
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.phone,
    required this.balance,
    required this.actionLabel,
    required this.onAction,
  });
  final String name;
  final String phone;
  final String balance;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 16,
        16,
        32,
      ),
      color: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Top row: Log-Out button
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(
                  color: actionLabel == 'Log-Out'
                      ? AppColors.guestIndicator.withValues(alpha: 0.6)
                      : AppColors.surface,
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    actionLabel == 'Log-Out' ? Icons.logout : Icons.login,
                    color: Colors.white,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    actionLabel,
                    style: AppTypography.caption.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Bottom row: Avatar, Name, Phone AND Wallet Balance
          Row(
            children: [
              // Avatar
              const CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primaryLight,
                child: Icon(
                  Icons.person_outline,
                  color: AppColors.primary,
                  size: 30,
                ),
              ),
              const SizedBox(width: 12),
              // Name and Phone
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTypography.h4.copyWith(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_in_talk_outlined,
                          color: Colors.white70,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          phone,
                          style: AppTypography.caption.copyWith(
                            color: Colors.white70,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Wallet Balance Card
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(
                    0xFF1E2D5B,
                  ), // Slightly lighter blue for the card
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(
                          0xFF2B52C3,
                        ), // Vibrant blue for icon background
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Wallet Balance',
                          style: AppTypography.caption.copyWith(
                            color: Colors.white70,
                            fontSize: 8,
                          ),
                        ),
                        Text(
                          balance,
                          style: AppTypography.h4.copyWith(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PersonalInfoCard extends StatelessWidget {
  const _PersonalInfoCard({
    required this.firstName,
    required this.lastName,
    required this.bloodGroup,
    required this.willing,
    required this.onEdit,
  });
  final String firstName;
  final String lastName;
  final String bloodGroup;
  final bool willing;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.primaryLight,
                child: Icon(
                  Icons.person_outline,
                  size: 17,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Personal Information',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 13),
                label: const Text('Edit'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          const Divider(),
          Row(
            children: [
              Expanded(
                child: _Info(label: 'First Name', value: firstName),
              ),
              Expanded(
                child: _Info(label: 'Last Name', value: lastName),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Info(
                  label: 'Blood Group',
                  value: '❤ $bloodGroup',
                  color: Colors.red,
                ),
              ),
              Expanded(
                child: _Info(
                  label: 'Willing to Donate Blood',
                  value: willing ? '♣ Yes, I\'m willing' : 'No',
                  color: Colors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EditProfileForm extends ConsumerStatefulWidget {
  final UserModel user;

  const _EditProfileForm({required this.user});

  @override
  ConsumerState<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends ConsumerState<_EditProfileForm> {
  static const _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late String _bloodGroup;
  late bool _willing;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.user.firstName);
    _lastNameController = TextEditingController(text: widget.user.lastName);
    _bloodGroup = _bloodGroups.contains(widget.user.bloodGroup)
        ? widget.user.bloodGroup!
        : 'O+';
    _willing = widget.user.willingToDonateBlood;
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    if (firstName.isEmpty || lastName.isEmpty) {
      setState(() => _errorMessage = 'First and last name are required.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(authStateProvider.notifier)
          .updateProfile(
            widget.user.copyWith(
              firstName: firstName,
              lastName: lastName,
              bloodGroup: _bloodGroup,
              willingToDonateBlood: _willing,
            ),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Could not update profile. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'First Name',
          controller: _firstNameController,
          enabled: !_isSaving,
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        AppTextField(
          label: 'Last Name',
          controller: _lastNameController,
          enabled: !_isSaving,
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        DropdownButtonFormField<String>(
          initialValue: _bloodGroup,
          decoration: const InputDecoration(labelText: 'Blood Group'),
          items: _bloodGroups
              .map(
                (group) => DropdownMenuItem(value: group, child: Text(group)),
              )
              .toList(),
          onChanged: _isSaving
              ? null
              : (value) {
                  if (value != null) setState(() => _bloodGroup = value);
                },
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        Material(
          color: AppColors.surface,
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Willing to Donate Blood'),
            value: _willing,
            onChanged: _isSaving
                ? null
                : (value) => setState(() => _willing = value),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.spaceSm),
          Text(
            _errorMessage!,
            style: AppTypography.caption.copyWith(
              color: AppColors.statusCancelledForeground,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.spaceLg),
        AppButton(
          label: 'Save Changes',
          isLoading: _isSaving,
          onPressed: _isSaving ? null : _save,
        ),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppTypography.caption.copyWith(fontSize: 9)),
      const SizedBox(height: 3),
      Text(
        value,
        style: AppTypography.bodySmall.copyWith(
          fontWeight: FontWeight.bold,
          color: color ?? AppColors.primary,
        ),
      ),
    ],
  );
}

class _OrdersSummary extends ConsumerWidget {
  const _OrdersSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(allOrdersProvider).valueOrNull ?? const [];

    int count(OrderStatus status) {
      if (status == OrderStatus.onTheWay) {
        return orders
            .where(
              (order) =>
                  order.status == OrderStatus.onTheWay ||
                  order.status == OrderStatus.outForDelivery ||
                  order.status == OrderStatus.shipped ||
                  order.status == OrderStatus.readyForPickup,
            )
            .length;
      }
      if (status == OrderStatus.confirmed) {
        return orders
            .where(
              (order) =>
                  order.status == OrderStatus.confirmed ||
                  order.status == OrderStatus.processing ||
                  order.status == OrderStatus.packed,
            )
            .length;
      }
      if (status == OrderStatus.cancelled) {
        return orders
            .where(
              (order) =>
                  order.status == OrderStatus.cancelled ||
                  order.status == OrderStatus.returned ||
                  order.status == OrderStatus.refunded,
            )
            .length;
      }
      return orders.where((order) => order.status == status).length;
    }

    final items = [
      (
        'Pending',
        Icons.schedule_rounded,
        Colors.orange,
        '${count(OrderStatus.pending)}',
        OrderStatus.pending,
      ),
      (
        'Confirmed',
        Icons.receipt_long_outlined,
        Colors.blue,
        '${count(OrderStatus.confirmed)}',
        OrderStatus.confirmed,
      ),
      (
        'On the Way',
        Icons.delivery_dining_outlined,
        Colors.deepPurple,
        '${count(OrderStatus.onTheWay)}',
        OrderStatus.onTheWay,
      ),
      (
        'Delivered',
        Icons.inventory_2_outlined,
        Colors.green,
        '${count(OrderStatus.delivered)}',
        OrderStatus.delivered,
      ),
      (
        'Cancelled',
        Icons.cancel_outlined,
        Colors.redAccent,
        '${count(OrderStatus.cancelled)}',
        OrderStatus.cancelled,
      ),
    ];
    return _Card(
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.primaryLight,
                child: Icon(
                  Icons.shopping_bag_outlined,
                  size: 17,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'My Orders',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  ref.read(orderFilterStatusProvider.notifier).state = null;
                  context.goNamed(RouteNames.orders);
                },
                child: const Text('View All'),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: items
                .map(
                  (item) => Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        ref.read(orderFilterStatusProvider.notifier).state =
                            item.$5;
                        context.goNamed(RouteNames.orders);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            Icon(item.$2, size: 16, color: item.$3),
                            const SizedBox(height: 4),
                            Text(
                              item.$1,
                              maxLines: 1,
                              style: AppTypography.caption.copyWith(fontSize: 8),
                            ),
                            Text(
                              item.$4,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.onChangePassword, required this.onSupport});

  final VoidCallback onChangePassword;
  final VoidCallback onSupport;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'My Prescriptions',
        Icons.receipt_long_outlined,
        Colors.blue,
        () => context.pushNamed(RouteNames.prescriptions),
      ),
      (
        'Change Password',
        Icons.lock_outline_rounded,
        Colors.redAccent,
        onChangePassword,
      ),
      (
        'Notifications',
        Icons.notifications_none_rounded,
        Colors.lightBlue,
        () => context.pushNamed(RouteNames.notifications),
      ),
      ('Help & Support', Icons.help_outline_rounded, Colors.green, onSupport),
    ];
    return _Card(
      padding: EdgeInsets.zero,
      child: Column(
        children: items
            .map(
              (item) => Material(
                color: AppColors.surface,
                child: ListTile(
                  dense: true,
                  visualDensity: const VisualDensity(vertical: -3),
                  leading: Icon(item.$2, color: item.$3, size: 19),
                  title: Text(
                    item.$1,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    size: 17,
                    color: AppColors.textMuted,
                  ),
                  onTap: item.$4,
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(12)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(
          color: AppColors.shadowMedium,
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );
}

class _ChangePasswordForm extends ConsumerStatefulWidget {
  const _ChangePasswordForm();

  @override
  ConsumerState<_ChangePasswordForm> createState() =>
      _ChangePasswordFormState();
}

class _ChangePasswordFormState extends ConsumerState<_ChangePasswordForm> {
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;
    if (currentPassword.isEmpty || newPassword.length < 6) {
      setState(() {
        _errorMessage =
            'Enter your current password and a new password of at least 6 characters.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final res = await ref
          .read(accountApiServiceProvider)
          .updatePassword(
            currentPassword: currentPassword,
            newPassword: newPassword,
          );
      final msg = ApiClient.extractMessage(res);
      final lower = msg?.toLowerCase() ?? '';
      final success = res['success'];
      final status = res['status'];
      final indicatesFailure = success == false ||
          success == 0 ||
          success == '0' ||
          success == 'false' ||
          status == false ||
          status == 0 ||
          status == '0' ||
          status == 'false' ||
          status?.toString().toLowerCase() == 'error' ||
          status?.toString().toLowerCase() == 'failed' ||
          status?.toString().toLowerCase() == 'fail' ||
          lower.contains('wrong') ||
          lower.contains('not match') ||
          lower.contains("doesn't match") ||
          lower.contains("don't match") ||
          lower.contains('does not match') ||
          lower.contains('did not match') ||
          lower.contains('not matched') ||
          lower.contains('incorrect') ||
          lower.contains('not correct') ||
          lower.contains('invalid') ||
          lower.contains('not valid') ||
          lower.contains('failed') ||
          lower.contains('failure') ||
          lower.contains('mismatch') ||
          lower.contains('error') ||
          lower.contains('unauthorized') ||
          (lower.contains('current password') && !lower.contains('success'));
      if (indicatesFailure) {
        if (!mounted) return;
        setState(() {
          _isSaving = false;
          _errorMessage =
              msg ?? 'Incorrect current password. Please try again.';
        });
        return;
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Password changed successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = error is ApiException
            ? error.message
            : error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Use your current password to secure this account update.',
          style: AppTypography.bodySmall,
        ),
        const SizedBox(height: AppSpacing.spaceLg),
        AppTextField(
          label: 'Current Password',
          controller: _currentPasswordController,
          obscureText: _obscureCurrent,
          enabled: !_isSaving,
          prefixIcon: const Icon(Icons.lock_outline_rounded),
          suffixIcon: IconButton(
            tooltip: _obscureCurrent
                ? 'Show current password'
                : 'Hide current password',
            onPressed: _isSaving
                ? null
                : () => setState(() => _obscureCurrent = !_obscureCurrent),
            icon: Icon(
              _obscureCurrent
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.spaceMd),
        AppTextField(
          label: 'New Password',
          controller: _newPasswordController,
          obscureText: _obscureNew,
          enabled: !_isSaving,
          prefixIcon: const Icon(Icons.password_rounded),
          suffixIcon: IconButton(
            tooltip: _obscureNew ? 'Show new password' : 'Hide new password',
            onPressed: _isSaving
                ? null
                : () => setState(() => _obscureNew = !_obscureNew),
            icon: Icon(
              _obscureNew
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.spaceSm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.statusCancelledBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: AppColors.statusCancelledForeground.withValues(
                  alpha: 0.3,
                ),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 16,
                  color: AppColors.statusCancelledForeground,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.statusCancelledForeground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.spaceLg),
        AppButton(
          label: 'Update Password',
          isLoading: _isSaving,
          onPressed: _isSaving ? null : _submit,
        ),
      ],
    );
  }
}

const _whatsAppSupportUrl =
    'https://api.whatsapp.com/send/?phone=8801616815056&text&type=phone_number&app_absent=0';

Future<void> _openWhatsAppSupport(BuildContext context) async {
  try {
    final opened = await launchUrl(
      Uri.parse(_whatsAppSupportUrl),
      mode: LaunchMode.externalApplication,
    );
    if (opened || !context.mounted) return;
  } catch (_) {
    if (!context.mounted) return;
  }
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Unable to open WhatsApp support.')),
  );
}
