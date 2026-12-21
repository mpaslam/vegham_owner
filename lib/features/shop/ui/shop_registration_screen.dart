import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../dashboard/bloc/dashboard_bloc.dart';
import '../bloc/shop_bloc.dart';
import '../widgets/shop_registration_form.dart';

/// Screen where a shop owner registers their store via `POST /api/shops`.
class ShopRegistrationScreen extends StatelessWidget {
  const ShopRegistrationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final authState = context.watch<AuthBloc>().state;
    final ownerName = authState is AuthAuthenticated ? authState.user.name : '';
    final ownerEmail = authState is AuthAuthenticated
        ? authState.user.email
        : '';

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Register Shop',
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<ShopBloc, ShopState>(
          listener: (context, state) {
            if (state is ShopRegistrationSuccess) {
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: AppColors.success,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              context.read<DashboardBloc>().add(
                const DashboardRefreshRequested(),
              );
              context.go(AppRoutes.shopStatus);
            } else if (state is ShopLoaded && state.shop != null) {
              context.go(AppRoutes.shopStatus);
            } else if (state is ShopFailure && state.isUnauthorized) {
              context.read<AuthBloc>().add(const AuthLogoutRequested());
            }
          },
          builder: (context, state) {
            final isSubmitting = state is ShopRegistrationLoading;
            final errorMessage = state is ShopFailure ? state.message : null;

            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                AppConstants.paddingMd,
                AppConstants.paddingXs,
                AppConstants.paddingMd,
                AppConstants.paddingLg,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppConstants.paddingMd),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusLg,
                          ),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(
                                  AppConstants.radiusMd,
                                ),
                              ),
                              child: const Icon(
                                Icons.storefront_rounded,
                                color: AppColors.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: AppConstants.paddingMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Set Up Your Store',
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Enter your shop details for admin approval.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.paddingLg),
                      ShopRegistrationForm(
                        isSubmitting: isSubmitting,
                        initialOwnerName: ownerName,
                        errorMessage: errorMessage,
                        onSubmit:
                            ({
                              required shopName,
                              required ownerName,
                              required phone,
                              required category,
                              required address,
                              required deliveryZone,
                            }) {
                              context.read<ShopBloc>().add(
                                ShopRegistrationRequested(
                                  shopName: shopName,
                                  ownerName: ownerName,
                                  phone: phone,
                                  category: category,
                                  address: address,
                                  deliveryZone: deliveryZone,
                                  email: ownerEmail.isNotEmpty
                                      ? ownerEmail
                                      : null,
                                ),
                              );
                            },
                      ),
                    ],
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
