import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n/app_strings.dart';
import '../../theme/app_theme.dart';
import 'ens_network_image.dart';

/// Premium catalog/menu image picker with local + remote preview support.
class PhotoPickerTile extends StatelessWidget {
  const PhotoPickerTile({
    super.key,
    required this.locale,
    this.localFilePath,
    this.remoteImageUrl,
    this.imagePath,
    required this.onImagePicked,
    required this.onRemove,
    this.onRemoteUrlPicked,
    this.onSearchImages,
    this.isUploading = false,
  });

  final String locale;

  /// Device file path — shown immediately after pick (before/during upload).
  final String? localFilePath;

  /// Uploaded or API image URL/path — shown after upload or when editing.
  final String? remoteImageUrl;

  /// Legacy single value: local path or remote URL.
  final String? imagePath;

  final ValueChanged<String?> onImagePicked;
  final VoidCallback onRemove;
  final ValueChanged<String>? onRemoteUrlPicked;
  final Future<String?> Function()? onSearchImages;
  final bool isUploading;

  String? get _localPath {
    if (localFilePath != null && localFilePath!.isNotEmpty) {
      return _isLocalDevicePath(localFilePath!) ? localFilePath : null;
    }
    if (imagePath != null && _isLocalDevicePath(imagePath!)) {
      return imagePath;
    }
    return null;
  }

  String? get _remoteSrc {
    if (remoteImageUrl != null && remoteImageUrl!.trim().isNotEmpty) {
      return remoteImageUrl;
    }
    if (imagePath != null && !_isLocalDevicePath(imagePath!)) {
      return imagePath;
    }
    return null;
  }

  bool get _hasPreview =>
      (_localPath != null && File(_localPath!).existsSync()) ||
      (_remoteSrc != null && _remoteSrc!.trim().isNotEmpty);

  static bool _isLocalDevicePath(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return false;
    }
    if (path.startsWith('/uploads/') || path.startsWith('/api/uploads/')) {
      return false;
    }
    if (path.startsWith('data:')) return false;
    if (path.contains('\\') || RegExp(r'^[A-Za-z]:[/\\]').hasMatch(path)) {
      return true;
    }
    if (path.startsWith('/')) {
      return File(path).existsSync();
    }
    return File(path).existsSync();
  }

  Future<void> _pickFromSource(BuildContext context, ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
    );
    if (file != null) {
      onImagePicked(file.path);
    }
  }

  Future<void> _openImageSearch(BuildContext context) async {
    if (onSearchImages == null || isUploading) return;
    final url = await onSearchImages!();
    if (url != null && url.isNotEmpty) {
      onRemoteUrlPicked?.call(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(locale);
    final hasPreview = _hasPreview;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: hasPreview
              ? AppColors.softPurple.withValues(alpha: 0.35)
              : AppColors.pageBackground,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: isUploading
                ? null
                : () => _pickFromSource(context, ImageSource.gallery),
            borderRadius: BorderRadius.circular(16),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: hasPreview
                      ? AppColors.primary.withValues(alpha: 0.28)
                      : AppColors.border.withValues(alpha: 0.75),
                  width: hasPreview ? 1.5 : 1,
                ),
              ),
              child: SizedBox(
                height: hasPreview ? 120 : 108,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (hasPreview)
                      _PreviewImage(
                        localPath: _localPath,
                        remoteSrc: _remoteSrc,
                      )
                    else
                      _EmptyPreviewHint(
                        title: s.t('addPhoto'),
                        hint: s.t('addPhotoHint'),
                      ),
                    if (isUploading)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.38),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Center(
                            child: SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (hasPreview && !isUploading)
                      PositionedDirectional(
                        top: 8,
                        end: 8,
                        child: _IconChip(
                          icon: Icons.close_rounded,
                          onTap: onRemove,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _SourceChip(
                icon: Icons.photo_library_outlined,
                label: s.t('pickFromGallery'),
                onTap: isUploading
                    ? null
                    : () => _pickFromSource(context, ImageSource.gallery),
              ),
            ),
            if (onSearchImages != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _SourceChip(
                  icon: Icons.image_search_outlined,
                  label: s.t('searchImages'),
                  onTap: isUploading
                      ? null
                      : () => _openImageSearch(context),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PreviewImage extends StatelessWidget {
  const _PreviewImage({
    required this.localPath,
    required this.remoteSrc,
  });

  final String? localPath;
  final String? remoteSrc;

  @override
  Widget build(BuildContext context) {
    if (localPath != null && File(localPath!).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image(
          image: FileImage(File(localPath!)),
          width: 112,
          height: 112,
          fit: BoxFit.cover,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 96,
        height: 96,
        child: EnsNetworkImage(
          imageUrl: remoteSrc,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _EmptyPreviewHint extends StatelessWidget {
  const _EmptyPreviewHint({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.add_photo_alternate_outlined,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            hint,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  const _SourceChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.border.withValues(alpha: 0.85),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: onTap == null
                    ? AppColors.textSubtle
                    : AppColors.accentPurple,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: onTap == null
                            ? AppColors.textSubtle
                            : AppColors.textPrimary,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconChip extends StatelessWidget {
  const _IconChip({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.48),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
      ),
    );
  }
}
