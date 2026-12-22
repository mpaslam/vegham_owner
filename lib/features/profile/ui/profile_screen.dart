import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/profile_bloc.dart';
import '../models/profile_model.dart';

/// Owner Profile screen displaying account and shop summary information.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    final profileBloc = context.read<ProfileBloc>();
    if (profileBloc.state is ProfileInitial) {
      final authState = context.read<AuthBloc>().state;
      final user = authState is AuthAuthenticated ? authState.user : null;
      profileBloc.add(ProfileLoadRequested(user: user));
    }
  }

  Future<void> _onRefresh() async {
    final authState = context.read<AuthBloc>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    final bloc = context.read<ProfileBloc>();
    bloc.add(ProfileRefreshRequested(user: user));
    await bloc.stream.firstWhere(
      (state) => state is ProfileLoaded || state is ProfileFailure,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              final authState = context.read<AuthBloc>().state;
              final user = authState is AuthAuthenticated
                  ? authState.user
                  : null;
              context.read<ProfileBloc>().add(
                ProfileRefreshRequested(user: user),
              );
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<ProfileBloc, ProfileState>(
          listener: (context, state) {
            if (state is ProfileFailure && state.isUnauthorized) {
              context.read<AuthBloc>().add(const AuthLogoutRequested());
            }
          },
          builder: (context, state) {
            if (state is ProfileInitial || state is ProfileLoading) {
              return const ProfileShimmer();
            }

            if (state is ProfileFailure) {
              return AppErrorWidget(
                title: 'Unable to load profile',
                message: state.message,
                onRetry: () {
                  final authState = context.read<AuthBloc>().state;
                  final user = authState is AuthAuthenticated
                      ? authState.user
                      : null;
                  context.read<ProfileBloc>().add(
                    ProfileRefreshRequested(user: user),
                  );
                },
              );
            }

            if (state is ProfileLoaded) {
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _onRefresh,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppConstants.paddingMd),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: _ProfileContent(profile: state.profile),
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
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({required this.profile});

  final ProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final shop = profile.shop;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppConstants.paddingLg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              _ProfileShopAvatar(imageUrl: shop?.shopImage ?? ''),
              const SizedBox(width: AppConstants.paddingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.ownerName,
                      style: textTheme.titleLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (profile.email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        profile.email,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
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
                        profile.accountStatus,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.paddingLg),
        Text('Account Information', style: textTheme.titleMedium),
        const SizedBox(height: AppConstants.paddingSm),
        _SectionCard(
          children: [
            _InfoRow(label: 'Owner Name', value: profile.ownerName),
            _InfoRow(
              label: 'Email Address',
              value: profile.email.isNotEmpty ? profile.email : '-',
            ),
            if (profile.phone.isNotEmpty)
              _InfoRow(label: 'Phone Number', value: profile.phone),
            _InfoRow(label: 'Account Status', value: profile.accountStatus),
          ],
        ),
        const SizedBox(height: AppConstants.paddingLg),
        Text('Shop Information', style: textTheme.titleMedium),
        const SizedBox(height: AppConstants.paddingSm),
        if (shop == null)
          _SectionCard(
            children: [
              Column(
                children: [
                  const Icon(
                    Icons.storefront_outlined,
                    size: 36,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: AppConstants.paddingSm),
                  Text(
                    'No shop registered yet',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppConstants.paddingXs),
                  Text(
                    'Register your shop to start managing your store and products.',
                    style: textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppConstants.paddingMd),
                  AppButton(
                    label: 'Register Shop',
                    icon: Icons.store_mall_directory_outlined,
                    onPressed: () => context.go(AppRoutes.shopRegistration),
                  ),
                ],
              ),
            ],
          )
        else
          _SectionCard(
            children: [
              _InfoRow(label: 'Shop Name', value: profile.shopName),
              _InfoRow(label: 'Shop Category', value: profile.shopCategory),
              _InfoRow(
                label: 'Approval Status',
                value: profile.shopApprovalStatus,
              ),
              if (shop.businessHours != null)
                _InfoRow(
                  label: "Today's Hours",
                  value: shop.businessHours!.todaySchedule().displayRange,
                ),
              const SizedBox(height: AppConstants.paddingMd),
              AppButton(
                label: 'Edit Shop & Business Hours',
                icon: Icons.edit_outlined,
                onPressed: () => context.push(AppRoutes.editShop),
              ),
              const SizedBox(height: AppConstants.paddingSm),
              AppButton(
                label: 'View Shop Details',
                icon: Icons.storefront_outlined,
                isOutlined: true,
                onPressed: () => context.push(AppRoutes.shopDetails),
              ),
            ],
          ),
        const SizedBox(height: AppConstants.paddingLg),
        AppButton(
          label: 'Logout',
          icon: Icons.logout_rounded,
          backgroundColor: AppColors.error,
          onPressed: () =>
              context.read<AuthBloc>().add(const AuthLogoutRequested()),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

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
            width: 124,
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
              value,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _ProfileShopAvatar extends StatelessWidget {
  const _ProfileShopAvatar({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConstants.resolveImageUrl(imageUrl);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: ClipOval(
        child: Container(
          width: 56,
          height: 56,
          color: AppColors.primarySoft,
          child: resolved.isNotEmpty
              ? Image.network(
                  resolved,
                  fit: BoxFit.cover,
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return const ShimmerImagePlaceholder(isCircle: true);
                  },
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.storefront_rounded,
                    color: AppColors.primary,
                    size: 28,
                  ),
                )
              : const Icon(
                  Icons.storefront_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
        ),
      ),
    );
  }
}
