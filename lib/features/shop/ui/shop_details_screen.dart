import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/shop_bloc.dart';
import '../models/shop_model.dart';
import '../widgets/shop_details_card.dart';

/// Read-only Shop Details screen backed by [ShopBloc].
class ShopDetailsScreen extends StatefulWidget {
  const ShopDetailsScreen({super.key});

  @override
  State<ShopDetailsScreen> createState() => _ShopDetailsScreenState();
}

class _ShopDetailsScreenState extends State<ShopDetailsScreen> {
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
      appBar: AppBar(
        title: const Text('Shop Details'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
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
            if (state is ShopFailure && state.isUnauthorized) {
              context.read<AuthBloc>().add(const AuthLogoutRequested());
            }
          },
          builder: (context, state) {
            if (state is ShopInitial || state is ShopLoading) {
              return const LoadingWidget(message: 'Loading shop details...');
            }

            if (state is ShopFailure) {
              return AppErrorWidget(
                title: 'Unable to load shop details',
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
                        'Register your shop to view your store details here.',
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
                        ShopDetailsCard(shop: shop),
                        const SizedBox(height: AppConstants.paddingMd),
                        Container(
                          padding: const EdgeInsets.all(AppConstants.paddingMd),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusMd,
                            ),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: AppColors.info,
                              ),
                              const SizedBox(width: AppConstants.paddingSm),
                              Expanded(
                                child: Text(
                                  'Shop details are currently read-only. Contact the VEGHAM DELIVERY administrator if your store details need updates.',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              ),
                            ],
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
