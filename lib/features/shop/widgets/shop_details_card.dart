import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../models/business_hours_model.dart';
import '../models/shop_model.dart';

/// Read-only card displaying complete details of the owner's registered shop.
class ShopDetailsCard extends StatelessWidget {
  const ShopDetailsCard({super.key, required this.shop});

  final ShopModel shop;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final resolvedImageUrl = ApiConstants.resolveImageUrl(shop.shopImage);
    final hasImage = resolvedImageUrl.isNotEmpty;

    return Container(
      width: double.infinity,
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppConstants.radiusLg),
            ),
            child: Container(
              height: 170,
              color: AppColors.primarySoft,
              child: hasImage
                  ? Image.network(
                      resolvedImageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return const ShimmerImagePlaceholder();
                      },
                      errorBuilder: (_, _, _) => const _ShopImagePlaceholder(),
                    )
                  : const _ShopImagePlaceholder(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppConstants.paddingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shop.shopName,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  shop.category,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppConstants.paddingMd),
                Wrap(
                  spacing: AppConstants.paddingSm,
                  runSpacing: AppConstants.paddingSm,
                  children: [
                    _StatusChip(
                      label: _statusLabel(shop.status),
                      color: _statusColor(shop.status),
                      backgroundColor: _statusBgColor(shop.status),
                      icon: _statusIcon(shop.status),
                    ),
                    _StatusChip(
                      label: shop.isActive ? 'Active' : 'Inactive',
                      color: shop.isActive
                          ? AppColors.success
                          : AppColors.warning,
                      backgroundColor: shop.isActive
                          ? AppColors.primarySoft
                          : AppColors.warning.withValues(alpha: 0.14),
                      icon: shop.isActive
                          ? Icons.check_circle_outline_rounded
                          : Icons.pause_circle_outline_rounded,
                    ),
                  ],
                ),
                if (shop.isRejected &&
                    shop.rejectionReason.trim().isNotEmpty) ...[
                  const SizedBox(height: AppConstants.paddingMd),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppConstants.paddingMd),
                    decoration: BoxDecoration(
                      color: AppColors.errorSoft,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.3),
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
                const SizedBox(height: AppConstants.paddingMd),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: AppConstants.paddingMd),
                _DetailRow(label: 'Owner Name', value: shop.ownerName),
                _DetailRow(label: 'Phone', value: shop.phone),
                _DetailRow(
                  label: 'Email',
                  value: shop.email.isNotEmpty ? shop.email : '-',
                ),
                _DetailRow(label: 'Category', value: shop.category),
                _DetailRow(label: 'Full Address', value: shop.address),
                _DetailRow(label: 'Delivery Zone', value: shop.deliveryZone),
                if (shop.businessHours != null) ...[
                  const SizedBox(height: AppConstants.paddingMd),
                  const Divider(height: 1, color: AppColors.divider),
                  const SizedBox(height: AppConstants.paddingMd),
                  _BusinessHoursSummary(businessHours: shop.businessHours!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Pending';
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppColors.success;
      case 'rejected':
        return AppColors.error;
      default:
        return AppColors.warning;
    }
  }

  Color _statusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppColors.primarySoft;
      case 'rejected':
        return AppColors.errorSoft;
      default:
        return AppColors.warning.withValues(alpha: 0.14);
    }
  }

  IconData _statusIcon(String status) {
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

class _ShopImagePlaceholder extends StatelessWidget {
  const _ShopImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.storefront_rounded,
        size: 52,
        color: AppColors.primary,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppConstants.paddingXs + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppConstants.paddingSm),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : '-',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _BusinessHoursSummary extends StatelessWidget {
  const _BusinessHoursSummary({required this.businessHours});

  final BusinessHoursModel businessHours;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final todayKey = businessHours.todayKey();
    final todaySchedule = businessHours.todaySchedule();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.schedule_rounded,
              size: 16,
              color: AppColors.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Business Hours',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: todaySchedule.isOpen
                    ? AppColors.primarySoft
                    : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Today: ${todaySchedule.displayRange}',
                style: textTheme.labelSmall?.copyWith(
                  color: todaySchedule.isOpen
                      ? AppColors.primary
                      : AppColors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.paddingSm + 2),
        for (final dayKey in kBusinessWeekDays) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 112,
                  child: Text(
                    kBusinessWeekDayLabels[dayKey]!,
                    style: textTheme.bodySmall?.copyWith(
                      color: dayKey == todayKey
                          ? AppColors.primary
                          : AppColors.textMuted,
                      fontWeight: dayKey == todayKey
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.paddingSm),
                Expanded(
                  child: Text(
                    businessHours[dayKey].displayRange,
                    style: textTheme.bodySmall?.copyWith(
                      color: businessHours[dayKey].isOpen
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                      fontWeight: dayKey == todayKey
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
