import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../models/owner_shop.dart';

/// Displays the shop's name, category, approval status, active state, and rejection reason.
class ShopStatusCard extends StatelessWidget {
  const ShopStatusCard({super.key, required this.shop});

  final OwnerShop shop;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ShopThumbnail(imageUrl: shop.shopImage),
              const SizedBox(width: AppConstants.paddingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop.shopName,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      shop.category,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingMd),
          Wrap(
            spacing: AppConstants.paddingSm,
            runSpacing: AppConstants.paddingSm,
            children: [
              _StatusBadge(
                label: _approvalLabel(shop.status),
                color: _approvalColor(shop.status),
                backgroundColor: _approvalBgColor(shop.status),
                icon: _approvalIcon(shop.status),
              ),
              _StatusBadge(
                label: shop.isActive ? 'Active' : 'Inactive',
                color: shop.isActive ? AppColors.success : AppColors.warning,
                backgroundColor: shop.isActive
                    ? AppColors.primarySoft
                    : AppColors.warning.withValues(alpha: 0.14),
                icon: shop.isActive
                    ? Icons.check_circle_outline_rounded
                    : Icons.pause_circle_outline_rounded,
              ),
            ],
          ),
          if (shop.businessHours != null) ...[
            const SizedBox(height: AppConstants.paddingSm),
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Today: ${shop.businessHours!.todaySchedule().displayRange}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          if (!shop.isActive) ...[
            const SizedBox(height: AppConstants.paddingSm),
            Text(
              'This shop has been disabled by admin.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (shop.isPending) ...[
            const SizedBox(height: AppConstants.paddingSm),
            Text(
              'Awaiting admin approval.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (shop.isApproved) ...[
            // Text(
            //   'Shop is approved.',
            //   style: textTheme.bodySmall?.copyWith(
            //     color: AppColors.success,
            //     fontWeight: FontWeight.w600,
            //   ),
            // ),
          ],
          if (shop.isRejected && shop.rejectionReason.trim().isNotEmpty) ...[
            const SizedBox(height: AppConstants.paddingMd),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              decoration: BoxDecoration(
                color: AppColors.errorSoft,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rejection Reason',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppConstants.paddingXs),
                  Text(
                    shop.rejectionReason,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _approvalLabel(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Pending';
    }
  }

  Color _approvalColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppColors.success;
      case 'rejected':
        return AppColors.error;
      default:
        return AppColors.warning;
    }
  }

  Color _approvalBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppColors.primarySoft;
      case 'rejected':
        return AppColors.errorSoft;
      default:
        return AppColors.warning.withValues(alpha: 0.14);
    }
  }

  IconData _approvalIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Icons.verified_outlined;
      case 'rejected':
        return Icons.cancel_outlined;
      default:
        return Icons.hourglass_top_rounded;
    }
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.color,
    required this.backgroundColor,
    required this.icon,
  });

  final String label;
  final Color color;
  final Color backgroundColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingSm + 4,
        vertical: AppConstants.paddingXs + 2,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopThumbnail extends StatelessWidget {
  const _ShopThumbnail({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConstants.resolveImageUrl(imageUrl);

    if (resolved.isEmpty) {
      return Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        ),
        child: const Icon(
          Icons.storefront_rounded,
          color: AppColors.primary,
          size: 22,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      child: Container(
        width: 46,
        height: 46,
        color: AppColors.primarySoft,
        child: Image.network(
          resolved,
          fit: BoxFit.cover,
          loadingBuilder: (_, child, progress) {
            if (progress == null) return child;
            return const ShimmerImagePlaceholder(radius: AppConstants.radiusMd);
          },
          errorBuilder: (_, _, _) => const Icon(
            Icons.storefront_rounded,
            color: AppColors.primary,
            size: 22,
          ),
        ),
      ),
    );
  }
}
