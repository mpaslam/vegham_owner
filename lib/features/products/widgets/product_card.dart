import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../models/product.dart';

/// Card displaying a shop product with availability toggle, edit, and delete actions.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.canManageProducts,
    required this.isBusy,
    required this.onEdit,
    required this.onDelete,
    required this.onAvailabilityChanged,
  });

  final Product product;
  final bool canManageProducts;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onAvailabilityChanged;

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
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProductImage(imageUrl: product.image),
              const SizedBox(width: AppConstants.paddingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppConstants.paddingSm),
                        _AvailabilityBadge(isAvailable: product.isAvailable),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.category,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppConstants.paddingSm),
                    Wrap(
                      spacing: AppConstants.paddingSm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (product.hasOffer) ...[
                          Text(
                            '₹${_formatPrice(product.offerPrice!)}',
                            style: textTheme.titleMedium?.copyWith(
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
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        Text(
                          '• ${product.unit} • Qty: ${product.quantity}',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingSm),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: AppConstants.paddingXs),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Switch.adaptive(
                      value: product.isAvailable,
                      activeTrackColor: AppColors.primary,
                      onChanged: (!canManageProducts || isBusy)
                          ? null
                          : onAvailabilityChanged,
                    ),
                    const SizedBox(width: AppConstants.paddingXs),
                    Flexible(
                      child: Text(
                        product.isAvailable ? 'In Stock' : 'Out of Stock',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              if (isBusy)
                const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingSm,
                  ),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                )
              else ...[
                IconButton(
                  tooltip: 'Edit product',
                  onPressed: canManageProducts ? onEdit : null,
                  icon: Icon(
                    Icons.edit_outlined,
                    color: canManageProducts
                        ? AppColors.secondary
                        : AppColors.textMuted,
                    size: 20,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete product',
                  onPressed: canManageProducts ? onDelete : null,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: canManageProducts
                        ? AppColors.error
                        : AppColors.textMuted,
                    size: 20,
                  ),
                ),
              ],
            ],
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

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ApiConstants.resolveImageUrl(imageUrl);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      child: Container(
        width: 68,
        height: 68,
        color: AppColors.surfaceVariant,
        child: resolvedUrl.isNotEmpty
            ? Image.network(
                resolvedUrl,
                fit: BoxFit.cover,
                loadingBuilder: (_, child, loadingProgress) {
                  if (loadingProgress == null) {
                    return child;
                  }
                  return const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                },
                errorBuilder: (_, _, _) => const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.textMuted,
                  size: 28,
                ),
              )
            : const Icon(
                Icons.shopping_bag_outlined,
                color: AppColors.textMuted,
                size: 28,
              ),
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  const _AvailabilityBadge({required this.isAvailable});

  final bool isAvailable;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingSm + 2,
        vertical: AppConstants.paddingXs,
      ),
      decoration: BoxDecoration(
        color: isAvailable ? AppColors.primarySoft : AppColors.errorSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isAvailable ? 'Available' : 'Unavailable',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: isAvailable ? AppColors.success : AppColors.error,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
