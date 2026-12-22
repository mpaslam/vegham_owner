import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

/// Quick action navigation cards for the Owner Dashboard.
class QuickActionsGrid extends StatelessWidget {
  const QuickActionsGrid({
    super.key,
    required this.canManageProducts,
    required this.onManageProductsTap,
    required this.onAddProductTap,
    required this.onShopDetailsTap,
    required this.onProfileTap,
  });

  final bool canManageProducts;
  final VoidCallback onManageProductsTap;
  final VoidCallback onAddProductTap;
  final VoidCallback onShopDetailsTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 560 ? 4 : 2;
        final itemWidth =
            (constraints.maxWidth -
                AppConstants.paddingSm * (crossAxisCount - 1)) /
            crossAxisCount;

        final actions = [
          _QuickActionCard(
            width: itemWidth,
            icon: Icons.inventory_2_outlined,
            title: 'Manage Products',
            subtitle: canManageProducts
                ? 'View catalog'
                : 'Requires active shop',
            enabled: canManageProducts,
            onTap: canManageProducts ? onManageProductsTap : null,
          ),
          _QuickActionCard(
            width: itemWidth,
            icon: Icons.add_box_outlined,
            title: 'Add Product',
            subtitle: canManageProducts
                ? 'New listing'
                : 'Requires active shop',
            enabled: canManageProducts,
            onTap: canManageProducts ? onAddProductTap : null,
          ),
          _QuickActionCard(
            width: itemWidth,
            icon: Icons.store_mall_directory_outlined,
            title: 'Shop Details',
            subtitle: 'View store info',
            enabled: true,
            onTap: onShopDetailsTap,
          ),
          _QuickActionCard(
            width: itemWidth,
            icon: Icons.person_outline_rounded,
            title: 'Profile',
            subtitle: 'Account & session',
            enabled: true,
            onTap: onProfileTap,
          ),
        ];

        return Wrap(
          spacing: AppConstants.paddingSm,
          runSpacing: AppConstants.paddingSm,
          children: actions,
        );
      },
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.width,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: width,
      child: Material(
        color: enabled ? AppColors.surface : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          child: Container(
            padding: const EdgeInsets.all(AppConstants.paddingMd),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              border: Border.all(
                color: enabled ? AppColors.border : AppColors.divider,
              ),
              boxShadow: enabled
                  ? const [
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: enabled
                            ? AppColors.primarySoft
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusSm,
                        ),
                      ),
                      child: Icon(
                        icon,
                        size: 20,
                        color: enabled
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                    ),
                    if (!enabled)
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: AppColors.textMuted,
                      )
                    else
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                        color: AppColors.textMuted,
                      ),
                  ],
                ),
                const SizedBox(height: AppConstants.paddingSm + 2),
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: enabled
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: enabled
                        ? AppColors.textSecondary
                        : AppColors.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
