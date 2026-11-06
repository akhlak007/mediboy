import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../home/presentation/home_page.dart';
import 'guest_location_dialog.dart';
import 'providers/address_provider.dart';

class StartupGate extends ConsumerStatefulWidget {
  const StartupGate({super.key});

  @override
  ConsumerState<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends ConsumerState<StartupGate> {
  bool _dialogActive = false;

  void _requireAddress() {
    if (_dialogActive) return;
    _dialogActive = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await GuestLocationDialog.show(context);
      if (!mounted) return;

      _dialogActive = false;
      // The dialog should normally close only after a successful save. Keep
      // enforcing the gate if the route was ever removed unexpectedly.
      if (ref.read(activeAddressProvider).valueOrNull == null) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    return ref
        .watch(activeAddressProvider)
        .when(
          loading: () => const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          error: (_, __) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => ref
                    .read(activeAddressProvider.notifier)
                    .loadActiveAddress(),
                child: const Text('Try again'),
              ),
            ),
          ),
          data: (address) {
            if (auth.status != AuthStatus.authenticated && address == null) {
              _requireAddress();
            }
            return const HomePage();
          },
        );
  }
}
