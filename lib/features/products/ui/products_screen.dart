import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../dashboard/bloc/dashboard_bloc.dart';
import '../../dashboard/models/owner_shop.dart';
import '../bloc/products_bloc.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';
import '../widgets/product_search_filter_bar.dart';

/// Product catalog management screen for the authenticated shop owner.
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  AvailabilityFilter _availabilityFilter = AvailabilityFilter.all;
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<ProductsBloc>();
    if (bloc.state is ProductsInitial) {
      bloc.add(const ProductsLoadRequested());
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final bloc = context.read<ProductsBloc>();
    bloc.add(const ProductsRefreshRequested());
    await bloc.stream.firstWhere(
      (state) =>
          (state is ProductsLoaded && !state.isRefreshing) ||
          state is ProductsFailure ||
          state is ProductsActionSuccess,
    );
  }

  Future<void> _confirmDelete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text(
          'Are you sure you want to delete "${product.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<ProductsBloc>().add(
        ProductDeleteRequested(productId: product.id),
      );
    }
  }

  List<Product> _filterProducts(List<Product> products) {
    final query = _searchQuery.trim().toLowerCase();

    return products.where((product) {
      if (query.isNotEmpty && !product.name.toLowerCase().contains(query)) {
        return false;
      }

      if (_availabilityFilter == AvailabilityFilter.available &&
          !product.isAvailable) {
        return false;
      }
      if (_availabilityFilter == AvailabilityFilter.unavailable &&
          product.isAvailable) {
        return false;
      }

      if (_selectedCategory != null &&
          product.category.toLowerCase() != _selectedCategory!.toLowerCase()) {
        return false;
      }

      return true;
    }).toList();
  }

  List<String> _extractCategories(List<Product> products) {
    final categories =
        products
            .map((p) => p.category.trim())
            .where((c) => c.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return categories;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProductsBloc, ProductsState>(
      listener: (context, state) {
        if (state is ProductsActionSuccess) {
          context.read<DashboardBloc>().add(const DashboardRefreshRequested());
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
              ),
            );
        } else if (state is ProductsFailure && state.products != null) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
      },
      builder: (context, state) {
        final canManage = switch (state) {
          ProductsLoaded(:final canManageProducts) => canManageProducts,
          ProductsActionSuccess(:final canManageProducts) => canManageProducts,
          ProductsFailure(:final canManageProducts) => canManageProducts,
          _ => false,
        };

        return Scaffold(
          appBar: AppBar(
            title: const Text('My Products'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: state is ProductsLoading
                    ? null
                    : () => context.read<ProductsBloc>().add(
                        const ProductsRefreshRequested(),
                      ),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          floatingActionButton: canManage
              ? FloatingActionButton.extended(
                  onPressed: () => context.push(AppRoutes.addProduct),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Product'),
                )
              : null,
          body: SafeArea(child: _buildBody(context, state)),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ProductsState state) {
    if (state is ProductsInitial || state is ProductsLoading) {
      return const LoadingWidget(message: 'Loading your products...');
    }

    if (state is ProductsFailure && state.products == null) {
      return AppErrorWidget(
        title: 'Unable to load products',
        message: state.message,
        onRetry: () =>
            context.read<ProductsBloc>().add(const ProductsRefreshRequested()),
      );
    }

    final products = switch (state) {
      ProductsLoaded(:final products) => products,
      ProductsActionSuccess(:final products) => products,
      ProductsFailure(:final products) => products ?? const <Product>[],
      _ => const <Product>[],
    };

    final shop = switch (state) {
      ProductsLoaded(:final shop) => shop,
      ProductsActionSuccess(:final shop) => shop,
      ProductsFailure(:final shop) => shop,
      _ => null,
    };

    final busyProductId = state is ProductsLoaded ? state.busyProductId : null;

    if (shop == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.storefront_outlined,
                size: 48,
                color: AppColors.primary,
              ),
              const SizedBox(height: AppConstants.paddingMd),
              Text(
                'No shop registered',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppConstants.paddingSm),
              Text(
                'Register your shop before managing products.',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppConstants.paddingLg),
              AppButton(
                label: 'Register Shop',
                onPressed: () => context.go(AppRoutes.shopRegistration),
              ),
            ],
          ),
        ),
      );
    }

    final canManage = shop.canManageProducts;
    final categories = _extractCategories(products);
    if (_selectedCategory != null && !categories.contains(_selectedCategory)) {
      _selectedCategory = null;
    }
    final filteredProducts = _filterProducts(products);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppConstants.paddingMd,
          AppConstants.paddingMd,
          AppConstants.paddingMd,
          96,
        ),
        children: [
          if (!canManage) ...[
            _ShopRestrictionBanner(shop: shop),
            const SizedBox(height: AppConstants.paddingMd),
          ],
          if (products.isNotEmpty) ...[
            ProductSearchFilterBar(
              searchController: _searchController,
              searchQuery: _searchQuery,
              onSearchChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              availabilityFilter: _availabilityFilter,
              onAvailabilityFilterChanged: (filter) {
                setState(() {
                  _availabilityFilter = filter;
                });
              },
              categories: categories,
              selectedCategory: _selectedCategory,
              onCategorySelected: (category) {
                setState(() {
                  _selectedCategory = category;
                });
              },
            ),
            const SizedBox(height: AppConstants.paddingMd),
          ],
          if (products.isEmpty)
            _EmptyCatalogCard(
              canManage: canManage,
              onAddTap: () => context.push(AppRoutes.addProduct),
            )
          else if (filteredProducts.isEmpty)
            _EmptyFilterCard(
              onReset: () {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                  _availabilityFilter = AvailabilityFilter.all;
                  _selectedCategory = null;
                });
              },
            )
          else
            for (var i = 0; i < filteredProducts.length; i++) ...[
              ProductCard(
                product: filteredProducts[i],
                canManageProducts: canManage,
                isBusy: busyProductId == filteredProducts[i].id,
                onEdit: () => context.push(
                  AppRoutes.editProduct(filteredProducts[i].id),
                  extra: filteredProducts[i],
                ),
                onDelete: () => _confirmDelete(filteredProducts[i]),
                onAvailabilityChanged: (value) {
                  context.read<ProductsBloc>().add(
                    ProductAvailabilityUpdateRequested(
                      productId: filteredProducts[i].id,
                      isAvailable: value,
                    ),
                  );
                },
              ),
              if (i < filteredProducts.length - 1)
                const SizedBox(height: AppConstants.paddingSm),
            ],
        ],
      ),
    );
  }
}

