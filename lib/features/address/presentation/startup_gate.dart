import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/presentation/home_page.dart';
import 'guest_location_dialog.dart';
import 'providers/address_provider.dart';

class StartupGate extends ConsumerStatefulWidget {
  const StartupGate({super.key});

  @override
  ConsumerState<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends ConsumerState<StartupGate> {
  bool _dialogScheduled = false;

  @override
  Widget build(BuildContext context) {
    return ref
        .watch(activeAddressProvider)
        .when(
          loading: () => const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          error: (_, __) => const HomePage(),
          data: (address) {
            if (address == null && !_dialogScheduled) {
              _dialogScheduled = true;
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                if (mounted) await GuestLocationDialog.show(context);
              });
            }
            return const HomePage();
          },
        );
  }
}
