import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

/// Skeleton shimmer placeholder matching the loaded dashboard layout.
class DashboardShimmer extends StatefulWidget {
  const DashboardShimmer({super.key});

  @override
  State<DashboardShimmer> createState() => _DashboardShimmerState();
}

class _DashboardShimmerState extends State<DashboardShimmer>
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
                Color(0xFF232D27),
                Color(0xFF171E1A),
              ],
              stops: const [0.1, 0.5, 0.9],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.paddingMd),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _HeaderShimmerCard(),
                const SizedBox(height: AppConstants.paddingMd),
                const _ShopStatusShimmerCard(),
                const SizedBox(height: AppConstants.paddingLg),
                const _SectionTitleShimmer(width: 150),
                const SizedBox(height: AppConstants.paddingSm),
                _StatsShimmerRow(),
                const SizedBox(height: AppConstants.paddingLg),
                const _SectionTitleShimmer(width: 130),
                const SizedBox(height: AppConstants.paddingSm),
                _QuickActionsShimmerGrid(),
                const SizedBox(height: AppConstants.paddingLg),
                const _SectionTitleShimmer(width: 150),
                const SizedBox(height: AppConstants.paddingSm),
                const _ProductTileShimmer(),
                const SizedBox(height: AppConstants.paddingSm),
                const _ProductTileShimmer(),
                const SizedBox(height: AppConstants.paddingSm),
                const _ProductTileShimmer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShimmerBox extends StatelessWidget {
  const _ShimmerBox({
    this.width,
    required this.height,
    this.radius = AppConstants.radiusSm,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _SectionTitleShimmer extends StatelessWidget {
  const _SectionTitleShimmer({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _ShimmerBox(width: 18, height: 18, radius: 4),
        const SizedBox(width: AppConstants.paddingSm),
        _ShimmerBox(width: width, height: 18),
      ],
    );
  }
}

class _HeaderShimmerCard extends StatelessWidget {
  const _HeaderShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingLg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusXl),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ShimmerBox(width: 110, height: 22, radius: 999),
                SizedBox(height: AppConstants.paddingSm + 2),
                _ShimmerBox(width: 140, height: 16),
                SizedBox(height: 8),
                _ShimmerBox(width: 210, height: 24),
              ],
            ),
          ),
          SizedBox(width: AppConstants.paddingSm),
          _ShimmerBox(width: 40, height: 40, radius: AppConstants.radiusMd),
          SizedBox(width: AppConstants.paddingXs + 2),
          _ShimmerBox(width: 40, height: 40, radius: AppConstants.radiusMd),
        ],
      ),
    );
  }
}

class _ShopStatusShimmerCard extends StatelessWidget {
  const _ShopStatusShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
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
              _ShimmerBox(width: 42, height: 42, radius: AppConstants.radiusMd),
              SizedBox(width: AppConstants.paddingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ShimmerBox(width: 160, height: 16),
                    SizedBox(height: 6),
                    _ShimmerBox(width: 110, height: 12),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppConstants.paddingMd),
          Row(
            children: [
              _ShimmerBox(width: 84, height: 26, radius: 999),
              SizedBox(width: AppConstants.paddingSm),
              _ShimmerBox(width: 72, height: 26, radius: 999),
            ],
          ),
          SizedBox(height: AppConstants.paddingSm),
          _ShimmerBox(width: 140, height: 12),
        ],
      ),
    );
  }
}

class _StatsShimmerRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return const Column(
            children: [
              _StatShimmerCard(),
              SizedBox(height: AppConstants.paddingSm),
              _StatShimmerCard(),
              SizedBox(height: AppConstants.paddingSm),
              _StatShimmerCard(),
            ],
          );
        }

        return const Row(
          children: [
            Expanded(child: _StatShimmerCard()),
            SizedBox(width: AppConstants.paddingSm),
            Expanded(child: _StatShimmerCard()),
            SizedBox(width: AppConstants.paddingSm),
            Expanded(child: _StatShimmerCard()),
          ],
        );
      },
    );
  }
}

class _StatShimmerCard extends StatelessWidget {
  const _StatShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ShimmerBox(width: 34, height: 34),
          SizedBox(height: AppConstants.paddingSm + 4),
          _ShimmerBox(width: 44, height: 24),
          SizedBox(height: 6),
          _ShimmerBox(width: 72, height: 12),
        ],
      ),
    );
  }
}

class _QuickActionsShimmerGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 560 ? 4 : 2;
        final itemWidth =
            (constraints.maxWidth -
                AppConstants.paddingSm * (crossAxisCount - 1)) /
            crossAxisCount;

        return Wrap(
          spacing: AppConstants.paddingSm,
          runSpacing: AppConstants.paddingSm,
          children: List.generate(
            4,
            (_) => Container(
              width: itemWidth,
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ShimmerBox(width: 36, height: 36),
                  SizedBox(height: AppConstants.paddingSm + 2),
                  _ShimmerBox(width: 96, height: 14),
                  SizedBox(height: 6),
                  _ShimmerBox(width: 72, height: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProductTileShimmer extends StatelessWidget {
  const _ProductTileShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          _ShimmerBox(width: 52, height: 52, radius: AppConstants.radiusMd),
          SizedBox(width: AppConstants.paddingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ShimmerBox(width: 140, height: 15),
                SizedBox(height: 8),
                _ShimmerBox(width: 70, height: 13),
              ],
            ),
          ),
          SizedBox(width: AppConstants.paddingSm),
          _ShimmerBox(width: 72, height: 24, radius: 999),
        ],
      ),
    );
  }
}
