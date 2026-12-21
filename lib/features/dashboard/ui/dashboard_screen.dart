import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/error_widget.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/dashboard_bloc.dart';
import '../models/dashboard_data.dart';
import '../models/owner_shop.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/dashboard_shimmer.dart';
import '../widgets/dashboard_stats_grid.dart';
import '../widgets/quick_actions_grid.dart';
import '../widgets/recent_products_section.dart';
import '../widgets/shop_status_card.dart';

/// Shop Owner Dashboard connected to [DashboardBloc] and backend APIs.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    final bloc = context.read<DashboardBloc>();
    if (bloc.state is DashboardInitial) {
      bloc.add(const DashboardLoadRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return const _DashboardView();
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  Future<void> _onRefresh(BuildContext context) async {
    final bloc = context.read<DashboardBloc>();
    bloc.add(const DashboardRefreshRequested());
    await bloc.stream.firstWhere(
      (state) =>
          (state is DashboardLoaded && !state.isRefreshing) ||
          state is DashboardFailure,
    );
  }

  void _showShopDetailsSheet(BuildContext context, OwnerShop shop) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.radiusXl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.paddingLg),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Shop Details',
                        style: Theme.of(sheetContext).textTheme.titleLarge,
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.paddingMd),
                  _ShopDetailsList(shop: shop),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final authOwnerName = authState is AuthAuthenticated
        ? authState.user.name
        : '';

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                color: AppColors.secondary,
                size: 18,
              ),
            ),
            const SizedBox(width: AppConstants.paddingSm),
            const Flexible(
              child: Text(
                AppConstants.appName,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<DashboardBloc, DashboardState>(
          listener: (context, state) {
            if (state is DashboardLoaded && state.data.shop == null) {
              context.go(AppRoutes.shopRegistration);
            } else if (state is DashboardFailure && state.isUnauthorized) {
              context.read<AuthBloc>().add(const AuthLogoutRequested());
            }
          },
          builder: (context, state) {
            if (state is DashboardInitial || state is DashboardLoading) {
              return const DashboardShimmer();
            }

            if (state is DashboardFailure) {
              return AppErrorWidget(
                title: 'Unable to load dashboard',
                message: state.message,
                onRetry: () => context.read<DashboardBloc>().add(
                  const DashboardRefreshRequested(),
                ),
              );
            }

            if (state is DashboardLoaded) {
              final data = state.data;
              final shop = data.shop;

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
                          'No shop registered yet',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        Text(
                          'Register your shop to start managing products.',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppConstants.paddingLg),
                        AppButton(
                          label: 'Register Shop',
                          onPressed: () =>
                              context.go(AppRoutes.shopRegistration),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final effectiveOwnerName = authOwnerName.trim().isNotEmpty
                  ? authOwnerName
                  : shop.ownerName;

              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => _onRefresh(context),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppConstants.paddingMd),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 920),
                      child: _buildShopContent(
                        context: context,
                        data: data,
                        shop: shop,
                        ownerName: effectiveOwnerName,
                      ),
                    ),
                  ),
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildShopContent({
    required BuildContext context,
    required DashboardData data,
    required OwnerShop shop,
    required String ownerName,
  }) {
    final textTheme = Theme.of(context).textTheme;

    if (shop.isPending) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardHeader(
            ownerName: ownerName,
            shopName: shop.shopName,
            onProfileTap: () => context.push(AppRoutes.profile),
            onLogoutTap: () =>
                context.read<AuthBloc>().add(const AuthLogoutRequested()),
          ),
          const SizedBox(height: AppConstants.paddingMd),
          ShopStatusCard(shop: shop),
          const SizedBox(height: AppConstants.paddingMd),
          _NoticeCard(
            icon: Icons.hourglass_top_rounded,
            iconColor: AppColors.warning,
            backgroundColor: AppColors.warning.withValues(alpha: 0.12),
            title: 'Approval Pending',
            message:
                'Your shop registration is currently under admin review. Product management will unlock once your shop is approved.',
            actionLabel: 'View Shop Details',
            onAction: () => _showShopDetailsSheet(context, shop),
          ),
        ],
      );
    }

    if (shop.isRejected) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardHeader(
            ownerName: ownerName,
            shopName: shop.shopName,
            onProfileTap: () => context.push(AppRoutes.profile),
            onLogoutTap: () =>
                context.read<AuthBloc>().add(const AuthLogoutRequested()),
          ),
          const SizedBox(height: AppConstants.paddingMd),
          ShopStatusCard(shop: shop),
          const SizedBox(height: AppConstants.paddingMd),
          _NoticeCard(
            icon: Icons.cancel_outlined,
            iconColor: AppColors.error,
            backgroundColor: AppColors.errorSoft,
            title: 'Shop Registration Rejected',
            message: shop.rejectionReason.trim().isNotEmpty
                ? 'Please review the rejection reason above and your submitted shop details below.'
                : 'Your shop registration was rejected by the admin. Product management is unavailable.',
          ),
          const SizedBox(height: AppConstants.paddingMd),
          Text('Shop Details', style: textTheme.titleMedium),
          const SizedBox(height: AppConstants.paddingSm),
          Container(
            padding: const EdgeInsets.all(AppConstants.paddingMd),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              border: Border.all(color: AppColors.border),
            ),
            child: _ShopDetailsList(shop: shop),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardHeader(
          ownerName: ownerName,
          shopName: shop.shopName,
          onProfileTap: () => context.push(AppRoutes.profile),
          onLogoutTap: () =>
              context.read<AuthBloc>().add(const AuthLogoutRequested()),
        ),
        const SizedBox(height: AppConstants.paddingMd),
        ShopStatusCard(shop: shop),
        if (!shop.isActive) ...[
          const SizedBox(height: AppConstants.paddingMd),
          _NoticeCard(
            icon: Icons.pause_circle_outline_rounded,
            iconColor: AppColors.warning,
            backgroundColor: AppColors.warning.withValues(alpha: 0.12),
            title: 'Shop Currently Inactive',
            message:
                'Your shop is approved but currently inactive. Product management actions are disabled until your shop is active.',
          ),
        ],
        const SizedBox(height: AppConstants.paddingLg),
        const _SectionHeader(
          title: 'Product Overview',
          icon: Icons.analytics_outlined,
        ),
        const SizedBox(height: AppConstants.paddingSm),
        DashboardStatsGrid(
          totalProducts: data.totalProducts,
          availableProducts: data.availableProducts,
          unavailableProducts: data.unavailableProducts,
        ),
        const SizedBox(height: AppConstants.paddingLg),
        const _SectionHeader(
          title: 'Quick Actions',
          icon: Icons.grid_view_rounded,
        ),
        const SizedBox(height: AppConstants.paddingSm),
        QuickActionsGrid(
          canManageProducts: shop.canManageProducts,
          onManageProductsTap: () => context.push(AppRoutes.products),
          onAddProductTap: () => context.push(AppRoutes.addProduct),
          onShopDetailsTap: () => context.push(AppRoutes.shopDetails),
          onProfileTap: () => context.push(AppRoutes.profile),
        ),
        const SizedBox(height: AppConstants.paddingLg),
        _SectionHeader(
          title: 'Recent Products',
          icon: Icons.shopping_bag_outlined,
          actionLabel: shop.canManageProducts ? 'View All' : null,
          onActionTap: shop.canManageProducts
              ? () => context.push(AppRoutes.products)
              : null,
        ),
        const SizedBox(height: AppConstants.paddingSm),
        if (data.productsError != null)
          _NoticeCard(
            icon: Icons.warning_amber_rounded,
            iconColor: AppColors.warning,
            backgroundColor: AppColors.warning.withValues(alpha: 0.14),
            title: 'Could not load products',
            message: data.productsError!,
            actionLabel: 'Retry',
            onAction: () => context.read<DashboardBloc>().add(
              const DashboardRefreshRequested(),
            ),
          )
        else
          RecentProductsSection(products: data.recentProducts),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.icon,
    this.actionLabel,
    this.onActionTap,
  });

  final String title;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.secondary),
        const SizedBox(width: AppConstants.paddingSm),
        Expanded(
          child: Text(
            title,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          TextButton(
            onPressed: onActionTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingSm,
              ),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel!,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingLg),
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
        children: [
          Container(
            padding: const EdgeInsets.all(AppConstants.paddingMd),
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: iconColor),
          ),
          const SizedBox(height: AppConstants.paddingMd),
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppConstants.paddingSm),
          Text(
            message,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppConstants.paddingMd),
            AppButton(
              label: actionLabel!,
              isOutlined: true,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

class _ShopDetailsList extends StatelessWidget {
  const _ShopDetailsList({required this.shop});

  final OwnerShop shop;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _DetailRow(label: 'Shop Name', value: shop.shopName),
        _DetailRow(label: 'Owner Name', value: shop.ownerName),
        _DetailRow(label: 'Category', value: shop.category),
        _DetailRow(label: 'Phone', value: shop.phone),
        if (shop.email.isNotEmpty)
          _DetailRow(label: 'Email', value: shop.email),
        _DetailRow(label: 'Address', value: shop.address),
        _DetailRow(label: 'Delivery Zone', value: shop.deliveryZone),
        _DetailRow(label: 'Approval Status', value: shop.status.toUpperCase()),
        _DetailRow(
          label: 'Active Status',
          value: shop.isActive ? 'Active' : 'Inactive',
        ),
        if (shop.rejectionReason.trim().isNotEmpty)
          _DetailRow(label: 'Rejection Reason', value: shop.rejectionReason),
      ],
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
            width: 120,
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
