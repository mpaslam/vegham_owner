import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/dashboard/bloc/dashboard_bloc.dart';
import '../constants/app_constants.dart';
import '../routes/app_router.dart';
import '../theme/app_colors.dart';

/// Reusable navigation drawer for authenticated owner screens.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final authState = context.watch<AuthBloc>().state;
    final dashboardState = context.watch<DashboardBloc>().state;

    final user = authState is AuthAuthenticated ? authState.user : null;
    final shop = dashboardState is DashboardLoaded
        ? dashboardState.data.shop
        : null;
    final canManageProducts = shop?.canManageProducts ?? false;

    final ownerName = (user != null && user.name.trim().isNotEmpty)
        ? user.name.trim()
        : (shop?.ownerName.trim().isNotEmpty == true
              ? shop!.ownerName.trim()
              : 'Shop Owner');
    final ownerEmail = user?.email.trim() ?? '';
    final shopName = shop?.shopName.trim() ?? '';

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppConstants.paddingLg),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0E2B18), AppColors.surface],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border(
                  bottom: BorderSide(color: AppColors.border),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primarySoft,
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: AppConstants.paddingMd),
                  Text(
                    ownerName,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (ownerEmail.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      ownerEmail,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (shopName.isNotEmpty) ...[
                    const SizedBox(height: AppConstants.paddingSm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.paddingSm + 2,
                        vertical: AppConstants.paddingXs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        shopName,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  vertical: AppConstants.paddingSm,
                ),
                children: [
                  _DrawerNavTile(
                    icon: Icons.dashboard_outlined,
                    label: 'Dashboard',
                    onTap: () {
                      Navigator.of(context).pop();
                      context.go(AppRoutes.dashboard);
                    },
                  ),
                  _DrawerNavTile(
                    icon: Icons.inventory_2_outlined,
                    label: 'Manage Products',
                    enabled: canManageProducts,
                    trailing: canManageProducts
                        ? null
                        : const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                    onTap: canManageProducts
                        ? () {
                            Navigator.of(context).pop();
                            context.push(AppRoutes.products);
                          }
                        : null,
                  ),
                  _DrawerNavTile(
                    icon: Icons.add_box_outlined,
                    label: 'Add Product',
                    enabled: canManageProducts,
                    trailing: canManageProducts
                        ? null
                        : const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                    onTap: canManageProducts
                        ? () {
                            Navigator.of(context).pop();
                            context.push(AppRoutes.addProduct);
                          }
                        : null,
                  ),
                  if (shop == null)
                    _DrawerNavTile(
                      icon: Icons.store_mall_directory_outlined,
                      label: 'Register Shop',
                      onTap: () {
                        Navigator.of(context).pop();
                        context.go(AppRoutes.shopRegistration);
                      },
                    )
                  else ...[
                    _DrawerNavTile(
                      icon: Icons.storefront_outlined,
                      label: 'Shop Details',
                      onTap: () {
                        Navigator.of(context).pop();
                        context.push(AppRoutes.shopDetails);
                      },
                    ),
                    _DrawerNavTile(
                      icon: Icons.verified_user_outlined,
                      label: 'Shop Status',
                      onTap: () {
                        Navigator.of(context).pop();
                        context.push(AppRoutes.shopStatus);
                      },
                    ),
                  ],
                  _DrawerNavTile(
                    icon: Icons.person_outline_rounded,
                    label: 'Owner Profile',
                    onTap: () {
                      Navigator.of(context).pop();
                      context.push(AppRoutes.profile);
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.read<AuthBloc>().add(const AuthLogoutRequested());
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(
                      color: AppColors.error.withValues(alpha: 0.4),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  const _DrawerNavTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: enabled,
      leading: Icon(
        icon,
        color: enabled ? AppColors.primary : AppColors.textMuted,
      ),
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: enabled ? AppColors.textPrimary : AppColors.textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
