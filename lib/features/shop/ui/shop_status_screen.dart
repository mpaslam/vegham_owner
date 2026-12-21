import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/shop_bloc.dart';
import '../models/shop_model.dart';
import '../widgets/shop_status_card.dart';

/// Displays the owner's registered shop approval and active status.
class ShopStatusScreen extends StatefulWidget {
  const ShopStatusScreen({super.key});

  @override
  State<ShopStatusScreen> createState() => _ShopStatusScreenState();
}

class _ShopStatusScreenState extends State<ShopStatusScreen> {
  @override
  void initState() {
    super.initState();
    final bloc = context.read<ShopBloc>();
    if (bloc.state is ShopInitial) {
      bloc.add(const ShopLoadRequested());
    }
  }

  Future<void> _onRefresh() async {
    final bloc = context.read<ShopBloc>();
    bloc.add(const ShopLoadRequested(forceRefresh: true));
    await bloc.stream.firstWhere(
      (state) => state is ShopLoaded || state is ShopFailure,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Shop Status'),
        actions: [
          IconButton(
            tooltip: 'Refresh status',
            onPressed: () => context.read<ShopBloc>().add(
              const ShopLoadRequested(forceRefresh: true),
            ),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<ShopBloc, ShopState>(
          listener: (context, state) {
            if (state is ShopLoaded && state.shop == null) {
              context.go(AppRoutes.shopRegistration);
            } else if (state is ShopFailure && state.isUnauthorized) {
              context.read<AuthBloc>().add(const AuthLogoutRequested());
            }
          },
          builder: (context, state) {
            if (state is ShopInitial || state is ShopLoading) {
              return const LoadingWidget(message: 'Checking shop status...');
            }

            if (state is ShopFailure) {
              return AppErrorWidget(
                title: 'Unable to load shop status',
                message: state.message,
                onRetry: () => context.read<ShopBloc>().add(
                  const ShopLoadRequested(forceRefresh: true),
                ),
              );
            }

            final ShopModel? shop = switch (state) {
              ShopLoaded(:final shop) => shop,
              ShopRegistrationSuccess(:final shop) => shop,
              _ => null,
            };

            if (shop == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.paddingLg),
                  child: AppButton(
                    label: 'Register Shop',
                    onPressed: () => context.go(AppRoutes.shopRegistration),
                  ),
                ),
              );
            }

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _onRefresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppConstants.paddingMd),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _StatusBanner(shop: shop),
                        const SizedBox(height: AppConstants.paddingMd),
                        ShopStatusCard(shop: shop),
                        const SizedBox(height: AppConstants.paddingLg),
                        if (shop.canManageProducts)
                          AppButton(
                            label: 'Go to Dashboard',
                            icon: Icons.dashboard_outlined,
                            onPressed: () => context.go(AppRoutes.dashboard),
                          )
                        else
                          AppButton(
                            label: 'Refresh Status',
                            icon: Icons.refresh_rounded,
                            isOutlined: true,
                            onPressed: () => context.read<ShopBloc>().add(
                              const ShopLoadRequested(forceRefresh: true),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.shop});

  final ShopModel shop;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final IconData icon;
    final Color color;
    final Color bgColor;
    final String title;
    final String message;

    if (shop.isPending) {
      icon = Icons.hourglass_top_rounded;
      color = AppColors.warning;
      bgColor = AppColors.warning.withValues(alpha: 0.14);
      title = 'Awaiting Admin Approval';
      message =
          'Your shop registration is pending review. Product management will be unlocked once approved.';
    } else if (shop.isRejected) {
      icon = Icons.cancel_outlined;
      color = AppColors.error;
      bgColor = AppColors.errorSoft;
      title = 'Shop Registration Rejected';
      message =
          'Your shop registration was rejected. Please review the rejection reason below and contact the administrator for assistance.';
    } else if (!shop.isActive) {
      icon = Icons.pause_circle_outline_rounded;
      color = AppColors.warning;
      bgColor = AppColors.warning.withValues(alpha: 0.14);
      title = 'Shop Currently Inactive';
      message =
          'Your shop is approved, but currently inactive. Product management is disabled until your shop is activated.';
    } else {
      icon = Icons.verified_outlined;
      color = AppColors.success;
      bgColor = AppColors.primarySoft;
      title = 'Shop Approved & Active';
      message =
          'Your shop is approved and active. You can now manage your store and products from the dashboard.';
    }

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
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, size: 32, color: color),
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
        ],
      ),
    );
  }
}
