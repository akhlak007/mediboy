import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';

import '../../../app/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import 'providers/prescription_provider.dart';

class PrescriptionsPage extends ConsumerStatefulWidget {
  const PrescriptionsPage({super.key});

  @override
  ConsumerState<PrescriptionsPage> createState() => _PrescriptionsPageState();
}

class _PrescriptionsPageState extends ConsumerState<PrescriptionsPage> {
  bool _loadRequested = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (ref.read(authStateProvider).status == AuthStatus.authenticated) {
        _loadRequested = true;
        ref.read(prescriptionProvider.notifier).load();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final state = ref.watch(prescriptionProvider);

    if (auth.status == AuthStatus.authenticated && !_loadRequested) {
      _loadRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(prescriptionProvider.notifier).load();
      });
    } else if (auth.status != AuthStatus.authenticated) {
      _loadRequested = false;
    }

    if (auth.status != AuthStatus.authenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Prescriptions')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.spaceXl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline,
                  size: 56,
                  color: AppColors.primary,
                ),
                const SizedBox(height: AppSpacing.spaceMd),
                Text('Login required', style: AppTypography.h3),
                const SizedBox(height: AppSpacing.spaceSm),
                const Text('Please log in to manage your prescriptions.'),
                const SizedBox(height: AppSpacing.spaceLg),
                AppButton(
                  label: 'Log In',
                  onPressed: () => context.pushNamed(RouteNames.login),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Upload Prescription')),
      body: RefreshIndicator(
        onRefresh: ref.read(prescriptionProvider.notifier).load,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.spaceLg),
          children: [
            Text('Upload Prescription', style: AppTypography.h2),
            Text(
              'Upload a clear photo or PDF, then select it for an RX order.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),
            InkWell(
              onTap: state.isBusy ? null : () => _pickAndUpload(select: true),
              borderRadius: AppRadius.borderLg,
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.5),
                  borderRadius: AppRadius.borderLg,
                  border: Border.all(color: AppColors.primary, width: 1.5),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (state.isBusy)
                      const CircularProgressIndicator()
                    else
                      const Icon(
                        Icons.cloud_upload_outlined,
                        size: 48,
                        color: AppColors.primary,
                      ),
                    const SizedBox(height: AppSpacing.spaceSm),
                    Text(
                      'Tap to select files',
                      style: AppTypography.h4.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      'JPG, JPEG, PNG or PDF • Maximum 2 MB',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
            ),
            if (state.error != null) ...[
              const SizedBox(height: AppSpacing.spaceMd),
              Text(
                state.error!,
                style: AppTypography.caption.copyWith(
                  color: AppColors.statusCancelledForeground,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.spaceSm),
              Center(
                child: OutlinedButton.icon(
                  onPressed: () => _pickAndUpload(select: true),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry Upload'),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.spaceXl),
            Row(
              children: [
                Expanded(
                  child: Text('Saved Prescriptions', style: AppTypography.h3),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: state.isLoading
                      ? null
                      : ref.read(prescriptionProvider.notifier).load,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            if (state.isLoading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.spaceXl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.spaceXl,
                ),
                child: Text(
                  'No prescriptions uploaded yet.',
                  style: AppTypography.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              )
            else
              ...state.items.map(
                (item) => Card(
                  child: CheckboxListTile(
                    value: state.selectedIds.contains(item.id),
                    onChanged: state.isBusy
                        ? null
                        : (_) => ref
                              .read(prescriptionProvider.notifier)
                              .toggle(item.id),
                    title: Text(
                      item.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: const Text('Tap to select for checkout'),
                    secondary: IconButton(
                      tooltip: 'Delete prescription',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.statusCancelledForeground,
                      ),
                      onPressed: state.isBusy
                          ? null
                          : () => _confirmDelete(item.id),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.spaceLg),
            AppButton(
              label: state.selectedValues.isEmpty
                  ? 'Upload & Select New'
                  : 'Use Selected (${state.selectionCount})',
              isLoading: state.isBusy,
              onPressed: state.selectedValues.isEmpty
                  ? () => _pickAndUpload(select: true)
                  : () => context.pop(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUpload({required bool select}) async {
    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
        withData: true,
      );
    } catch (_) {
      try {
        result = await FilePicker.platform.pickFiles(
          allowMultiple: true,
          type: FileType.any,
          withData: true,
        );
      } catch (_) {
        result = null;
      }
    }
    if (result == null || result.files.isEmpty || !mounted) return;

    const allowedExtensions = {'jpg', 'jpeg', 'png', 'pdf'};
    final tempDir = await getTemporaryDirectory();
    final paths = <String>[];

    for (final file in result.files) {
      final ext = (file.extension ?? file.name.split('.').last).toLowerCase();
      if (!allowedExtensions.contains(ext)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Prescription files must be JPG, JPEG, PNG, or PDF.'),
          ),
        );
        return;
      }
      if (file.path != null && file.path!.isNotEmpty && await File(file.path!).exists()) {
        paths.add(file.path!);
      } else if (file.bytes != null) {
        final sanitized = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final tempFile = File('${tempDir.path}/rx_${DateTime.now().microsecondsSinceEpoch}_$sanitized');
        await tempFile.writeAsBytes(file.bytes!);
        paths.add(tempFile.path);
      }
    }

    if (paths.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('One or more selected files could not be read.'),
        ),
      );
      return;
    }
    final success = await ref
        .read(prescriptionProvider.notifier)
        .upload(paths, select: select, isCheckout: false);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prescription uploaded successfully.')),
      );
      if (select && context.canPop()) context.pop();
    }
  }

  Future<void> _confirmDelete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete prescription?'),
        content: const Text('This prescription will be removed permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(prescriptionProvider.notifier).delete(id);
    }
  }
}
