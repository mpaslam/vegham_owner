import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

/// Availability filter options for the product list.
enum AvailabilityFilter { all, available, unavailable }

/// Search and filter bar for the owner's product catalog.
class ProductSearchFilterBar extends StatelessWidget {
  const ProductSearchFilterBar({
    super.key,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.availabilityFilter,
    required this.onAvailabilityFilterChanged,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final AvailabilityFilter availabilityFilter;
  final ValueChanged<AvailabilityFilter> onAvailabilityFilterChanged;
  final List<String> categories;
  final String? selectedCategory;
  final ValueChanged<String?> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Search products by name...',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
            suffixIcon: searchQuery.isNotEmpty
                ? IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      searchController.clear();
                      onSearchChanged('');
                    },
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textMuted,
                      size: 18,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: AppConstants.paddingSm + 2),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipItem(
                label: 'All',
                selected: availabilityFilter == AvailabilityFilter.all,
                onSelected: () =>
                    onAvailabilityFilterChanged(AvailabilityFilter.all),
              ),
              const SizedBox(width: AppConstants.paddingSm),
              _FilterChipItem(
                label: 'Available',
                selected: availabilityFilter == AvailabilityFilter.available,
                onSelected: () =>
                    onAvailabilityFilterChanged(AvailabilityFilter.available),
              ),
              const SizedBox(width: AppConstants.paddingSm),
              _FilterChipItem(
                label: 'Unavailable',
                selected: availabilityFilter == AvailabilityFilter.unavailable,
                onSelected: () =>
                    onAvailabilityFilterChanged(AvailabilityFilter.unavailable),
              ),
            ],
          ),
        ),
        if (categories.isNotEmpty) ...[
          const SizedBox(height: AppConstants.paddingSm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChipItem(
                  label: 'All Categories',
                  selected: selectedCategory == null,
                  onSelected: () => onCategorySelected(null),
                ),
                for (final category in categories) ...[
                  const SizedBox(width: AppConstants.paddingSm),
                  _FilterChipItem(
                    label: category,
                    selected: selectedCategory == category,
                    onSelected: () => onCategorySelected(
                      selectedCategory == category ? null : category,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.primarySoft,
      backgroundColor: AppColors.surface,
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: selected ? AppColors.secondary : AppColors.textSecondary,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      showCheckmark: false,
    );
  }
}
