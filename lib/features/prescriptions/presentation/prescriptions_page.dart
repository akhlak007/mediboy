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
import '../../../core/widgets/app_image.dart';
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
              'Upload a clear photo, then select it for an RX order.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),
            InkWell(
              onTap: state.isBusy ? null : () => _pickAndUpload(select: false),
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
                      'JPG, JPEG, or PNG • Maximum 10 MB',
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
              LayoutBuilder(
                builder: (context, constraints) {
                  final columnCount = constraints.maxWidth >= 320 ? 2 : 1;
                  return GridView.builder(
                    key: const Key('prescription-grid'),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: state.items.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columnCount,
                      crossAxisSpacing: AppSpacing.spaceMd,
                      mainAxisSpacing: AppSpacing.spaceMd,
                      childAspectRatio: columnCount == 2 ? 0.82 : 1.7,
                    ),
                    itemBuilder: (context, index) {
                      final item = state.items[index];
                      return _PrescriptionPreviewCard(
                        item: item,
                        isSelected: state.selectedIds.contains(item.id),
                        isEnabled: !state.isBusy,
                        onToggle: () => ref
                            .read(prescriptionProvider.notifier)
                            .toggle(item.id),
                        onDelete: () => _confirmDelete(item.id),
                      );
                    },
                  );
                },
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
        type: FileType.image,
        withData: true,
      );
    } catch (_) {
      try {
        result = await FilePicker.platform.pickFiles(
          allowMultiple: true,
          type: FileType.custom,
          allowedExtensions: const ['jpg', 'jpeg', 'png'],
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
    }
    if (result == null || result.files.isEmpty || !mounted) return;

    const allowedExtensions = {'jpg', 'jpeg', 'png'};
    const maxBytes = 10 * 1024 * 1024;
    final tempDir = await getTemporaryDirectory();
    final paths = <String>[];

    for (final file in result.files) {
      var ext = (file.extension ?? '').toLowerCase();
      if (ext.isEmpty && file.name.contains('.')) {
        ext = file.name.split('.').last.toLowerCase();
      }
      if (ext.isEmpty && file.path != null && file.path!.contains('.')) {
        ext = file.path!.split('.').last.toLowerCase();
      }
      if (!allowedExtensions.contains(ext)) {
        final bytes = file.bytes ??
            (file.path != null && File(file.path!).existsSync()
                ? File(file.path!).readAsBytesSync()
                : null);
        if (bytes != null && bytes.length >= 4) {
          if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
            ext = 'jpg';
          } else if (bytes[0] == 0x89 &&
              bytes[1] == 0x50 &&
              bytes[2] == 0x4E &&
              bytes[3] == 0x47) {
            ext = 'png';
          }
        }
      }

      if (!allowedExtensions.contains(ext)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Prescription files must be JPG, JPEG, or PNG.'),
          ),
        );
        return;
      }
      if (file.size > maxBytes) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${file.name} is larger than 10 MB.'),
          ),
        );
        return;
      }
      if (file.path != null &&
          file.path!.isNotEmpty &&
          await File(file.path!).exists()) {
        final pathLower = file.path!.toLowerCase();
        if (pathLower.endsWith('.jpg') ||
            pathLower.endsWith('.jpeg') ||
            pathLower.endsWith('.png')) {
          paths.add(file.path!);
        } else {
          final sanitized = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
          final tempFile = File(
            '${tempDir.path}/rx_${DateTime.now().microsecondsSinceEpoch}_$sanitized.$ext',
          );
          await File(file.path!).copy(tempFile.path);
          paths.add(tempFile.path);
        }
      } else if (file.bytes != null) {
        final sanitized = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final dotExt = sanitized.toLowerCase().endsWith('.$ext') ? '' : '.$ext';
        final tempFile = File(
          '${tempDir.path}/rx_${DateTime.now().microsecondsSinceEpoch}_$sanitized$dotExt',
        );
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
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Prescription uploaded successfully.')),
        );
        if (select && context.canPop()) context.pop();
      } else {
        final err = ref.read(prescriptionProvider).error;
        if (err != null && err.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(err),
              backgroundColor: AppColors.statusCancelledForeground,
            ),
          );
        }
      }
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

class _PrescriptionPreviewCard extends StatelessWidget {
  const _PrescriptionPreviewCard({
    required this.item,
    required this.isSelected,
    required this.isEnabled,
    required this.onToggle,
    required this.onDelete,
  });

  final PrescriptionRecord item;
  final bool isSelected;
  final bool isEnabled;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  bool get _isPdf {
    final source = '${item.fileName} ${item.fileUrl ?? ''}'.toLowerCase();
    return source.contains('.pdf');
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.borderLg,
      child: InkWell(
        onTap: isEnabled ? onToggle : null,
        borderRadius: AppRadius.borderLg,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.borderLg,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 2 : 1,
            ),
            boxShadow: AppElevation.elevationLow,
          ),
          child: ClipRRect(
            borderRadius: AppRadius.borderLg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_isPdf)
                        const ColoredBox(
                          color: AppColors.surfaceSecondary,
                          child: Icon(
                            Icons.picture_as_pdf_outlined,
                            color: AppColors.statusCancelledForeground,
                            size: 46,
                          ),
                        )
                      else
                        AppImage(
                          imageUrl: item.displayImageUrl,
                          fit: BoxFit.cover,
                          fallbackIcon: Icons.receipt_long_outlined,
                          fallbackBgColor: AppColors.surfaceSecondary,
                          useDefaultFallbackAsset: false,
                        ),
                      Positioned(
                        top: AppSpacing.spaceSm,
                        left: AppSpacing.spaceSm,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                          ),
                          child: Checkbox(
                            value: isSelected,
                            onChanged: isEnabled ? (_) => onToggle() : null,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                      Positioned(
                        top: AppSpacing.spaceSm,
                        right: AppSpacing.spaceSm,
                        child: Material(
                          color: AppColors.surface,
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Delete prescription',
                            onPressed: isEnabled ? onDelete : null,
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.statusCancelledForeground,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.spaceXs),
                      Text(
                        isSelected ? 'Selected for checkout' : 'Tap to select',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