class _ShopRestrictionBanner extends StatelessWidget {
  const _ShopRestrictionBanner({required this.shop});

  final OwnerShop shop;

  @override
  Widget build(BuildContext context) {
    final String message;
    if (shop.isPending) {
      message =
          'Your shop is pending admin approval. Product management is disabled until approved.';
    } else if (shop.isRejected) {
      message =
          'Your shop registration was rejected. Product management is unavailable.';
    } else {
      message =
          'Your shop is currently inactive. Product management is disabled until activated.';
    }

    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            color: AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: AppConstants.paddingSm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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

class _EmptyCatalogCard extends StatelessWidget {
  const _EmptyCatalogCard({required this.canManage, required this.onAddTap});

  final bool canManage;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingXl),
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
              size: 36,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingMd),
          Text(
            'No products in your shop',
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppConstants.paddingSm),
          Text(
            canManage
                ? 'Add your first product to start selling on VEGHAM DELIVERY.'
                : 'Products will appear here once your shop is approved and active.',
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (canManage) ...[
            const SizedBox(height: AppConstants.paddingLg),
            AppButton(
              label: 'Add First Product',
              icon: Icons.add_rounded,
              onPressed: onAddTap,
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyFilterCard extends StatelessWidget {
  const _EmptyFilterCard({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingLg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 36,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: AppConstants.paddingSm),
          Text(
            'No matching products',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppConstants.paddingXs),
          Text(
            'Try adjusting your search or filter criteria.',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppConstants.paddingMd),
          AppButton(
            label: 'Clear Filters',
            isOutlined: true,
            onPressed: onReset,
          ),
        ],
      ),
    );
  }
}
