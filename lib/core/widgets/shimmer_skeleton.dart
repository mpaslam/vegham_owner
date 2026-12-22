import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';

/// Reusable animated dark-theme shimmer wrapper.
class AppShimmer extends StatefulWidget {
  const AppShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final slide = (_controller.value * 2) - 1;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.2 + slide, -0.3),
              end: Alignment(1.2 + slide, 0.3),
              colors: const [
                Color(0xFF171E1A),
                Color(0xFF25302A),
                Color(0xFF171E1A),
              ],
              stops: const [0.1, 0.5, 0.9],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Basic rounded or circular skeleton block used inside [AppShimmer].
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppConstants.radiusSm,
    this.isCircle = false,
  });

  final double? width;
  final double height;
  final double radius;
  final bool isCircle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.border,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// Shimmer placeholder for `Image.network` loading builders.
class ShimmerImagePlaceholder extends StatelessWidget {
  const ShimmerImagePlaceholder({
    super.key,
    this.width,
    this.height,
    this.radius = 0,
    this.isCircle = false,
  });

  final double? width;
  final double? height;
  final double radius;
  final bool isCircle;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Container(
        width: width ?? double.infinity,
        height: height ?? double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: isCircle ? null : BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

/// Skeleton shimmer matching the `ProductsScreen` layout.
class ProductsShimmer extends StatelessWidget {
  const ProductsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.paddingMd),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ShimmerBox(height: 50, radius: AppConstants.radiusMd),
                const SizedBox(height: AppConstants.paddingSm + 2),
                const Row(
                  children: [
                    ShimmerBox(width: 64, height: 34, radius: 999),
                    SizedBox(width: AppConstants.paddingSm),
                    ShimmerBox(width: 90, height: 34, radius: 999),
                    SizedBox(width: AppConstants.paddingSm),
                    ShimmerBox(width: 100, height: 34, radius: 999),
                  ],
                ),
                const SizedBox(height: AppConstants.paddingMd),
                for (var i = 0; i < 4; i++) ...[
                  Container(
                    padding: const EdgeInsets.all(AppConstants.paddingMd),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusLg,
                      ),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ShimmerBox(
                              width: 68,
                              height: 68,
                              radius: AppConstants.radiusMd,
                            ),
                            SizedBox(width: AppConstants.paddingMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(child: ShimmerBox(height: 16)),
                                      SizedBox(width: 12),
                                      ShimmerBox(
                                        width: 72,
                                        height: 22,
                                        radius: 999,
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 8),
                                  ShimmerBox(width: 90, height: 12),
                                  SizedBox(height: 10),
                                  ShimmerBox(width: 140, height: 14),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppConstants.paddingSm),
                        Divider(height: 1, color: AppColors.divider),
                        SizedBox(height: AppConstants.paddingSm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ShimmerBox(width: 110, height: 24, radius: 999),
                            Row(
                              children: [
                                ShimmerBox(width: 28, height: 28, radius: 8),
                                SizedBox(width: 10),
                                ShimmerBox(width: 28, height: 28, radius: 8),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (i < 3) const SizedBox(height: AppConstants.paddingSm),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton shimmer matching `ShopDetailsScreen` & `EditShopScreen`.
class ShopDetailsShimmer extends StatelessWidget {
  const ShopDetailsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.paddingMd),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ShimmerBox(
                    height: 170,
                    radius: AppConstants.radiusLg,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppConstants.paddingLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ShimmerBox(width: 180, height: 22),
                        const SizedBox(height: 8),
                        const ShimmerBox(width: 110, height: 14),
                        const SizedBox(height: AppConstants.paddingMd),
                        const Row(
                          children: [
                            ShimmerBox(width: 86, height: 26, radius: 999),
                            SizedBox(width: AppConstants.paddingSm),
                            ShimmerBox(width: 74, height: 26, radius: 999),
                          ],
                        ),
                        const SizedBox(height: AppConstants.paddingMd),
                        const Divider(height: 1, color: AppColors.divider),
                        const SizedBox(height: AppConstants.paddingMd),
                        for (var i = 0; i < 6; i++) ...[
                          const Row(
                            children: [
                              ShimmerBox(width: 100, height: 13),
                              SizedBox(width: 16),
                              Expanded(child: ShimmerBox(height: 14)),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton shimmer matching `ProfileScreen`.
class ProfileShimmer extends StatelessWidget {
  const ProfileShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.paddingMd),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppConstants.paddingLg),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    children: [
                      ShimmerBox(width: 62, height: 62, isCircle: true),
                      SizedBox(width: AppConstants.paddingMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ShimmerBox(width: 150, height: 20),
                            SizedBox(height: 8),
                            ShimmerBox(width: 190, height: 13),
                            SizedBox(height: 10),
                            ShimmerBox(width: 84, height: 24, radius: 999),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.paddingLg),
                const ShimmerBox(width: 150, height: 18),
                const SizedBox(height: AppConstants.paddingSm),
                _buildInfoCardShimmer(rows: 3),
                const SizedBox(height: AppConstants.paddingLg),
                const ShimmerBox(width: 140, height: 18),
                const SizedBox(height: AppConstants.paddingSm),
                _buildInfoCardShimmer(rows: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCardShimmer({required int rows}) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows; i++) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  ShimmerBox(width: 110, height: 13),
                  SizedBox(width: 16),
                  Expanded(child: ShimmerBox(height: 14)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Skeleton shimmer matching `ShopStatusScreen`.
class ShopStatusShimmer extends StatelessWidget {
  const ShopStatusShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.paddingMd),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppConstants.paddingMd),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ShimmerBox(
                            width: 48,
                            height: 48,
                            radius: AppConstants.radiusMd,
                          ),
                          SizedBox(width: AppConstants.paddingMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ShimmerBox(width: 160, height: 18),
                                SizedBox(height: 6),
                                ShimmerBox(width: 100, height: 13),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppConstants.paddingMd),
                      Row(
                        children: [
                          ShimmerBox(width: 84, height: 26, radius: 999),
                          SizedBox(width: AppConstants.paddingSm),
                          ShimmerBox(width: 72, height: 26, radius: 999),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.paddingMd),
                Container(
                  height: 110,
                  padding: const EdgeInsets.all(AppConstants.paddingMd),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ShimmerBox(width: 140, height: 16),
                      SizedBox(height: 10),
                      ShimmerBox(height: 13),
                      SizedBox(height: 6),
                      ShimmerBox(width: 220, height: 13),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
