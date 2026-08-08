import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/presentation/home_page.dart';
import 'address_onboarding_page.dart';
import 'providers/address_provider.dart';

class StartupGate extends ConsumerWidget {
  const StartupGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(activeAddressProvider)
        .when(
          loading: () => const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          error: (_, __) => const AddressOnboardingPage(),
          data: (address) => address == null
              ? const AddressOnboardingPage()
              : const HomePage(),
        );
  }
}
