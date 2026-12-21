import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../models/dashboard_product.dart';

/// Displays the latest five products returned by `/api/products/my-products`.
class RecentProductsSection extends StatelessWidget {
  const RecentProductsSection({super.key, required this.products});

  final List<DashboardProduct> products;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (products.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppConstants.paddingLg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 28,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: AppConstants.paddingSm + 4),
            Text(
              'No products yet',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppConstants.paddingXs),
            Text(
              'Products added to your store will appear here.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < products.length; i++) ...[
          _RecentProductTile(product: products[i]),
          if (i < products.length - 1)
            const SizedBox(height: AppConstants.paddingSm),
        ],
      ],
    );
  }
}

class _RecentProductTile extends StatelessWidget {
  const _RecentProductTile({required this.product});

  final DashboardProduct product;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _ProductThumbnail(imageUrl: product.image),
          const SizedBox(width: AppConstants.paddingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppConstants.paddingXs),
                Wrap(
                  spacing: AppConstants.paddingSm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (product.hasOffer) ...[
                      Text(
                        '₹${_formatPrice(product.offerPrice!)}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '₹${_formatPrice(product.sellingPrice)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ] else
                      Text(
                        '₹${_formatPrice(product.sellingPrice)}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppConstants.paddingSm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.paddingSm + 2,
              vertical: AppConstants.paddingXs + 1,
            ),
            decoration: BoxDecoration(
              color: product.isAvailable
                  ? AppColors.primarySoft
                  : AppColors.errorSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              product.isAvailable ? 'Available' : 'Unavailable',
              style: textTheme.labelSmall?.copyWith(
                color: product.isAvailable
                    ? AppColors.success
                    : AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatPrice(double price) {
    if (price == price.truncateToDouble()) {
      return price.toInt().toString();
    }
    return price.toStringAsFixed(2);
  }
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ApiConstants.resolveImageUrl(imageUrl);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      child: Container(
        width: 52,
        height: 52,
        color: AppColors.surfaceVariant,
        child: resolvedUrl.isNotEmpty
            ? Image.network(
                resolvedUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.textMuted,
                ),
              )
            : const Icon(
                Icons.shopping_bag_outlined,
                color: AppColors.textMuted,
              ),
      ),
    );
  }
}
