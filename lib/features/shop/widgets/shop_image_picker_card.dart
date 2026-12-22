import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../repository/shop_repository.dart';

/// Dark-themed shop image selector, preview, and upload status card.
class ShopImagePickerCard extends StatefulWidget {
  const ShopImagePickerCard({
    super.key,
    this.imageUrl,
    this.localImagePath,
    this.isUploading = false,
    this.enabled = true,
    this.isOptional = true,
    required this.onImageSelected,
    required this.onImageRemoved,
  });

  final String? imageUrl;
  final String? localImagePath;
  final bool isUploading;
  final bool enabled;
  final bool isOptional;
  final ValueChanged<String> onImageSelected;
  final VoidCallback onImageRemoved;

  @override
  State<ShopImagePickerCard> createState() => _ShopImagePickerCardState();
}

class _ShopImagePickerCardState extends State<ShopImagePickerCard> {
  final _picker = ImagePicker();
  String? _localError;

  bool get _hasImage =>
      (widget.localImagePath?.trim().isNotEmpty ?? false) ||
      (widget.imageUrl?.trim().isNotEmpty ?? false);

  Future<void> _pickFromGallery() async {
    if (!widget.enabled || widget.isUploading) return;

    setState(() => _localError = null);

    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked == null || !mounted) return;

      final path = picked.path;
      final dotIndex = path.lastIndexOf('.');
      final ext = dotIndex >= 0 ? path.substring(dotIndex + 1).toLowerCase() : '';
      if (!kAllowedShopImageExtensions.contains(ext)) {
        setState(() {
          _localError =
              'Unsupported format. Please select a JPG, PNG, or WEBP image.';
        });
        return;
      }

      final file = File(path);
      final sizeBytes = await file.length();
      if (sizeBytes > kMaxShopImageBytes) {
        if (!mounted) return;
        setState(() {
          _localError =
              'Image exceeds 5 MB limit. Please choose a smaller file.';
        });
        return;
      }

      if (!mounted) return;
      widget.onImageSelected(path);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _localError = 'Unable to pick image from gallery. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final resolvedRemoteUrl = ApiConstants.resolveImageUrl(widget.imageUrl);
    final localPath = widget.localImagePath?.trim() ?? '';

    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.add_photo_alternate_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppConstants.paddingSm),
              Expanded(
                child: Text(
                  widget.isOptional ? 'Shop Image (Optional)' : 'Shop Image',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                'JPG, PNG, WEBP • Max 5 MB',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingMd),
          if (_hasImage)
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  child: Container(
                    height: 170,
                    width: double.infinity,
                    color: AppColors.surfaceVariant,
                    child: localPath.isNotEmpty
                        ? Image.file(
                            File(localPath),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const _ImageErrorBox(),
                          )
                        : Image.network(
                            resolvedRemoteUrl,
                            fit: BoxFit.cover,
                            loadingBuilder: (_, child, progress) {
                              if (progress == null) return child;
                              return const ShimmerImagePlaceholder();
                            },
                            errorBuilder: (_, _, _) => const _ImageErrorBox(),
                          ),
                  ),
                ),
                if (widget.isUploading)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusMd,
                        ),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(
                            color: AppColors.primary,
                            strokeWidth: 2.5,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Uploading shop image...',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (!widget.isUploading && widget.enabled)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: AppColors.error,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: () {
                          setState(() => _localError = null);
                          widget.onImageRemoved();
                        },
                        customBorder: const CircleBorder(),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            )
          else
            InkWell(
              onTap: widget.enabled && !widget.isUploading
                  ? _pickFromGallery
                  : null,
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: AppConstants.paddingLg,
                  horizontal: AppConstants.paddingMd,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppColors.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: AppConstants.paddingSm + 2),
                    Text(
                      'Upload Shop Photo',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tap to select a storefront or logo image',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          if (_hasImage) ...[
            const SizedBox(height: AppConstants.paddingSm + 2),
            OutlinedButton.icon(
              onPressed: widget.enabled && !widget.isUploading
                  ? _pickFromGallery
                  : null,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
              ),
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: Text(
                widget.isUploading ? 'Uploading...' : 'Replace Image',
              ),
            ),
          ] else ...[
            const SizedBox(height: AppConstants.paddingSm + 2),
            ElevatedButton.icon(
              onPressed: widget.enabled && !widget.isUploading
                  ? _pickFromGallery
                  : null,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
              ),
              icon: const Icon(Icons.image_outlined, size: 18),
              label: const Text('Choose Image'),
            ),
          ],
          if (_localError != null) ...[
            const SizedBox(height: AppConstants.paddingSm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 16,
                  color: AppColors.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _localError!,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ImageErrorBox extends StatelessWidget {
  const _ImageErrorBox();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            color: AppColors.textMuted,
            size: 32,
          ),
          SizedBox(height: 4),
          Text(
            'Unable to load image',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
